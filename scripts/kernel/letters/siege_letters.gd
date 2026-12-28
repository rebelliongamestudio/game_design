class_name SiegeLetters
extends RefCounted
## The commander's letters from the king's own siege (SiegeSystem's siege_ours_* events): one the day
## something happens before the town, and one every siege_report_days while nothing does. A king who
## is there reads it at once; to any other it rides, and tells what stood the day it set out. It says
## what a man sees from the camp, never what the town still has to eat or thinks of its chances.

## A letter's kind (Missive.kind); its subject is the town.
const KIND := "siege"
## The events that make a letter, in the order it tells them.
const TOLD: Array[String] = ["siege_ours_begin", "siege_ours_tunnel", "siege_ours_breached", "siege_ours_ladders", "siege_ours_guns_left",
	"siege_ours_repulsed", "siege_ours_storm_off", "siege_ours_terms_refused", "siege_ours_terms_agreed", "siege_ours_terms_off",
	"siege_ours_taken", "siege_ours_lifted", "siege_ours_liberated"]

## A town taken on terms, by how its garrison left it.
const OPENED: Dictionary[String, String] = {SiegeOffer.ARMED: "letter.siege.taken_terms_armed",
	SiegeOffer.UNARMED: "letter.siege.taken_terms_unarmed", SiegeOffer.CAPTIVE: "letter.siege.taken_terms_captive"}


const __TAKEN := "letter.title.siege_taken"


## Writes the letters of the day's siege `events`, a letter a town, towns in code order.
static func route(repo: DataRepository, state: GameState, events: Array) -> void:
	var news: Dictionary[String, Array] = {}
	for e: Dictionary in events:
		var kind := String(e.get("kind", ""))   # a host's change of mode among them has none
		if e.get("why", "") == SiegeSystem.LAND_IS_OURS:
			continue   # nothing is lost: the letter of the war's end says whose the land is
		if kind in TOLD or (kind == "siege_ours_day" and __due(repo, state, String(e["town"]))):
			news.get_or_add(String(e["town"]), []).append(e)
	var towns := news.keys()
	towns.sort()
	for town: String in towns:
		__send(repo, state, town, news[town])


## Whether `letter` tells that the siege has begun or that the town is the king's: he is stopped and shown it.
static func opens_itself(letter: Missive) -> bool:
	return letter.kind == KIND and (Msg.key_of(letter.title) == __TAKEN or letter.facts.any(
		func(fact: Missive.Fact) -> bool: return Msg.key_of(fact.told()) == "letter.siege.begun"))


## The orders a letter offers as the siege stands now: to storm the town, while there is a way in. Once that
## is ordered it says so in the order's place, and when it arrives.
static func offers(repo: DataRepository, state: GameState, letter: Missive) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	var town := letter.subject.code
	var rec := SiegeOrders.of(repo, state, town)
	if rec != null and not rec.has_agreed() and SiegeStorm.possible(repo, state, rec):
		var why := SiegeOrders.storm_refusal(repo, state, town)
		out.append(OrderOffer.make("SIEGE_ASSAULT", {"town": town},
			Msg.make("letter.order.storm_town", {"town": town}) if Msg.is_ok(why) else why))
	return out


static func __due(repo: DataRepository, state: GameState, town: String) -> bool:
	var rec := Siege.at_town(state, town)
	return rec != null and rec.days > 1 and rec.days % int(repo.bal("siege_report_days")) == 0


static func __send(repo: DataRepository, state: GameState, town: String, events: Array) -> void:
	var at := MapManors.town_point_m(repo, town)
	var rec := Siege.at_town(state, town)
	var units: Array = rec.units if rec != null else []
	var letter := Missive.new(KIND, "credible", state.absolute_day(), MapTargets.on_map(repo, MapTarget.burg(town)),
		__title(events, town), __facts(repo, state, town, events))
	if KingSystem.attends_event(repo, state, {"att": units, "place_x_m": at.x, "place_y_m": at.y}):
		MissiveLog.add(repo, state, letter)
	else:
		CourierSystem.dispatch_letter(repo, state, letter, at)


static func __title(events: Array, town: String) -> Dictionary:
	for e: Dictionary in events:
		match String(e["kind"]):
			"siege_ours_taken":
				return Msg.make(__TAKEN, {"town": town})
			"siege_ours_lifted":
				return Msg.make("letter.title.siege_lifted", {"town": town})
			"siege_ours_liberated":
				return Msg.make("letter.title.siege_lost_again", {"town": town})
	return Msg.make("letter.title.siege_camp", {"town": town})


