class_name HouseLevies
extends RefCounted
## Whose a regiment of the player's realm is (docs/design/ECONOMY_SYSTEM.md
## §5.1, §5.4), stored on its record in ForceData.regiments: `house` (a
## family; the crown's is MapManors.crown), `free_days` (its free days left
## this year), `service: {from_day, warned?}` while summoned (`warned`: the
## marshal's free-days letter counted it), `going_home` while it marches home,
## `cut_off` (HouseWayHome) while an enemy shuts its way home,
## and `crown_raised` on a regiment the crown recruited.
##
## Pinned to the crown for good (HouseMen.is_pinned): a militia, the royal household,
## the royal train, a fleet and a regiment the crown recruited. Every other
## regiment follows the province it was raised from: it is its controller's.

## Where a regiment's record keeps the newest order that reached it: of its
## place (a march, a halt, a town's seat) and of how it fights.
const PLACE_MARKS := ["order_id", "stance_order_id"]


## Whether the regiment still defends its house's land by itself (§5.2): it
## does not serve, or it was summoned and no order of the king's on its place,
## its fighting or an area task has reached it since (HouseSummons takes the
## marks of an earlier service off it). An order on its supplies leaves it so.
static func _on_its_own(state: GameState, code: String) -> bool:
	var entry: Regiment = state.force.regiments[code]
	var service := entry.house_service
	if service.service == null:
		return true
	return not service.going_home \
		and not PLACE_MARKS.any(func(mark: String) -> bool: return int(entry.get(mark)) >= 0) \
		and not ArmyTasks._reached_since(state, code, int(service.service.from_day))

## Why the king may not give `req` (§5.2, §5.4): the refusal for the first
## regiment it names (`regiment`, or each of `unit_codes`) that is his realm's
## but not his: at home, summoned but not yet come, or marching home. A foe's
## or another realm's regiment passes here and meets the order's own refusal.
static func order_refusal(repo: DataRepository, state: GameState, req: ActionRequest) -> Dictionary:
	var codes: Array = [req.params.get("regiment", "")]
	var units: Variant = req.params.get("unit_codes", [])
	if units is Array:
		codes.append_array(units)
	for c: Variant in codes:
		var code := str(c)
		if not state.force.regiments.has(code) or Units.is_foe(state, code) \
				or ArmySystem.realm_of(repo, code, state) != repo.resolve_realm("player_realm") \
				or HouseMen.is_kings(repo, state, code):
			continue
		var service := (state.force.regiments[code] as Regiment).house_service
		var family := HouseMen.house_of(repo, state, code)
		if service.going_home:
			return Msg.make("order.refused.going_home", {"regiment": code, "house": family})
		if service.service != null:
			return Msg.make("order.refused.house_regiment_late", {"regiment": code, "house": family,
				"day": Calendar.date_of_day(int(service.service.from_day))})
		return Msg.make("order.refused.house_regiment", {"regiment": code, "house": family})
	return Msg.ok()

## Whether the regiment may not leave where it fights: it is in a battle, or
## defends a town under siege (ECONOMY_SYSTEM.md §5.4).
static func engaged(repo: DataRepository, state: GameState, code: String) -> bool:
	if Battle.of(state, code) != null:
		return true
	var town := ArmyGround.garrison_town(repo, state, code)
	return town != "" and SiegeGround.besieged(repo, state, town)

## The town a house's regiment goes home to: its row's camp_town. With none, or where that town is another
## realm's for good (TownPasses), the seat of the province it was raised from.
static func _home_town(repo: DataRepository, state: GameState, code: String) -> String:
	var r := Units.row(repo, code, state)
	if r == null:
		return ""
	var town := r.camp_town
	var is_abroad := repo.burgs.has(town) and state.land.realm_of_town(town) != r.kingdom_code \
		and state.land.realm_of(r.province_code) == r.kingdom_code
	if (town == "" or is_abroad) and repo.provinces.has(r.province_code):
		town = state.land.seat_of(r.province_code)
	return town

