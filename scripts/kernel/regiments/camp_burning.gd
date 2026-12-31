class_name CampBurning
extends RefCounted
## Burning the depot at an enemy host's camp (HostDepots; GAME_RULES.md, "Burning the camp"): a march with an errand.
## The regiment's record names the host in `burn_camp` beside its destination. At the end of the first day on which it
## stands within `camp_burn_reach_m` of the camp, out of battle and with no enemy column that near, the depot burns to
## the last sack, and nothing is brought there for `host_depot_burnt_days`. While an enemy stands there it waits,
## and the battles' own rules decide.
##
## The errand outlasts a battle on the way, and a halt: the regiment is sent on. It ends when the camp is burned, by it
## or by another first, when the regiment falls back or has nobody left to fight, and with any other order that a
## march after a foe ends with (ArmyAttack).

## The ends of an errand (day_step), messages' keys: the depot burned, it was burned already, the regiment gave up.
const BURNT := "news.army.camp_burnt"
const EMPTY := "news.army.camp_empty"
const BROKEN_OFF := "news.army.camp_broken_off"

## The kind of the card that says what the errand costs and brings (`terms`).
const SHEET := "burn_camp"


## Why nobody can be sent to burn the camp of `host` now; Msg.ok() when somebody can. The crown must know of the camp.
static func unfit(repo: DataRepository, state: GameState, host: String) -> Dictionary:
	if not host in EnemyFood.known_camps(repo, state):
		return Msg.make("order.refused.camp_unknown")
	if HostDepots.is_burnt(repo, state, host):
		return Msg.make("order.refused.camp_burnt")
	return Msg.ok()


## Why the regiment `code` cannot be sent to burn the camp of `host`; Msg.ok() when it can. One that has the order, or to
## which it rides, needs no second.
static func refusal(repo: DataRepository, state: GameState, code: String, host: String) -> Dictionary:
	if Units.is_naval(repo, code, state):
		return Msg.make("order.refused.camp_by_fleet", {"regiment": code})
	var why := unfit(repo, state, host)
	if not Msg.is_ok(why):
		return why
	var rides := CourierSystem.riding_march(state, code)
	if state.force.regiments[code].burn_camp == host or (rides != null and rides.burn == host):
		return Msg.make("order.refused.camp_sent", {"regiment": code})
	return Msg.ok()


## Whether `said` is the end of such an errand (day_step).
static func is_end(said: Dictionary) -> bool:
	return said["key"] in [BURNT, EMPTY, BROKEN_OFF]


## The end of a day's fighting, before the hosts eat: every regiment on the errand burns the camp it stands at, waits or
## is sent on, in code order. The ends as messages, one a regiment.
static func day_step(repo: DataRepository, state: GameState) -> Array[Dictionary]:
	var said: Array[Dictionary] = []
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		var host := state.force.regiments[code].burn_camp
		if host == "" or (Battle.of(state, code) != null and not state.force.regiments[code].tie.battle_retreat):
			continue
		var end := __end_of(repo, state, code, host)
		if not end.is_empty():
			__stop(repo, state, code)
			said.append(end)
			NewsBus.post(repo, state, AttackOver.of(end))
	return said


## What the errand asks and what it brings, as the crown knows it, for the regiment `code` ("" for none chosen yet).
static func terms(repo: DataRepository, state: GameState, code: String, host: String) -> FactCard:
	var realm := repo.resolve_realm("raider_realm")
	var card := FactCard.new(SHEET, host, Msg.make("card.burn_camp.title"), realm, repo.realm_label(realm))
	card.subtitle = Msg.make("card.camp.title")
	if code != "":
		__say_the_way(card, repo, state, code, host)
	card.say("burn_guard", __guard(repo, state, host))
	__say_the_town(card, repo, state, host)
	card.say("burn_host", Msg.make("card.burn_camp.host_afield" if EnemyFood.news_of(state, host) != null else "card.burn_camp.host_unclear"))
	card.say("burn_depot", Msg.make("card.burn_camp.depot", {"n": int(repo.bal("host_depot_burnt_days"))}))
	return card


## `entry`, a regiment taken with Regiment.edit_of, is sent to burn the camp of `host`; "" for no such errand.
static func send(entry: Regiment, host: String) -> void:
	entry.burn_camp = host


## `entry` has no camp to burn any longer.
static func call_off(entry: Regiment) -> void:
	entry.unset("burn_camp")


# --- inside ----------------------------------------------------------------------

