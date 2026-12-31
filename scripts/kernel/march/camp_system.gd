class_name CampSystem
extends RefCounted
## A regiment's camp in the field (docs/design/GAME_RULES.md, "Camps"): the days it rests before it goes
## into one by itself, how a camp goes up and comes down, and what it gives. What stands of a camp is its
## `build_progress`, per mille; `army_camp_work_days` is the share of a day in which a whole one goes up or
## comes down, a part of it each tactical step (work_substep). Who may order it: CampOrders. What its men
## learn in it: ArmyTraining. The camps nobody lives in: AbandonedCamps.

const NONE := "none"
const BUILDING := "building"
const CAMPED := "camped"
const PACKING := "packing"
const WHOLE := 1000


## A camp that could not go up where its regiment came to stand: which regiment, and why.
class Unpitched:
	extends RefCounted
	var regiment := ""
	var why: Dictionary = {}

	func _init(code: String, refusal: Dictionary) -> void:
		regiment = code
		why = refusal


# --- What stands ----------------------------------------------------------------

## The per mille of the camp of `entry` that stands round it: 0 for one with none, or away from it.
static func standing(entry: Regiment) -> int:
	if entry == null or entry.camp_state == null or not entry.camp_state.stands_at(entry.at()):
		return 0
	match entry.camp_state.phase:
		CAMPED:
			return WHOLE
		BUILDING, PACKING:
			return entry.camp_state.build_progress
	return 0


## Whether the regiment lives in a finished camp.
static func lives_in(entry: Regiment) -> bool:
	return standing(entry) == WHOLE and entry.camp_state.phase == CAMPED


## Whether the regiment is building its camp and does not live in it yet.
static func is_building(entry: Regiment) -> bool:
	return entry.camp_state != null and entry.camp_state.phase == BUILDING


## Whether the regiment is taking its camp down and may not march yet.
static func is_packing(entry: Regiment) -> bool:
	return entry.camp_state != null and entry.camp_state.phase == PACKING


## Per mille of its strength in defence, more behind a camp the further that stands.
static func defence_factor(repo: DataRepository, state: GameState, code: String) -> int:
	@warning_ignore("integer_division")  # whole per mille
	return WHOLE + int(repo.bal("army_camp_defence_permille")) * standing(Regiment.of(state, code)) / WHOLE


static func _reduced_supply_loss(repo: DataRepository, state: GameState, code: String, loss: int) -> int:
	if not lives_in(state.force.regiments.get(code)):
		return loss
	return maxi(0, loss - int(repo.bal("army_camp_supply_loss_reduction_permille")))


# --- Where a camp may stand -------------------------------------------------------

## Whether the regiment is lodged at a town, which shelters and feeds it, so that it makes no camp. An
## enemy's column at any town of the map, its besiegers too, makes none.
static func is_quartered(repo: DataRepository, state: GameState, code: String) -> bool:
	return SiegeGround.at_any_town(repo, state, code) if state.force.foes.has(code) \
		else ArmyGround.garrison_town(repo, state, code) != ""


## Whether the ground at `at` (whole metres) is too steep for a camp: a mountain or a peak
## (army_camp_blocked.csv), or a cell of the march's grid that rises more than army_camp_max_slope.
static func _too_steep(repo: DataRepository, at: Vector2i) -> bool:
	if repo.army_camp_blocked.has(ArmyTerrain.terrain_at(repo, MapCoords.metres_to_pack(repo, at))):
		return true
	var grid := MarchPath.of_pack(repo)
	return grid != null and grid._rise_permille(at) > int(repo.bal("army_camp_max_slope"))