## The day of the house regiments (ECONOMY_SYSTEM.md §5.4), after ArmyPay's
## day, so the day a regiment spends its last free day is still its house's.
## On the first day of spring every regiment not serving gets house_free_days.
## A regiment going home stops serving once it no longer marches and is not
## engaged: in its home town, or wherever its march home ended (halted on the
## road, or no known home town to march to); when a spring began since it was
## summoned it gets its free days then. A serving regiment that has come spends a free day.
## Then the marshal warns of each house's free days running out (__warn_free_days), and the king
## hears of the regiments cut off from home (HouseWayHome).
static func step_day(repo: DataRepository, state: GameState) -> void:
	var today := state.absolute_day()
	var spring := today - (today - 1) % Calendar.DAYS_PER_YEAR
	var free := int(repo.bal("house_free_days"))
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		var service := (state.force.regiments[code] as Regiment).house_service
		if service.service == null:
			if today == spring:
				Regiment.edit_of(state, code).house_service.free_days = free
			continue
		if service.going_home:
			if (state.force.regiments[code] as Regiment).order != ArmySystem.ORDER_MARCH and not engaged(repo, state, code):
				var home := Regiment.edit_of(state, code).house_service
				if int(home.service.from_day) < spring:
					home.free_days = free
				home.service = null
				home.unset("going_home")
			continue
		if today >= int(service.service.from_day) and service.free_days > 0 \
				and not (state.force.regiments[code] as Regiment).tie.captured:
			Regiment.edit_of(state, code).house_service.free_days -= 1
	__warn_free_days(repo, state)
	HouseWayHome._step_day(repo, state)

## The marshal's letter (RegimentLetters._free_days_ending) on a house's regiments
## that serve and have come, a summons's or a crown's column that passed into
## the house's service: when the fewest free days left of those no letter has
## counted reach house_free_days_warn. It counts them all (`warned` on their
## service), so men who came together are written of once.
static func __warn_free_days(repo: DataRepository, state: GameState) -> void:
	var today := state.absolute_day()
	var warn := int(repo.bal("house_free_days_warn"))
	var families: Array = state.realm.houses.keys()
	families.sort()
	for family: String in families:
		var came: Array = serving(repo, state, family).filter(func(c: String) -> bool:
			return today >= int((state.force.regiments[c] as Regiment).house_service.service.from_day))
		var fewest := warn + 1
		for c: String in came:
			var service := (state.force.regiments[c] as Regiment).house_service
			if not service.service.warned:
				fewest = mini(fewest, service.free_days)
		if fewest > warn:
			continue
		for c: String in came:
			Regiment.edit_of(state, c).house_service.service.warned = true
		MissiveLog.add(repo, state, RegimentLetters._free_days_ending(repo, state, family, fewest, came.size()))

## The king sends regiments of `family` home (ECONOMY_SYSTEM.md §5.4): each
## of `codes` that serves and is not engaged. One summoned but not yet come
## stops serving where it is; one that has come walks home (walk_home), where
## step_day ends its service. With `early_ok` the
## house remembers house_memory_sent_early once per summons (the `sent_early`
## mark on its record), when any sent had come and still had free days; with
## no summons on record there is none. Returns the codes sent, in their order.
static func send_home(repo: DataRepository, state: GameState, family: String, codes: Array, early_ok: bool) -> Array:
	var sent: Array = []
	var early := false
	for code: String in codes:
		var seen: Regiment = state.force.regiments.get(code)
		if seen == null or seen.house_service.service == null or seen.house_service.going_home \
				or engaged(repo, state, code):
			continue
		sent.append(code)
		if state.absolute_day() < int(seen.house_service.service.from_day):
			Regiment.edit_of(state, code).house_service.unset("service")
			continue
		early = early or seen.house_service.free_days > 0
		walk_home(repo, state, code, _home_town(repo, state, code), Msg.make("army.task.sent_home", {"house": family}))
		Regiment.edit_of(state, code).house_service.going_home = true
		NewsBus.post(repo, state, UnitLeftService.of(code))
	var summons := HouseBook.of(state, family).summons
	if early_ok and early and summons != null and not summons.sent_early:
		HouseBook.edit_of(state, family).summons.sent_early = true
		HouseContract.remember(repo, state, family, int(repo.bal("house_memory_sent_early")),
			Msg.make("house.reason.sent_early"))
	return sent

## The regiment `code` of a house is the crown's from now on, and its service is over.
static func keep_for_crown(state: GameState, code: String) -> void:
	var service := Regiment.edit_of(state, code).house_service
	service.house = MapManors.crown(state)
	service.service = null
	service.unset("going_home")
	service.unset("cut_off")


## Sends a regiment that is not engaged marching to `town` by itself, no courier and no gold: its
## orders lapse (OrdersLapsed, `why` the reason), its tasks and its supply line with them, and it carries the default
## days' load again. Its newest-order marks (order_id, stance_order_id, carry_order_id) pass every courier sent
## so far, so an order still riding to it is set aside.
static func walk_home(repo: DataRepository, state: GameState, code: String, town: String, why: Dictionary) -> void:
	NewsBus.post(repo, state, OrdersLapsed.of(code, why))
	var entry := Regiment.edit_of(state, code)
	var mark := CourierSystem.last_number(state) + 1   # PLACE_MARKS and the carry mark
	ArmyStores.set_load(entry, int(repo.bal("army_carry_default_days")), mark)
	entry.order_id = mark
	BattleSystem.void_stance_orders(entry, mark)
	if repo.burgs.has(town):
		ArmyRoute.set_march(repo, state, code, Burg.px_of(repo, town))

