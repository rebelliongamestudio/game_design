class_name ArmyPay
extends RefCounted
## Soldiers' pay by the day and by who pays it (docs/design/ECONOMY_SYSTEM.md
## §5.5, §8). Each living regiment and fleet of the player's realm counts its days
## in `pay_days: {crown_home, crown_field, house_home, house_field}` on its
## record in ForceData.regiments; the month's end pays them and clears the
## count. What the crown cannot pay stays on the regiment as `owed` (whole
## gold) with `owed_months`, the months in a row it went short.

## One whole gold in the units of `exact`: milli-gold x permille x days a month.
const _DIVISOR := Calendar.DAYS_PER_TICK * 1000 * 1000

## A day (or `days` alike) for each living, uncaptured regiment and fleet: the crown pays its
## own (home in its own provinces, field elsewhere; a fleet is the crown's) and a house's serving regiment
## past its free days (field); the house pays its regiment at home (home in its
## provinces, field outside) and its serving regiment with free days left
## (field). A regiment standing in no province counts at home.
static func step_day(repo: DataRepository, state: GameState, days := 1) -> void:
	var at := Units.provinces_now(repo, state)
	for code: String in __paid_regiments(repo, state, at):
		var service := Regiment.edit_of(state, code).house_service
		if service.pay_days == null:
			service.pay_days = Regiment.PayDays.new()
		var key := __payer(repo, state, code, at[code])
		service.pay_days.set(key, int(service.pay_days.get(key)) + days)

## A month's wages, or why the crown's could not be paid.
class Paid:
	extends Answer

	var crown := 0
	## Family -> the gold its purse gave.
	var houses: Dictionary[String, int] = {}
	## What the crown owes its regiments now.
	var owed := 0


## What the crown owes a regiment at the month's end, and what of it it pays.
class __Due:
	extends RefCounted
	var due := 0
	var paid := 0

	func _init(p_due: int, p_paid: int) -> void:
		due = p_due
		paid = p_paid


## The month's end. Each payer's charge is floored once, from the exact sum of
## its regiments' men at the month's end x the rate x their days over 30. The
## crown pays its own men first, then the houses' men past their free days,
## each group in ArmySystem.ordered order; a regiment's due is its share of the
## crown's charge and its arrears, and the treasury never goes below zero. A
## regiment's share is the rise of the floored running total as the walk
## reaches it, so the shares add up to the one floored charge and a fraction
## falls to the regiment that completes a whole gold. What the crown cannot pay
## is owed and the regiment's owed_months grows by one; a regiment paid in full
## has owed_months 0. Each house pays its men from its purse, never below zero,
## and owes nothing; what it paid is a "pay" line of its log. A month is paid once
## (PersonnelReceipt, `military_wages:<tick>`): asked again, nobody is paid anything.
@warning_ignore("integer_division")  # whole gold, floored once per payer
static func settle_month(repo: DataRepository, state: GameState) -> Paid:
	var event_id := "military_wages:%d" % state.tick
	var paid := Paid.new()
	if state.force.military_events.has(event_id):
		return paid
	var crown := MapManors.crown(state)
	var codes: Array = ArmySystem.ordered(repo, state, __to_pay(state))
	var own: Array = codes.filter(func(c: String) -> bool: return HouseMen.house_of(repo, state, c) == crown)
	var others: Array = codes.filter(func(c: String) -> bool: return not c in own)
	var left := maxi(int(state.realm.treasury), 0)
	var run := 0
	var dues: Dictionary[String, __Due] = {}
	var house_exact: Dictionary = {}
	for code: String in own + others:
		var service := (state.force.regiments[code] as Regiment).house_service
		var days := __days(service)
		var crown_exact := __crown_exact(repo, state, code)
		var house_part := _exact(repo, __wage_milli(repo, state, code), days.house_home, days.house_field)
		var share := (run + crown_exact) / _DIVISOR - run / _DIVISOR
		run += crown_exact
		var due := share + service.owed
		var gets := mini(due, left)
		left -= gets
		dues[code] = __Due.new(due, gets)
		if house_part > 0:
			var family := HouseMen.house_of(repo, state, code)
			house_exact[family] = int(house_exact.get(family, 0)) + house_part
	paid.crown = maxi(int(state.realm.treasury), 0) - left
	if paid.crown > 0:
		var line := WorldLedger.apply(repo, state, "metrics.treasury", -paid.crown, Msg.make("world.reason.military_wages"), event_id)
		if not line.moved():
			paid.error = line.refused
			return paid
	for code: String in codes:
		var service := Regiment.edit_of(state, code).house_service
		service.pay_days = null
		var d := dues[code]
		if d.due == 0:
			continue
		service.owed = d.due - d.paid
		service.owed_months = 0 if service.owed == 0 else service.owed_months + 1
		paid.owed += service.owed
	var families: Array = house_exact.keys()
	families.sort()
	for family: String in families:
		var gold := HouseContract.pay_out(repo, state, family, int(house_exact[family]) / _DIVISOR)
		paid.houses[family] = gold
		if gold > 0:
			HouseContract.log_line(repo, state, family, HouseBook.PAY, -gold, Msg.make("house.reason.paid_men", {"gold": gold}))
	PersonnelReceipt.file(state, event_id, {"kind": "military_wages", "tick": state.tick})
	return paid

