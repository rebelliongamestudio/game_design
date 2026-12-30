class_name PeopleAnswers
extends KernelAnswers
## What the kernel answers about the people at court (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.people`.
## A view asks by a person's id or a place's code and hands in neither the tables nor the state. Each answer is
## worked out when asked: none is wanted every frame.

## What it costs the king to take one person off the court.
class Removal:
	var proven := false   ## he can show what he does it for
	var kin := 0          ## those at court who would hold it against him
	var cell := 0         ## the crown's legitimacy, 0 or less, for a cell
	var exile := 0        ## the same for exile

## The person `id`, a copy; null for nobody the realm knows.
func person(id: String) -> Character:
	var state := _state()
	var who: Character = state.people.characters.get(id) if state != null else null
	return who.clone() if who != null else null


## The seat `id` holds at the council, "" for none.
func seat_of(id: String) -> String:
	return _state().people.seat_of(id) if _state() != null else ""


func has(id: String) -> bool:
	return _state() != null and _state().people.characters.has(id)


## Every person's id, the dead and the gone among them.
func everybody() -> Array[String]:
	return __ids(_state().people.characters.keys() if _state() != null else [])


## The place the king stands in, "" with no reign.
func king_is_at() -> String:
	return _state().people.current_location if _state() != null else ""


## The ids of those at `place`, "" for where the king stands.
func present(place := "") -> Array[String]:
	var state := _state()
	return __ids(LocationSystem.occupants(_repo, state, place if place != "" else state.people.current_location))


## The places the king can go to from where he stands, in the table's order.
func reachable() -> Array[String]:
	return __ids(LocationSystem.reachable(_repo, _state()))


## Whom the king's words reach: `audience`, or everybody where he stands when it is empty.
func listeners(audience: Array) -> Array[String]:
	return __ids(CourtSpeech.listeners(_repo, _state(), audience))


## Who of `listening` answers `text`, `facing` first: "" for the herald.
func speaker_for(text: String, facing: String, listening: Array) -> String:
	return CourtSpeech.speaker_for(_repo, _state(), text, facing, listening)


## Whether the words were for somebody, and none of them heard.
func addressed_absent(addressed: Array[String], heard_by: Array) -> bool:
	return CourtSpeech.addressed_absent(_state(), addressed, heard_by)


## What binds `id` to others, as messages, the strongest first.
func ties_of(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(RelationshipGraph.ties_for(_state(), id))
	return out


## What `id` remembers being said, for the model; "" for nothing.
func memory_of(id: String) -> String:
	return AgentMemory.describe_for(_state(), id)


## What `id` knows and believes, as firmly as they believe it, for the model; "" for nothing.
func knowledge_of(id: String) -> String:
	return KnowledgeBase.describe_for(_repo, _state(), id)


## Moves when what is told beside a person's name does: whether they are held, gone from the court or dead. A change
## key (KERNEL_INTERFACE.md §6.3).
func fates_key() -> int:
	var state := _state()
	if state == null:
		return 0
	# of hundreds, so in one pass; a health of 0 is Character.is_dead
	return [state.get_instance_id(), MilitaryIndex.fallen(state), state.people.characters.values().map(func(who: Character) -> Array:
		return [who.flags, who.attributes.get("health", 1) <= 0])].hash()


## Whether `id` is dead, of age, of illness or on the field.
func is_dead(id: String) -> bool:
	return MilitaryIndex.is_dead(_state(), id)


func removal_of(id: String) -> Removal:
	var state := _state()
	var out := Removal.new()
	out.proven = Punishments.is_proven(_repo, state, id)
	out.kin = Punishments.kin_of(_repo, state, id).size()
	out.cell = Punishments.legitimacy_of(_repo, state, id, Punishments.IMPRISON)
	out.exile = Punishments.legitimacy_of(_repo, state, id, Punishments.EXILE)
	return out


## Whether the Spymaster looks into `id` now.
func is_inquired_into(id: String) -> bool:
	var under_way := Inquiry.under_way(_state())
	return under_way != null and under_way.who == id


## Whom the Spymaster looks into and when his letter comes, a message; asked while an inquiry stands.
func inquiry_told() -> Dictionary:
	return Inquiries.begun(_state())


## The factions the king knows `id` to stand in, in DEV MODE all of them.
func factions_of(id: String) -> Array[String]:
	return __ids(FactionCards.shown_of(_repo, _state(), id))


## What `id` keeps to himself, as messages; only in DEV MODE.
func truth_of(id: String) -> Array[Dictionary]:
	return DevTruth.of_person(_state(), id)


static func __ids(found: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(found)
	return out
