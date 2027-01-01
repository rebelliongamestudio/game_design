class_name RevoltReport
extends RefCounted
## What the king is told of a faction in arms (COUNCIL_SYSTEM.md, "Open revolt"): who rose, what they hold,
## how many of them were last seen, what wins the war, what loses it, and until when the realm waits. The
## faction's page (FactionCards), the letter of the rising (FactionCourse), the Marshal's and the Spymaster's
## lines (ConcernScanner) and the CHRONICLE read it. Read only; no random number.

const __MARSHAL := "marshal"
const __SPYMASTER := "spymaster"


## Whether `faction` is in arms today.
static func is_open(state: GameState, faction: String) -> bool:
	return state.realm.revolt != null and state.realm.revolt.faction == faction and state.realm.revolt.is_open()


## Whether `faction`'s war is over and nothing has followed it yet: it stands where it stood in arms.
static func is_over(state: GameState, faction: String) -> bool:
	return state.realm.revolt != null and state.realm.revolt.faction == faction and not state.realm.revolt.is_open() \
		and state.realm.factions[faction].stage == FactionStage.OPEN_REVOLT


## Who is in arms, on what land, with how many men as last seen, and until when the realm waits: a message for each of
## these fields of the faction's page (FactionCards), in its order.
static func standing(repo: DataRepository, state: GameState) -> Dictionary[String, Dictionary]:
	return {"revolt_houses": __houses(state), "revolt_land": __land(repo, state), "revolt_men": __men(state),
		"revolt_until": __until(repo, state)}


## The houses in arms.
static func __houses(state: GameState) -> Dictionary:
	return Msg.make("words.items", {"items": state.realm.revolt.houses.map(func(house: String) -> Dictionary:
		return Msg.make("card.revolt.house", {"house": house}))})


## Their provinces, and how many towns they took from the crown.
static func __land(repo: DataRepository, state: GameState) -> Dictionary:
	var lands := Msg.make("words.items", {"items": Revolts._rebel_lands(repo, state).map(func(province: String) -> Dictionary:
		return Msg.make("words.province", {"province": province}))})
	var taken := Revolts._towns_taken(repo, state, 0).size()
	return lands if taken == 0 else Msg.make("card.revolt.land_and_towns", {"lands": lands, "count": taken})


## Their men, by what was last seen of each of their regiments.
static func __men(state: GameState) -> Dictionary:
	var seen := 0
	for ghost in __ghosts(state):
		seen += ghost.men
	return Msg.make("card.revolt.men", {"men": Msg.grouped(seen)}) if seen > 0 else Msg.make("card.revolt.men_unseen")


## How long the realm's patience lasts: its last day, and the days to it.
static func __until(repo: DataRepository, state: GameState) -> Dictionary:
	return Msg.make("card.revolt.until", {"date": last_day(repo, state), "days": RevoltClock._days_left(repo, state)})


## The day the realm's patience ends, a date.
static func last_day(repo: DataRepository, state: GameState) -> Variant:
	return Calendar.date_of_day(state.absolute_day() + RevoltClock._days_left(repo, state))