## The month's end, after ArmyPay's: each house with a serving regiment that
## has come and has no free days left remembers house_memory_kept_late once,
## and each with a regiment the crown owes pay (owed_months > 0)
## house_memory_unpaid once.
static func settle_month(repo: DataRepository, state: GameState) -> void:
	var late: Dictionary = {}
	var unpaid: Dictionary = {}
	for code: String in state.force.regiments:
		var service := (state.force.regiments[code] as Regiment).house_service
		var family := service.house
		if HouseMen.is_kings(repo, state, code) and service.service != null and service.free_days <= 0:
			late[family] = true
		if service.owed_months > 0:
			unpaid[family] = true
	var houses := HouseContract.houses(repo, state)
	HouseContract.ensure(repo, state)
	for family: String in houses:
		if late.has(family):
			HouseContract.remember(repo, state, family, int(repo.bal("house_memory_kept_late")),
				Msg.make("house.reason.kept_late"))
		if unpaid.has(family):
			HouseContract.remember(repo, state, family, int(repo.bal("house_memory_unpaid")),
				Msg.make("house.reason.unpaid"))

## The regiments of `family` serving now and not going home, summoned and
## not yet come included, in regiments_of's order.
static func serving(repo: DataRepository, state: GameState, family: String) -> Array:
	return HouseMen.regiments_of(repo, state, family).filter(func(c: String) -> bool:
		var service := (state.force.regiments[c] as Regiment).house_service
		return service.service != null and not service.going_home)


## Gives every regiment without a house its house and its free days. A house's
## regiment in the field (__serve_if_in_field) starts serving today.
static func ensure(repo: DataRepository, state: GameState) -> void:
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	var crown := MapManors.crown(state)
	var at: Dictionary = {}
	for code: String in codes:
		if (state.force.regiments[code] as Regiment).house_service.free_days < 0:
			Regiment.edit_of(state, code).house_service.free_days = int(repo.bal("house_free_days"))
		if (state.force.regiments[code] as Regiment).house_service.house != "":
			continue
		var family := HouseMen.house_by_land(repo, state, code)
		Regiment.edit_of(state, code).house_service.house = family
		if family == crown:
			continue
		if at.is_empty():
			at = Units.provinces_now(repo, state)
		__serve_if_in_field(repo, state, code, family, at)

## The month's end: each regiment not pinned to the crown passes to whoever
## now controls the province it was raised from, when that is the crown or a
## house of the realm: the crown's to a house, a house's to the crown or to
## another house. Its free days left this year go with it, whoever takes it. Its
## service goes with it to another house and ends at the crown, whose men serve
## nobody. A crown's regiment passing to a house while in the field
## (__serve_if_in_field) serves it from that day, so the king keeps a column at
## the front.
static func settle_owners(repo: DataRepository, state: GameState) -> void:
	ensure(repo, state)
	var crown := MapManors.crown(state)
	var houses := HouseContract.houses(repo, state)
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	var at: Dictionary = {}
	for code: String in codes:
		if HouseMen.is_pinned(repo, state, code):
			continue
		var holder := MapManors.controller_of(repo, state,
			Units.province_of(repo, code, state))
		if not (holder == crown or holder in houses):
			continue
		var service := Regiment.edit_of(state, code).house_service
		var was := service.house
		service.house = holder
		if holder == crown:
			service.service = null
			service.unset("going_home")
			service.unset("cut_off")
		elif was == crown:
			if at.is_empty():
				at = Units.provinces_now(repo, state)
			__serve_if_in_field(repo, state, code, holder, at)
			if not HouseMen.is_kings(repo, state, code):
				NewsBus.post(repo, state, UnitLeftService.of(code))

## A regiment of `family` in the field starts serving today with the free days
## it has left this year: it has a march order, is engaged, or stands outside
## the house's provinces (`at`: Units.provinces_now). A captured
## regiment, or one standing in no province, counts as at home. It was the
## king's until today, so it stays under his orders (not on_its_own).
static func __serve_if_in_field(repo: DataRepository, state: GameState, code: String, family: String,
		at: Dictionary) -> void:
	var seen: Regiment = state.force.regiments[code]
	var here := String(at.get(code, ""))
	var away := here != "" and not seen.tie.captured \
		and not here in HouseContract.provinces_of(repo, state, family)
	if seen.order == ArmySystem.ORDER_MARCH or away or engaged(repo, state, code):
		var entry := Regiment.edit_of(state, code)
		entry.house_service.service = Regiment.Service.new(state.absolute_day())
		entry.order_id = entry.order_given()   # a place mark: an order is on it now


