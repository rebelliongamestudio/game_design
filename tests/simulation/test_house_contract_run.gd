extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Explicit opt-in: 36 months of a king who gives no order (beria, seed 44; docs/design/ECONOMY_SYSTEM.md
## §12), each day played on a Kernel by its advance_day command. The reign is played once and looked at from
## three sides: the houses' purses, the pay of their men, the crown's credit and its standing abroad.

const MONTHS := 36
const FIRST_YEAR := 12
## The month whose save the second run starts from: before the main host comes.
const SAVED_AT := 20

var repo: DataRepository
## How each foreign realm stood as the reign began, and the day the first host crossed (-1 before).
var __seeds: Dictionary[String, String] = {}
var __crossed_on := -1


func before_each() -> void:
	repo = SuiteData.loaded()


func test_thirty_six_months_of_a_king_who_does_nothing() -> void:
	var k := _kernel(SuiteData.campaign(repo, 44))
	var s := k.state
	var crown := MapManors.crown(s)
	for kingdom: String in s.realm.realms:
		__seeds[kingdom] = ForeignCourts.stance_of(repo, null, kingdom)
	var disturbed := {}
	var saved := ""
	for month in range(1, MONTHS + 1):
		for d in Calendar.DAYS_PER_TICK - 1:
			_day(k)
			s = k.state
			_note_foes(s, disturbed)
			_check_credit(s)
		_check_settlement(s, month, crown)
		var months := RealmEconomy.purses(repo, s).houses
		_day(k)
		s = k.state
		_note_foes(s, disturbed)
		_check_credit(s)
		for e in s.country.manor_log:
			if e.kind == ChangeLog.OWNER:
				disturbed[e.from] = true
				disturbed[e.to] = true
		_leave_unheard(k)
		s = k.state
		if month <= FIRST_YEAR:
			_check_pay(s, month)
		for family: String in s.realm.houses:   # a plot's gold from abroad is no month's tax
			if s.realm.houses[family].log.any(func(e: Change.Entry) -> bool: return e.kind in [HouseBook.PLOT, HouseBook.PLOT_FOUND]):
				if not disturbed.has(family):
					gut.p("month %d: %s was paid by a plot" % [month, family])
				disturbed[family] = true
		var sum := 0
		var withholding := 0
		var most := 0.0
		for family: String in s.realm.houses:
			var purse := s.realm.houses[family].purse
			var m: HouseContract.Month = months.get(family, HouseContract.Month.new())
			var tax := m.tax
			sum += purse
			withholding += int(m.withheld > 0)
			most = maxf(most, float(purse) / maxi(tax, 1))
			assert_gte(purse, 0, "month %d: %s's purse" % [month, family])
			if not disturbed.has(family):
				assert_lte(purse, 12 * tax, "month %d: %s holds over twelve months of tax" % [month, family])
			if month <= FIRST_YEAR:
				assert_lte(m.withheld * 10, m.dues,
					"month %d: %s withholds over a tenth of its dues" % [month, family])
		gut.p("month %d: treasury %d, purses %d, withholding %d, largest purse %.2f months of tax"
			% [month, int(s.realm.treasury), sum, withholding, most])
		if month == SAVED_AT:
			saved = _save_of(s)
	var left_alone := s.realm.houses.keys().filter(func(family: String) -> bool: return not disturbed.has(family))
	gut.p("left in peace: %s" % [left_alone])
	assert_gte(left_alone.size(), 10, "the bound of twelve months was asked of most houses to the end")
	assert_eq([s.tick, s.day], [MONTHS, 1])
	_check_standing(s)

	var again := _kernel(SuiteData.load_save(repo, JSON.parse_string(saved)))
	for i in (MONTHS - SAVED_AT) * Calendar.DAYS_PER_TICK:
		_day(again)
		if again.state.day == 1:
			_leave_unheard(again)
	assert_eq(again.state.tick, s.tick)
	assert_eq(SaveLoad.state_hash(again.state), SaveLoad.state_hash(s), "the save plays on as the run it was taken from")


## After every day: no loan, and no plot before the first host has crossed.
func _check_credit(s: GameState) -> void:
	assert_eq(s.realm.loans, [], "day %d: no loan" % s.absolute_day())
	if __crossed_on < 0 and s.realm.realms.values().any(func(r: ForeignRealm) -> bool: return r.host_day >= 0):
		__crossed_on = s.absolute_day()
	if __crossed_on < 0:
		assert_eq(_plots(s), 0, "day %d: no plot before the first crossing" % s.absolute_day())


## At the end: the foray has crossed, and every realm that sent no host stands where it did or one step up.
func _check_standing(s: GameState) -> void:
	gut.p("first crossing on day %d; plots by month %d: %d" % [__crossed_on, MONTHS, _plots(s)])
	assert_gt(__crossed_on, 0, "the foray crosses")
	var order: Array = repo.standing_bands.map(func(row: StandingBand) -> String: return row.band)
	for kingdom: String in __seeds:
		var r := s.realm.realms[kingdom]
		var seed := __seeds[kingdom]
		gut.p("%s: seed %s, now %s at %d" % [kingdom, seed, r.band, r.standing])
		if r.host_day >= 0:
			continue
		if not seed in order:
			assert_eq(r.band, seed, "%s: a treaty never moves" % kingdom)
			continue
		assert_between(order.find(seed) - order.find(r.band), 0, 1, "%s: its seed band or one step up" % kingdom)


## The plots of every house's log.
func _plots(s: GameState) -> int:
	var n := 0
	for family: String in s.realm.houses:
		for entry in s.realm.houses[family].log:
			if entry.kind in [HouseBook.PLOT, HouseBook.PLOT_FOUND]:
				n += 1
	return n


## After each month of the first year: the crown owes no regiment its pay, and no house is out of gold.
func _check_pay(s: GameState, month: int) -> void:
	for code: String in s.force.regiments:
		var entry: Regiment = s.force.regiments[code]
		assert_eq([entry.house_service.owed, entry.house_service.owed_months], [0, 0],
			"month %d: the crown owes %s" % [month, code])
	for family: String in HouseContract.houses(repo, s):
		assert_gt(s.realm.houses[family].purse, 0, "month %d: %s's purse" % [month, family])


## The month settled on a copy: every manor's tax goes to the crown's house, a
## house of the realm or a holder outside it, and each house's tax is its dues
## paid, its household and the change of its purse, to the coin.
func _check_settlement(s: GameState, month: int, crown: String) -> void:
	var t := s.copy()
	var p := RealmEconomy.purses(repo, t)
	var e := RealmEconomy.realm(repo, t)
	var by := e.tax_by_house
	var tax := 0
	for family in by:
		tax += by[family]
		assert_true(family == crown or p.houses.has(family) or _outside(t, family),
			"month %d: the tax of '%s' reaches nobody" % [month, family])
	assert_eq(tax, e.whole.tax, "month %d: the realm's tax" % month)
	var before := StateRecord.save_table(t.realm.houses)
	TickEngine.new(repo)._settle_economy(t, TickReport.new())
	var paid := 0
	for family: String in t.realm.houses:
		var m: HouseContract.Month = p.houses.get(family, HouseContract.Month.new())
		var moved := t.realm.houses[family].purse - int(before[family]["purse"])
		assert_eq(int(by.get(family, 0)), moved + m.paid + m.household, "month %d: %s" % [month, family])
		assert_eq(t.realm.houses[family].unpaid, int(before[family]["unpaid"]) + m.withheld,
			"month %d: what %s owes" % [month, family])
		paid += m.paid
	assert_eq(int(t.realm.tax_income), int(by.get(crown, 0)) + paid, "month %d: what reached the crown" % month)


## Whether `family` is the house of a province outside the player's realm.
func _outside(s: GameState, family: String) -> bool:
	for code: String in repo.provinces:
		if MapManors.province_house(repo, s, code) == family and not MapOwnership.province_is_players(repo, s, code):
			return true
	return false


## Adds the houses whose provinces hold a living foe.
func _note_foes(s: GameState, disturbed: Dictionary) -> void:
	for code: String in s.force.foes:
		if ArmySystem.living_count(repo, s, code) > 0:
			var province := Units.province_now(repo, s, Unit.from_row({"regiment_code": code}))
			if province != "":
				disturbed[MapManors.controller_of(repo, s, province)] = true


## The campaign's save as its file holds it.
func _save_of(s: GameState) -> String:
	return JSON.stringify(s.to_dict(), "\t", true, true)


## A kernel running `s`, adopted as a load would.
func _kernel(s: GameState) -> Kernel:
	var k := Kernel.new(repo)
	_run(k, &"adopt_state", [s])
	return k


## Posts one command, steps the kernel and returns the command's reply.
func _run(k: Kernel, kind: StringName, args: Array = []) -> Variant:
	var id := k.post(kind, args)
	k.step()
	for out: Dictionary in k.drain_outbox():
		if int(out["id"]) == id:
			return out["reply"]
	return null


## The month's beat goes unanswered: nobody is at the table.
func _leave_unheard(k: Kernel) -> void:
	_run(k, &"fixture", [func(s: GameState) -> void: s.court.close_event()])


## One whole day: every encounter goes on, a battle's decision is the commander's own.
func _day(k: Kernel) -> void:
	var out: DayReply = _run(k, &"advance_day")
	while out.status == Progress.BLOCKED:
		_run(k, &"resolve_battle_decision", [String(out.decision["token"]), Play.unattended_choice(repo, k.state, out.decision)])
		out = _run(k, &"advance_day")
	if out.status != Progress.COMPLETE:
		fail_test("day %d stopped: %s" % [k.state.absolute_day(), out])