## The news that ends the errand of `code` today, {} while it goes on.
static func __end_of(repo: DataRepository, state: GameState, code: String, host: String) -> Dictionary:
	var entry := state.force.regiments[code]
	if not state.force.hosts.has(host) or entry.tie.battle_retreat or entry.tie.captured or not Units.can_fight(repo, state, code):
		return Msg.make(BROKEN_OFF, {"regiment": code,
			"place": MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, entry.at()))})
	var camp := EnemyHost.home_m(repo, state, host)
	var reach := int(repo.bal("camp_burn_reach_m"))
	if not MapCoords.within_m(entry.at(), camp, reach):
		if entry.order != ArmySystem.ORDER_MARCH and entry.march.departure == null:   # something stopped it short
			ArmyRoute.set_march_m(repo, state, code, camp)
			send(Regiment.edit_of(state, code), host)
		return {}
	if HostDepots.is_burnt(repo, state, host):
		return Msg.make(EMPTY, {"regiment": code})
	if entry.tie.disengaging != 0 or __is_kept(repo, state, camp, reach):
		return {}
	return Msg.make(BURNT, {"regiment": code, "food": Msg.num(HostDepots.burn(state, host)),
		"idle_days": Msg.make("words.days", {"n": int(repo.bal("host_depot_burnt_days"))})})


## Whether an enemy column stands that near the camp, one that is not falling back from it.
static func __is_kept(repo: DataRepository, state: GameState, camp: Vector2i, reach: int) -> bool:
	return state.force.foes.keys().any(func(foe: String) -> bool:
		return state.force.foes[foe].tie.disengaging == 0 and MapCoords.within_m(state.force.foes[foe].at(), camp, reach) \
			and Units.can_fight(repo, state, foe))


## The regiment has no errand any more: it stands where it is, unless it falls back.
static func __stop(repo: DataRepository, state: GameState, code: String) -> void:
	call_off(Regiment.edit_of(state, code))
	if not state.force.regiments[code].tie.battle_retreat and not state.force.regiments[code].tie.captured:
		ArmyRoute.set_garrison(repo, state, code)


static func __say_the_way(card: FactCard, repo: DataRepository, state: GameState, code: String, host: String) -> void:
	var ride := 0 if CourierSystem.needs_none(state, code) else CourierSystem.eta_days(repo, state, CourierKind.ORDINARY, code)
	var march := MarchForecast.arrival_days(repo, state, code, EnemyFood.camp_px(repo, state, host), Vector2(-1, -1), ride)
	card.say("burn_ride", Msg.make("card.burn_camp.at_once") if ride == 0 else Msg.make("card.burn_camp.days", {"n": ride}))
	if march == MarchForecast.NEVER:
		card.say("burn_march", MarchForecast.never_word(state, [code]))
		return
	march -= ride
	card.say("burn_march", Msg.make("card.burn_camp.days", {"n": march}))
	var held := ArmyStores.days_in_hand(Units.record_or_start(repo, state, code).supplies,
		ArmyStores.supply_use(repo, Units.row(repo, code, state), state))
	var spare := held - ride - 2 * march
	card.say("burn_food", Msg.make("card.burn_camp.food_left", {"n": spare}) if spare >= 0 \
		else Msg.make("card.burn_camp.food_short", {"n": -spare}))
	card.fact("burn_food").warns = spare < 0


## The men the crown knows to be about the camp: seen or reported there, as long as such news lasts.
static func __guard(repo: DataRepository, state: GameState, host: String) -> Dictionary:
	var camp := EnemyHost.home_m(repo, state, host)
	var reach := int(repo.bal("army_spread_reach_m"))
	var men := 0
	var last := -1
	for g: Sighting in Sight.sightings(state).values():
		if g.kind == Sighting.KIND_UNIT and MapCoords.within_m(Vector2i(g.x_m, g.y_m), camp, reach):
			men += g.men
			last = maxi(last, g.day)
	if men == 0:
		return Msg.make("card.burn_camp.guard_unclear")
	var age := state.absolute_day() - last
	return Msg.make("card.burn_camp.guard", {"men": Msg.num(men),
		"ago": Msg.make("sighting.ago_today") if age <= 0 else Msg.make("sighting.ago", {"n": age})})


## The nearest town that his realm holds, and how far from the camp it lies.
static func __say_the_town(card: FactCard, repo: DataRepository, state: GameState, host: String) -> void:
	var camp := EnemyHost.home_m(repo, state, host)
	var realm := repo.resolve_realm("raider_realm")
	var best := ""
	for town: String in repo.burgs:
		if state.land.realm_of_town(town) == realm and (best == "" \
				or MapCoords.dist2(MapManors.town_point_m(repo, town), camp) < MapCoords.dist2(MapManors.town_point_m(repo, best), camp)):
			best = town
	if best != "":
		card.say("burn_town", Msg.make("card.burn_camp.town", {"town": best,
			"km": roundi(sqrt(float(MapCoords.dist2(MapManors.town_point_m(repo, best), camp))) / 1000.0)}))