## A house's men defend its land by themselves (ECONOMY_SYSTEM.md §5.2), in
## AI_AND_SCOUT after the enemy thinks. A house's free regiments are those
## on their own (on_its_own), not holding the seat of their home town (one a regiment fell back
## or was sent to is not its to keep), not engaged and not falling back from a
## battle. When the realm sees foes in the house's provinces
## (Sight.seen_foes) that are not turning for home (EnemyHost.homeward:
## a house lets an enemy leaving its land go), its free regiments standing inside those provinces
## weigh them all as EnemyAnswer.engages does, and when their odds reach
## house_engage_odds_permille they all march on the nearest. Every other free
## regiment not standing camped by its home town or in its reach marches back
## to it. One outside its house's provinces, its march home cut short, is the
## house's where it stands (step_day), but it defends that land only from
## inside it: it marches home first, or waits where HouseWayHome says while its way home is shut.
static func defend_day(repo: DataRepository, state: GameState) -> void:
	var seen := Sight.seen_foes(repo, state).filter(func(c: String) -> bool:
		return not EnemyHost.homeward(state, c))
	var stance := func(c: String) -> String: return BattleSystem.stance_of(state, c)
	var in_lands := func(c: String, lands: Array) -> bool:
		return Units.province_of_code(repo, state, c) in lands
	# a quiet realm asks no house for its provinces: they are dear to work out
	var ground: MarchGround = null   # made for the first regiment cut off
	var held := {} if seen.is_empty() else HouseContract.provinces_by_holder(repo, state)
	for family: String in HouseContract.houses(repo, state):
		var free: Array = HouseMen.regiments_of(repo, state, family).filter(func(c: String) -> bool:
			var seat := ArmySeats.seated_in(repo, state, c)
			return _on_its_own(state, c) and not (state.force.regiments[c] as Regiment).tie.battle_retreat \
				and (seat == "" or seat != _home_town(repo, state, c)) and not engaged(repo, state, c))
		if free.is_empty():
			continue
		var lands: Array = held.get(family, [])
		var foes: Array = seen.filter(func(c: String) -> bool: return in_lands.call(c, lands))
		var inside: Array = []
		if not foes.is_empty():
			inside = free.filter(func(c: String) -> bool: return in_lands.call(c, lands))
		if not inside.is_empty() and BattleRounds.odds_permille(
				BattleRounds.side_power(repo, state, inside, stance, true, foes),
				BattleRounds.side_power(repo, state, foes, stance, false, inside)) \
				< int(repo.bal("house_engage_odds_permille")):
			inside = []
		var target := __nearest_foe(repo, state, inside, foes)
		for code: String in free:
			if code in inside:
				__march(repo, state, code, target)
				continue
			var town := _home_town(repo, state, code)
			var standing := (state.force.regiments[code] as Regiment).order != ArmySystem.ORDER_MARCH
			var home := ArmySeats.camped_by(repo, state, code) == town \
				or ArmyTerrain.town_of(repo, Units.row(repo, code, state), state) == town
			if not repo.burgs.has(town):
				continue
			if standing and home:
				if (state.force.regiments[code] as Regiment).house_service.cut_off >= 0:
					Regiment.edit_of(state, code).house_service.unset("cut_off")
				continue
			var goal := HouseWayHome._home_m(repo, state, code)
			if (state.force.regiments[code] as Regiment).house_service.cut_off >= 0:
				if ground == null:
					ground = MarchGround.of(repo, state)
				goal = HouseWayHome._goal_m(repo, state, code, ground)
			if goal != HouseWayHome.STAY:
				__march(repo, state, code, goal)

## Where the foe of `foes` nearest any of `codes` stands, whole metres; ties
## to the first in code order.
static func __nearest_foe(repo: DataRepository, state: GameState, codes: Array, foes: Array) -> Vector2i:
	var best := Vector2i.ZERO
	var best_d := -1
	for f: String in foes:
		var at := Units.at_m(repo, state, f)
		for c: String in codes:
			var d := (at - Units.at_m(repo, state, c)).length_squared()
			if best_d < 0 or d < best_d:
				best = at
				best_d = d
	return best

## Sets `code` marching to `dest` unless it already marches there.
static func __march(repo: DataRepository, state: GameState, code: String, dest: Vector2i) -> void:
	var entry: Regiment = state.force.regiments[code]
	if entry.order == ArmySystem.ORDER_MARCH and Vector2i(entry.dest_x_m, entry.dest_y_m) == dest:
		return
	ArmyRoute.set_march_m(repo, state, code, dest)