## Why the regiment can make no camp where it stands, Msg.ok() when it can.
static func ground_refusal(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	if is_quartered(repo, state, code):
		return Msg.make("order.refused.camp_at_town", {"regiment": code})
	if _too_steep(repo, Units.at_m(repo, state, code)):
		return Msg.make("order.refused.camp_too_steep", {"regiment": code})
	return Msg.ok()


# --- Going up, coming down --------------------------------------------------------

## The regiment begins its camp, or puts up again what it was taking down. `today_is_over`: the order came
## as the day ends (a courier's), so the work begins tomorrow.
static func pitch(state: GameState, code: String, today_is_over: bool) -> void:
	var camp := Regiment.edit_of(state, code).camp_part()
	if camp.phase in [BUILDING, CAMPED]:
		return
	if camp.phase == NONE:
		camp.build_progress = 0
	camp.phase = BUILDING
	camp.idle_days = 0
	__from(camp, state.absolute_day(), today_is_over)


## The regiment begins to take its camp down. One of which nothing stands yet is given up at once.
static func strike(state: GameState, code: String, today_is_over: bool) -> void:
	var entry := Regiment.edit_of(state, code)
	if entry != null and entry.camp_state != null:
		__strike(entry.camp_state, state.absolute_day(), today_is_over)


## A march was ordered: the regiment sets out at once and leaves its camp standing (AbandonedCamps), or, of
## one that is not finished, nothing. A camp it was told to take down it takes down first.
static func request_departure(repo: DataRepository, state: GameState, code: String) -> void:
	var entry := Regiment.edit_of(state, code)
	if entry != null and entry.camp_state != null and entry.camp_state.phase in [BUILDING, CAMPED]:
		__leave(repo, state, code, entry.camp_state)


## `camp` as a march would find it; null for none.
static func forecast_departure(camp: Regiment.Camp) -> Regiment.Camp:
	if camp == null:
		return null
	var forecast := camp.clone() as Regiment.Camp
	if forecast.phase != PACKING:
		__clear(forecast)
	return forecast


## The regiment is gone from `camp`: a finished one stays behind, unless it was a siege's.
static func __leave(repo: DataRepository, state: GameState, code: String, camp: Regiment.Camp) -> void:
	if camp.phase == CAMPED and camp.site != null and not __is_of_siege(repo, state, code, camp):
		AbandonedCamps._leave(state, camp.site.at())
	__clear(camp)


## `codes` besiege no longer: the camps they have before the town are gone at once, finished or not, and leave
## nothing. Asked while the siege's record still names them.
static func siege_over(repo: DataRepository, state: GameState, codes: Array[String]) -> void:
	for code in codes:
		var seen := Regiment.of(state, code)
		if seen != null and seen.camp_state != null and seen.camp_state.phase != NONE and __is_of_siege(repo, state, code, seen.camp_state):
			is_down(Regiment.edit_of(state, code))


## Whether `camp` of `code` stands before the town it besieges. One it still has elsewhere, told to join a siege,
## is a camp like any other.
static func __is_of_siege(repo: DataRepository, state: GameState, code: String, camp: Regiment.Camp) -> bool:
	var town := SiegeGround.investing(state, code)
	return town != "" and camp.site != null and MapCoords.within_m(camp.site.at(),
		MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town), SiegeGround.reach_m(repo, town))


static func __strike(camp: Regiment.Camp, day: int, today_is_over: bool) -> void:
	if camp.phase in [NONE, PACKING]:
		return
	if camp.phase == CAMPED:
		camp.build_progress = WHOLE
	camp.idle_days = 0
	if camp.build_progress <= 0:
		__clear(camp)
		return
	camp.phase = PACKING
	__from(camp, day, today_is_over)


static func __from(camp: Regiment.Camp, day: int, today_is_over: bool) -> void:
	camp.last_updated_day = day if today_is_over else mini(camp.last_updated_day, day - 1)


static func __clear(camp: Regiment.Camp) -> void:
	camp.phase = NONE
	camp.idle_days = 0
	camp.build_progress = 0


## One of the day's `substeps`: each camp that goes up or comes down does a part of it. Whoever fights goes
## on taking his camp down, but builds nothing; a rest that a battle breaks begins anew. Returns the camps
## that could not go up where their regiments stand.
static func work_substep(repo: DataRepository, state: GameState, substeps: int) -> Array[Unpitched]:
	var out: Array[Unpitched] = []
	var today := state.absolute_day()
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table:
			var camp: Regiment.Camp = (table[code] as Regiment).camp_state
			if camp == null or camp.last_updated_day >= today:
				continue
			if camp.phase == PACKING:
				__come_down(repo, state, code, __part(repo, substeps))
			elif camp.phase in [NONE, BUILDING] and Battle.of(state, code) != null:
				if camp.phase == NONE:
					stir(state, code, true)
			elif camp.phase == BUILDING:
				var why := __go_up(repo, state, code, __part(repo, substeps))
				if not Msg.is_ok(why):
					out.append(Unpitched.new(code, why))
	return out


## The per mille of a camp that one of `substeps` puts up or takes down.
static func __part(repo: DataRepository, substeps: int) -> int:
	return ceili(float(WHOLE) / maxi(1, ceili(substeps * repo.bal("army_camp_work_days"))))