## What the month's end will ask of the treasury for the men (settle_month), by the days counted so far: the
## crown's exact pay for them, floored once over all its regiments, and what it still owes.
static func _due_at_close(repo: DataRepository, state: GameState) -> int:
	var exact := 0
	var owed := 0
	for code: String in __to_pay(state):
		exact += __crown_exact(repo, state, code)
		owed += (state.force.regiments[code] as Regiment).house_service.owed
	@warning_ignore("integer_division")  # whole gold, floored once
	return owed + exact / _DIVISOR


## The regiments that have pay to come: days counted this month, or arrears.
static func __to_pay(state: GameState) -> Array:
	return state.force.regiments.keys().filter(func(code: String) -> bool:
		var service := (state.force.regiments[code] as Regiment).house_service
		return service.pay_days != null or service.owed > 0)


## The days counted on the record this month; none where nothing was counted.
static func __days(service: Regiment.HouseService) -> Regiment.PayDays:
	return service.pay_days if service.pay_days != null else Regiment.PayDays.new()


## The crown's pay for the days of regiment `code` counted so far, in DIVISORths of a gold.
static func __crown_exact(repo: DataRepository, state: GameState, code: String) -> int:
	var days := __days((state.force.regiments[code] as Regiment).house_service)
	return _exact(repo, __wage_milli(repo, state, code), days.crown_home, days.crown_field)


## The month's arrears (ECONOMY_SYSTEM.md §8 steps 2 and 4), after
## settle_month, once a month: while the crown owes any regiment, the marshal's
## letter (RegimentLetters._pay_missed) gives what is owed, how many regiments,
## and, when a serving house regiment is owed and has not yet gone, the day the
## houses go home: the end of the month in which the longest owed of them
## reaches army_unpaid_leave_months. Then the houses take theirs home
## (unpaid_leave).
static func settle_arrears(repo: DataRepository, state: GameState) -> void:
	if state.army.is_marked("pay_missed", state.tick):
		return
	state.army.mark("pay_missed", state.tick)
	var leave := int(repo.bal("army_unpaid_leave_months"))
	var owed := 0
	var regiments := 0
	var behind := 0
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		var service := (state.force.regiments[code] as Regiment).house_service
		if service.owed <= 0:
			continue
		owed += service.owed
		regiments += 1
		var months := service.owed_months
		if months < leave and ServiceTerms.of(repo, state, code).is_called_home_unpaid():
			behind = maxi(behind, months)
	if regiments > 0:
		MissiveLog.add(repo, state, RegimentLetters._pay_missed(repo, state, owed, regiments,
			Calendar.date(state.tick + leave - behind) if behind > 0 else {}))
	unpaid_leave(repo, state)

## The houses take home their serving regiments the crown has owed pay for
## army_unpaid_leave_months or more (ECONOMY_SYSTEM.md §8 step 4), by the
## king's own HouseLevies.send_home with no thanks for an early return. One in
## a battle or a besieged town stays until that is over: this runs at the
## month's end and every day, so it goes the first day it is free. Each house
## that sends any files its letter (RegimentLetters._left_unpaid); a regiment
## going home is not sent again.
static func unpaid_leave(repo: DataRepository, state: GameState) -> void:
	var leave := int(repo.bal("army_unpaid_leave_months"))
	var by_house: Dictionary = {}
	for code: String in state.force.regiments:
		var service := (state.force.regiments[code] as Regiment).house_service
		if service.owed_months >= leave and ServiceTerms.of(repo, state, code).is_called_home_unpaid():
			(by_house.get_or_add(HouseMen.house_of(repo, state, code), []) as Array).append(code)
	var families: Array = by_house.keys()
	families.sort()
	for family: String in families:
		var sent := HouseLevies.send_home(repo, state, family, ArmySystem.ordered(repo, state, by_house[family]), false)
		if not sent.is_empty():
			MissiveLog.add(repo, state, RegimentLetters._left_unpaid(repo, state, family, sent))