static func __facts(repo: DataRepository, state: GameState, town: String, events: Array) -> Array[Missive.Fact]:
	var lines: Array = []
	for kind in TOLD:
		for e: Dictionary in events:
			if e["kind"] == kind:
				lines.append_array(__event_lines(e))
				if kind == "siege_ours_taken":
					var land := MonthLetters.held_land(repo, state, town)
					if not Msg.is_ok(land):
						lines.append(land)
				if kind == "siege_ours_repulsed" or (kind == "siege_ours_storm_off" and e["fought"]):
					lines.append_array(__cost_lines(state, town))
	var rec := SiegeOrders.of(repo, state, town)
	if rec != null:
		lines.append_array(camp_lines(repo, state, rec))
	var out: Array[Missive.Fact] = []
	var dated := Msg.make("letter.label.on_date", {"date": Calendar.date_of_day(state.absolute_day()), "label": Msg.make("letter.label.siege")})
	for line: Dictionary in lines:
		out.append(Missive.Said.new("siege_%d" % out.size(), dated if out.is_empty() else "", line))
	return out


static func __event_lines(e: Dictionary) -> Array:
	var town := String(e["town"])
	match String(e["kind"]):
		"siege_ours_begin":
			return [Msg.make("letter.siege.begun", {"town": town})]
		"siege_ours_breached":
			return [Msg.make("letter.siege.mined" if e.get("mined", false) else "letter.siege.breached", {"town": town})]
		"siege_ours_tunnel":
			return [e["reason"]]
		"siege_ours_ladders":
			return [Msg.make("letter.siege.ladders", {"town": town})]
		"siege_ours_guns_left":
			return [e["reason"]]
		"siege_ours_repulsed":
			return [Msg.make("letter.siege.repulsed_ladders" if e["ladders"] else "letter.siege.repulsed", {"town": town})]
		"siege_ours_storm_off":
			return [Msg.make("letter.siege.storm_broken_off" if e["fought"] else "letter.siege.storm_off", {"town": town})]
		"siege_ours_terms_refused":
			return [Msg.make("letter.siege.terms_refused", {"town": town, "reason": e["reason"]})]
		"siege_ours_terms_off":
			return [Msg.make("letter.siege.terms_off", {"town": town, "reason": e["reason"]})]
		"siege_ours_terms_agreed":
			# gates that open the same day are told as the town taken
			return [Msg.make("letter.siege.terms_agreed", {"town": town, "days": int(e["days"])})] if int(e["days"]) > 0 else []
		"siege_ours_taken":
			var how: String = OPENED[e["terms"]] if e.has("terms") else "letter.siege.yielded" if e.has("yielded") else "letter.siege.taken"
			var lines: Array = [Msg.make(how, {"town": town, "days": int(e["days"])})]
			if int(e["sack"]) > 0:
				lines.append(Msg.make("letter.siege.sacked", {"town": town, "goods": int(e["sack"])}))
			return lines
		"siege_ours_lifted":
			return [Msg.make({"recalled": "letter.siege.lifted_recalled", "lost": "letter.siege.lifted_over"}.get(e["why"],
				"letter.siege.lifted_no_one"), {"town": town})]
	return [Msg.make("letter.siege.lost_again", {"town": town})]


## The commander's `odds` (SiegeStorm.known_odds, per mille) in the message `key`: tenths, he knows it no
## nearer; Msg.ok() when nobody defends the town.
static func odds_words(key: String, odds: int) -> Dictionary:
	var ours := clampi(roundi(odds / 100.0), 1, 9)
	return Msg.make(key, {"ours": ours, "theirs": 10 - ours}) if odds >= 0 else Msg.ok()


## What the storm of `town` that ended today cost the crown, a line; none when no battle there ended.
static func __cost_lines(state: GameState, town: String) -> Array:
	var fought: BattleRecord = null
	for record in state.battle_records:
		if record.town == town and record.end_day == state.absolute_day() and (fought == null or record.battle_id > fought.battle_id):
			fought = record
	if fought == null:
		return []
	var men := fought.personnel.att
	return [Msg.make("letter.siege.storm_cost", {"dead": men.dead, "wounded": men.wounded, "captured": men.captured})]


## The gold `men` who make engines take a day, one day with another.
static func engines_a_day(repo: DataRepository, men: int) -> int:
	return roundi(repo.bal("siege_engine_gold") * men / maxf(1.0, repo.bal("siege_engine_man_days")))


## How the besiegers themselves are: the days the worst fed unit still has food for and the lowest morale
## among them, a line.
static func __camp_state(repo: DataRepository, state: GameState, id: String) -> Dictionary:
	var days := ArmyStores.NO_ONE_EATS
	var morale := 100
	for code: String in SiegeGround.stationed(repo, state, id):
		var entry := state.regiments[code]
		days = mini(days, ArmyStores.days_in_hand(entry.supplies, ArmyStores.supply_use(repo, Units.row(repo, code, state), state)))
		morale = mini(morale, entry.morale)
	return Msg.make("letter.siege.camp_state", {"days": days, "morale": morale})