## The tactical steps until the camp of `entry` is down.
static func steps_to_come_down(repo: DataRepository, entry: Regiment, substeps: int) -> int:
	return ceili(float(entry.camp_state.build_progress) / __part(repo, substeps)) if is_packing(entry) else 0


## The per mille of `day` left to march to a regiment that takes its camp down first.
static func marching_permille(repo: DataRepository, entry: Regiment, day: int) -> int:
	if not is_packing(entry):
		return WHOLE
	if entry.camp_state.last_updated_day >= day:
		return 0
	return maxi(0, WHOLE - roundi(entry.camp_state.build_progress * repo.bal("army_camp_work_days")))


static func __go_up(repo: DataRepository, state: GameState, code: String, part: int) -> Dictionary:
	var entry := Regiment.edit_of(state, code)
	var camp := entry.camp_state
	if camp.build_progress <= 0:   # where it stands now: it may have walked the rest of its day since the order
		var why := ground_refusal(repo, state, code)
		if not Msg.is_ok(why):
			__clear(camp)
			return why
		if AbandonedCamps._near(repo, state, entry.at()):
			return Msg.ok()   # one stands beside it: it moves in this evening
		camp.site = Regiment.Site.new(entry.at())
	camp.build_progress = mini(WHOLE, camp.build_progress + part)
	if camp.build_progress == WHOLE:
		camp.phase = CAMPED
		camp.last_updated_day = state.absolute_day()   # the day it goes up is no full day in it
	return Msg.ok()


static func __come_down(repo: DataRepository, state: GameState, code: String, part: int) -> void:
	var entry := Regiment.edit_of(state, code)
	entry.camp_state.build_progress = maxi(0, entry.camp_state.build_progress - part)
	if entry.camp_state.build_progress > 0:
		return
	is_down(entry)
	if entry.order == ArmySystem.ORDER_MARCH and state.force.regiments.has(code):
		ArmyGround.leave(repo, state, code)


## The last of the camp of `entry` is down; a march that waited for it is under way.
static func is_down(entry: Regiment) -> void:
	__clear(entry.camp_state)
	if entry.order == ArmySystem.ORDER_MARCH:
		entry.march.departure = null


# --- May it march -----------------------------------------------------------------

## The days `code` has lived in its camp count from none again: its men have learned by them (ArmyTraining.camp_day).
static func count_days_anew(state: GameState, code: String) -> void:
	Regiment.edit_of(state, code).camp_state.idle_days = 0


## Whether nothing keeps the regiment of `code` from marching on `day`: no order to stay, no camp to take down.
static func can_march(state: GameState, code: String, day: int) -> bool:
	var entry := Regiment.of(state, code)
	return entry == null or can_march_entry(entry, day)


## `can_march` for a record that need not stand in the state.
static func can_march_entry(entry: Regiment, day: int) -> bool:
	if day < entry.event_march_after:
		return false
	var camp := entry.camp_state
	if camp == null or camp.phase == NONE:
		return true
	# told today to halt and camp: it walks today's road to its end first
	return camp.phase == BUILDING and camp.build_progress == 0 and camp.last_updated_day >= day


## A column that nobody has to tell (a host's commander is in it) leaves its camp and is aimed at `to`.
static func aim_with_camp_gate(repo: DataRepository, state: GameState, code: String, to: Vector2i) -> void:
	request_departure(repo, state, code)
	ArmyRoute.aim_entry(repo, Regiment.edit_of(state, code), to, ArmyRoute.is_naval(repo, state, code))


# --- The days of rest -------------------------------------------------------------

## An order carried out, or a battle, breaks the regiment's rest before it has a camp. A besieger's does not
## count: his days before the town are its own work.
static func stir(state: GameState, code: String, today_is_over: bool) -> void:
	var seen := Regiment.of(state, code)
	if seen == null or seen.camp_state == null or seen.camp_state.phase != NONE or SiegeGround.investing(state, code) != "":
		return
	var camp := Regiment.edit_of(state, code).camp_state
	camp.idle_days = 0
	__from(camp, state.absolute_day(), today_is_over)