## What a month costs the crown at today's state: each regiment the crown pays
## today, for thirty days where it stands now, floored once. Arrears are not in it.
@warning_ignore("integer_division")  # whole gold, floored once
static func month_bill(repo: DataRepository, state: GameState) -> int:
	var total := 0
	var at := Units.provinces_now(repo, state)
	for code: String in __paid_regiments(repo, state, at):
		var key := __payer(repo, state, code, at[code])
		var wage_milli := __wage_milli(repo, state, code)
		if key == "crown_home":
			total += _exact(repo, wage_milli, Calendar.DAYS_PER_TICK, 0)
		elif key == "crown_field":
			total += _exact(repo, wage_milli, 0, Calendar.DAYS_PER_TICK)
	return total / _DIVISOR

## What a month of one regiment costs the crown, in whole gold.
class Upkeep:
	var code := ""
	var here := 0     ## where it stands
	var at_home := 0  ## at home: nothing for a house's men, whom their own house pays there; as here for one that has no home


## What a month of each regiment the crown pays today costs it, where it stands and at home, each floored
## by itself: code -> its figures.
@warning_ignore("integer_division")  # whole gold, floored once a regiment
static func month_of_each(repo: DataRepository, state: GameState) -> Dictionary[String, Upkeep]:
	var out: Dictionary[String, Upkeep] = {}
	var at := Units.provinces_now(repo, state)
	for code: String in __paid_regiments(repo, state, at):
		var key := __payer(repo, state, code, at[code])
		if not key in ["crown_home", "crown_field"]:
			continue
		var wage_milli := __wage_milli(repo, state, code)
		var home := _exact(repo, wage_milli, Calendar.DAYS_PER_TICK, 0) / _DIVISOR
		var one := Upkeep.new()
		one.code = code
		one.here = home if key == "crown_home" else _exact(repo, wage_milli, 0, Calendar.DAYS_PER_TICK) / _DIVISOR
		var terms := ServiceTerms.of(repo, state, code)
		one.at_home = one.here if not terms.has_home() else home if terms.is_paid_at_home() else 0
		out[code] = one
	return out

## The exact pay for days at home and in the field, in DIVISORths of a gold,
## from a month's field wage in milli-gold (MilitaryQuality.profile's
## wage_milli): home days at army_pay_home_permille of the field rate, thirty
## days a month. A payer's sum of these, divided by _DIVISOR, is its whole gold.
static func _exact(repo: DataRepository, wage_milli: int, home_days: int, field_days: int) -> int:
	return wage_milli * (home_days * int(repo.bal("army_pay_home_permille")) + field_days * 1000)

## What the crown owes regiment `code` now, in whole gold: its arrears, and its pay for the days of this
## month so far.
@warning_ignore("integer_division")  # whole gold, floored once
static func _due_now(repo: DataRepository, state: GameState, code: String) -> int:
	return (state.force.regiments[code] as Regiment).house_service.owed + __crown_exact(repo, state, code) / _DIVISOR


## A month's field pay of the regiment's living men at the rate it serves for, in milli-gold.
@warning_ignore("integer_division")  # whole milli-gold
static func __wage_milli(repo: DataRepository, state: GameState, code: String) -> int:
	return MilitaryQuality.profile(repo, state, code).wage_milli * ServiceTerms.of(repo, state, code).pay_permille() / 1000


## Who pays the regiment's day where it stands (`province`, "" for none). A
## land regiment in no province counts at home; a fleet there is at sea, in
## the field; one that has no home (ServiceTerms) is always in it.
static func __payer(repo: DataRepository, state: GameState, code: String, province: String) -> String:
	var terms := ServiceTerms.of(repo, state, code)
	var at_home := MapManors.controller_of(repo, state, province) == HouseMen.house_of(repo, state, code) if province != "" \
		else not Units.is_naval(repo, code, state)
	return terms.paid_by(at_home and terms.has_home())

## The player's living, uncaptured regiments and fleets of `at`
## (Units.provinces_now) that have a record, sorted.
static func __paid_regiments(repo: DataRepository, state: GameState, at: Dictionary) -> Array:
	var out: Array = []
	for code: String in at:
		var entry: Regiment = state.force.regiments.get(code)
		if entry == null or entry.tie.captured \
				or ArmySystem.living_count(repo, state, code) <= 0:
			continue
		out.append(code)
	out.sort()
	return out
