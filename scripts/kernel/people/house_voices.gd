class_name HouseVoices
extends RefCounted
## Who speaks for a house at court, and so how the house feels about the crown.


## How a house feels about the crown, -100..100: its voice's opinion
## (house_voice), 0 for a house with no voice at court (neither warm nor cold).
static func house_opinion(repo: DataRepository, state: GameState, family: String) -> int:
	var voice := house_voice(repo, state, family)
	return 0 if voice == "" else state.people.characters[voice].opinion


## The character whose opinion speaks for a house (house_voices), "" without one.
static func house_voice(repo: DataRepository, state: GameState, family: String) -> String:
	return String(house_voices(repo, state, [family]).get(family, ""))


## Who speaks for each of `families`, family -> character id, the same before
## and after a load: its councillor (the seats in the order of the seats table),
## else its first member in the order of the roles table, else its member with
## the first id; the dead speak for nobody, and a family without a voice has no
## entry. Nothing here depends on the order of `PeopleData.council` or
## `PeopleData.characters`. The court is read once for all of them and nothing is
## kept, so an appointment is heard at once.
static func house_voices(repo: DataRepository, state: GameState, families: Array) -> Dictionary:
	var out := {}
	for seat: String in repo.seats:
		__let_speak(state, String(state.people.council.get(seat, "")), families, out)
	for role in repo.roles:
		if out.size() == families.size():
			return out
		__let_speak(state, role.id, families, out)
	var first := {}
	for id: String in state.people.characters:
		var family: String = state.people.characters[id].family_name
		if family in families and not out.has(family) and (not first.has(family) or id < String(first[family])) \
				and not MilitaryIndex.is_dead(state, id):
			first[family] = id
	out.merge(first)
	return out


## Enters `id` as the voice of his family when it is asked for and has none.
static func __let_speak(state: GameState, id: String, families: Array, out: Dictionary) -> void:
	var c: Character = state.people.characters.get(id, null)
	if c != null and c.family_name in families and not out.has(c.family_name) and not MilitaryIndex.is_dead(state, id):
		out[c.family_name] = id