## What `men` at the guns do to the walls in a day, what the garrison mends of it before the camp's eyes and
## the days to a breach, and what would shorten them: more men at the guns, or as many guns as find room.
## None where nobody fires.
static func __fire_lines(repo: DataRepository, state: GameState, rec: Siege, men: int) -> Array:
	if men <= 0 or rec.breach or rec.has_agreed() or not TownWalls.is_fortified(repo, state, rec.town):
		return []
	var ready := SiegeTactics.battery(repo, state, rec, rec.engines_built)
	if ready.guns + ready.engines == 0:
		return [Msg.make("letter.siege.guns_none", {"men": men})] if ready.present == 0 else []
	var day := SiegeTactics.wall_day(repo, state, rec, ready, men)
	if day.harm <= 0:
		return []
	var lines := [Msg.make("letter.siege.fire_tells", {"harm": percent_of(day.harm), "mended": percent_of(day.repair), "days": day.days})]
	var crews := ready.crew * (ready.guns + ready.engines)
	var served := SiegeTactics.wall_day(repo, state, rec, ready, crews).days
	if served < day.days:
		return lines + [Msg.make("letter.siege.fire_wants_men", {"men": crews, "days": served})]
	if ready.gun_damage > 0:
		ready.guns = int(repo.bal("siege_guns_at_once"))
		var full := SiegeTactics.wall_day(repo, state, rec, ready, ready.crew * (ready.guns + ready.engines)).days
		if full < day.days:
			lines.append(Msg.make("letter.siege.fire_wants_guns", {"guns": ready.guns, "days": full}))
	return lines


## A share of the works, whole per cent; 1 for any less.
static func percent_of(works: int) -> int:
	return maxi(roundi(works / 10.0), mini(works, 1))


## How it stands before the town, as the camp sees it.
static func camp_lines(repo: DataRepository, state: GameState, rec: Siege) -> Array:
	var id := Siege.of_town(state, rec.town)
	var men := SiegeTactics.pool(repo, state, id)
	var lines: Array = [Msg.make("letter.siege.strength_engines" if rec.engines_built > 0 else "letter.siege.strength",
		{"men": men, "engines": rec.engines_built}),
		Msg.make("letter.siege.ways", {"town": rec.town, "closed": rec.closed_ways(), "ways": rec.entries.size()}),
		SiegeTactics.walls_word(repo, state, rec)]
	lines.append_array(__fire_lines(repo, state, rec, SiegeTactics.men_for(repo, state, id, "bombard")))
	lines.append(__camp_state(repo, state, id))
	var cost := engines_a_day(repo, SiegeTactics.men_for(repo, state, id, "engines"))
	if cost > 0 and TownWalls.is_fortified(repo, state, rec.town) and TownMilitia.works_rule(repo, state, rec.town).engine_damage > 0:
		lines.append(Msg.make("letter.siege.engines_cost", {"gold": cost}))
	var days := SiegeTactics.ladders_days(repo, state, rec, SiegeTactics.men_for(repo, state, id, "ladders"))
	if not SiegeTactics.ladders_ready(repo, state, rec) and (days > 0 or rec.ladders > 0):
		lines.append(Msg.make("letter.siege.ladders_days" if days > 0 else "letter.siege.ladders_part",
			{"percent": SiegeTactics.ladders_percent(repo, state, rec), "days": days}))
	if rec.mine > 0 and SiegeMine.wanted(repo, state, rec):
		var left := SiegeMine.days_left(repo, state, rec, SiegeTactics.men_for(repo, state, id, SiegeTactics.MINE))
		lines.append(Msg.make("letter.siege.mine_days" if left > 0 else "letter.siege.mine_part",
			{"percent": SiegeMine.percent(repo, state, rec), "days": left}))
	if rec.has_agreed():
		lines.append(Msg.make("letter.siege.truce", {"town": rec.town, "days": maxi(rec.terms.falls_on - state.absolute_day(), 0)}))
		return lines
	var odds := odds_words("letter.siege.odds", SiegeStorm.known_odds(repo, state, id))
	if not Msg.is_ok(odds):
		lines.append(odds)
	if rec.assault_due or rec.assault:
		lines.append(Msg.make("letter.siege.storm_goes_in"))
	elif SiegeStorm.possible(repo, state, rec):
		lines.append(Msg.make("letter.siege.awaits_order" if SiegeStorm.has_food(repo, state, id) else "letter.siege.awaits_food"))
	return lines