## What ends the war with `verdict`, a sentence each: the lines of data/council/revolt_ends.csv, and the
## houses' coming home (Revolts).
static func ways(repo: DataRepository, state: GameState, verdict: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var capital := repo.capital_of(repo.resolve_realm("player_realm"))
	for line in repo.revolt_ends:
		if line.verdict != verdict or (state.realm.revolt.seat == "" and line._asks_for_seat()):
			continue
		var town := state.realm.revolt.seat if verdict == Revolt.WON else capital.code if capital != null else ""
		out.append(Msg.make("revolt.way." + line.end_code, {"town": town, "days": line.days(), "count": line.count()}))
	if verdict == Revolt.WON:
		out.append(Msg.make("revolt.way.nobody_left"))
	return out


## What holding `town` is worth in the open war, a message: the days after which it wins it, or that it is one
## of the chief towns that do together; Msg.ok() for a town that decides nothing.
static func worth_of(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	if state.realm.revolt == null or not state.realm.revolt.is_open():
		return Msg.ok()
	var chief := Revolts._rebel_lands(repo, state).any(func(province: String) -> bool: return state.land.seat_of(province) == town)
	for line in repo.revolt_ends:
		if line.verdict == Revolt.WON and line.days() > 0:
			if line._asks_for_seat() and town == state.realm.revolt.seat:
				return Msg.make("card.taken.wins", {"days": line.days()})
			if line._asks_for_chief_towns() and chief:
				return Msg.make("card.taken.wins_with_others", {"days": line.days()})
	return Msg.ok()


## What the letter of the rising says of the war (FactionCourse): who is in arms and on what land, until when
## the realm waits, what wins the war and what loses it.
static func _facts(repo: DataRepository, state: GameState) -> Array[Missive.Fact]:
	return [Missive.Said.new("houses", Msg.make("card.field.revolt_houses"), __houses(state)),
		Missive.Said.new("land", Msg.make("card.field.revolt_land"), __land(repo, state)),
		Missive.Said.new("until", Msg.make("card.field.revolt_until"), __until(repo, state)),
		Missive.Said.new("win", Msg.make("letter.label.revolt_win"), Msg.make("letter.text.revolt_ways", {"lines": ways(repo, state, Revolt.WON)})),
		Missive.Said.new("lose", Msg.make("letter.label.revolt_lose"), Msg.make("letter.text.revolt_ways", {"lines": ways(repo, state, Revolt.LOST)}))]


## What the council says of the war, the Marshal of where they stand and the Spymaster of the time: a
## concern each (ConcernScanner._scan), with what its line names in `said`.
static func _concerns(repo: DataRepository, state: GameState) -> Array[Concern]:
	var days := RevoltClock._days_left(repo, state)
	var clock := "revolt_time" if days > int(repo.bal("revolt_first_warning_days")) else "revolt_time_short"
	var field := __field(repo, state, Concern.new(EmptySeats.speaker(repo, state, __MARSHAL), "revolt_field", days, 0.0, 1.0))
	var time := Concern.new(EmptySeats.speaker(repo, state, __SPYMASTER), "revolt_time", days, 0.0, 1.0, clock)
	time.said = {"day": last_day(repo, state)}
	return [field, time]


## The Marshal's concern with its line and what that names, by what presses most.
static func __field(repo: DataRepository, state: GameState, concern: Concern) -> Concern:
	var capital := repo.capital_of(repo.resolve_realm("player_realm"))
	var seat := state.realm.revolt.seat
	if capital != null and __besieged(state, capital.code):
		return __told(concern, "revolt_capital", {"town": capital.code})
	if seat != "" and Revolts._is_beaten(state) and not Revolts._seat_is_taken(repo, state, 0):
		return __told(concern, "revolt_beaten", {"town": seat})
	var last: Sighting = null
	for ghost in __ghosts(state):
		if last == null or ghost.day > last.day or (ghost.day == last.day and ghost.men > last.men):
			last = ghost
	if last == null:
		return __told(concern, "revolt_unseen", {"town": seat}) if seat != "" else __told(concern, "revolt_unseen_anywhere", {})
	var count := 0
	for ghost in __ghosts(state):
		count += ghost.men
	var words := {"men": Msg.grouped(count),
		"place": MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, Vector2i(last.x_m, last.y_m)))}
	return __told(concern, "revolt_seen", words)


static func __told(concern: Concern, line: String, words: Dictionary) -> Concern:
	concern.told = line
	concern.said = words
	return concern


## Whether the rebels besiege `town`.
static func __besieged(state: GameState, town: String) -> bool:
	var siege := Siege.at_town(state, town)
	return siege != null and siege.hosts.any(func(host: String) -> bool: return EnemyHost.is_rebels(state, host))


## What was last seen of the rebels' regiments, in code order.
static func __ghosts(state: GameState) -> Array[Sighting]:
	var out: Array[Sighting] = []
	var known := Sight.sightings(state)
	var keys := known.keys()
	keys.sort()
	for key: String in keys:
		var ghost: Sighting = known[key]
		if ghost.kind == Sighting.KIND_UNIT and ghost.men > 0 and state.force.foes.has(ghost.code) \
				and EnemyHost.is_rebels(state, state.force.foes[ghost.code].host):
			out.append(ghost)
	return out