## The day's end: a regiment that rested has a day more behind it, and goes into camp when it has rested
## long enough on ground that takes one; one in camp has lived a day more in it; one that halted by an
## abandoned camp lives in that. A camp whose regiment is gone from it, or has nobody left, stands abandoned,
## unless it was a siege's.
static func finish_day(repo: DataRepository, state: GameState, day: int) -> void:
	var feuds := RealmFeuds.new(repo)
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table.keys():
			var seen: Regiment = table[code]
			if seen.camp_state != null and seen.camp_state.last_updated_day == day:
				continue
			var entry := Regiment.edit_of(state, code)
			var camp := entry.camp_part()
			camp.last_updated_day = day
			if camp.phase == NONE:
				camp.site = Regiment.Site.new(entry.at())
				__rest(repo, state, code, camp, feuds)
			elif camp.build_progress > 0 or camp.phase == CAMPED:
				if not camp.stands_at(entry.at()) or is_quartered(repo, state, code) or __is_lost(repo, state, code):
					__leave(repo, state, code, camp)
				elif camp.phase == CAMPED and Battle.of(state, code) == null:
					camp.idle_days += 1
	__move_in(repo, state, day)
	AbandonedCamps._fall(repo, state)


## Those that ended the day halted, with no finished camp of their own, live in the abandoned one they
## halted by, where the ground they stand on takes a camp.
static func __move_in(repo: DataRepository, state: GameState, day: int) -> void:
	if state.march.abandoned_camps.is_empty():
		return
	var halted: Array[String] = []
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table:
			if __may_move_in(repo, state, code):
				halted.append(code)
	for code in AbandonedCamps._move_in(repo, state, halted):
		var entry := Regiment.edit_of(state, code)
		var camp := entry.camp_part()
		camp.phase = CAMPED
		camp.build_progress = WHOLE
		camp.idle_days = 0
		camp.last_updated_day = day
		camp.site = Regiment.Site.new(entry.at())


static func __may_move_in(repo: DataRepository, state: GameState, code: String) -> bool:
	var entry := Regiment.of(state, code)
	return entry.order != ArmySystem.ORDER_MARCH and (entry.camp_state == null or entry.camp_state.phase in [NONE, BUILDING]) \
		and not Units.is_naval(repo, code, state) and Battle.of(state, code) == null \
		and AbandonedCamps._near(repo, state, entry.at()) and not __is_lost(repo, state, code) \
		and Msg.is_ok(ground_refusal(repo, state, code))


## Whether nobody of the regiment is left who could live in a camp.
static func __is_lost(repo: DataRepository, state: GameState, code: String) -> bool:
	return Regiment.of(state, code).tie.captured or ArmySystem.living_count(repo, state, code) <= 0


static func __rest(repo: DataRepository, state: GameState, code: String, camp: Regiment.Camp, feuds: RealmFeuds) -> void:
	var needs := int(repo.bal("army_camp_siege_idle_days" if SiegeGround.investing(state, code) != "" else "army_camp_idle_days"))
	if not __is_idle(repo, state, code, feuds):
		camp.idle_days = 0
		return
	camp.idle_days = mini(camp.idle_days + 1, maxi(1, needs))
	if camp.idle_days >= needs and not _too_steep(repo, camp.site.at()):
		camp.phase = BUILDING
		camp.build_progress = 0
		camp.idle_days = 0


## Whether nothing kept the regiment from resting today.
static func __is_idle(repo: DataRepository, state: GameState, code: String, feuds: RealmFeuds) -> bool:
	var entry := Regiment.of(state, code)
	if entry.order == ArmySystem.ORDER_MARCH or entry.march.moved_day == state.absolute_day() \
			or Units.is_naval(repo, code, state) or Battle.of(state, code) != null \
			or is_quartered(repo, state, code) or __is_lost(repo, state, code):
		return false
	return SiegeGround.investing(state, code) != "" or not __sees_enemy(repo, state, code, feuds)


## Whether an enemy fit to fight stands within battle_sight_km.
static func __sees_enemy(repo: DataRepository, state: GameState, code: String, feuds: RealmFeuds) -> bool:
	var reach := roundi(repo.bal("battle_sight_km") * 1000.0)
	var at := Regiment.of(state, code).at()
	var others: Dictionary = state.force.regiments if state.force.foes.has(code) else state.force.foes
	var realm := Units.realm_of(repo, code, state)
	for other: String in others:
		if MapCoords.within_m(at, (others[other] as Regiment).at(), reach) and Units.can_fight(repo, state, other) \
				and feuds.at_war(realm, Units.realm_of(repo, other, state)):
			return true
	return false
