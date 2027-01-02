class_name PeopleData
extends SubjectData
## The people of the reign and who of them holds which seat; what they feel for each other, know, believe and have been
## told, what stands against them, and the room the king is in.

## Id -> the person, in the order of the tables (CharacterFactory).
var characters: Dictionary[String, Character] = {}
## Seat -> who holds it, in the order the seats were last filled; an empty seat is not in it (CouncilSeats).
var council: Dictionary[String, String] = {}
## What people feel for each other, found and changed through RelationshipGraph.
var relationships: Array[Tie] = []
## Fact code -> the fact and who knows it (KnowledgeBase).
var knowledge: Dictionary[String, KnownFact] = {}
## "speaker>listener" -> how much the one's word is worth to the other.
var source_trust: Dictionary[String, SourceTrust] = {}
## What was said to whom, and what came of it (ClaimLedger).
var claims: Array[Claim] = []
## Character id -> what they remember being told.
var agent_memory: Dictionary[String, AgentMemory] = {}
## Where the player stands (data/story/locations.csv). Moving within a region is free (LocationSystem).
var current_location := Location._DEFAULT
## Character id -> what they were caught at.
var records: Dictionary[String, PersonRecord] = {}


## The reign's people (CharacterFactory).
func bring(roster: Dictionary[String, Character]) -> void:
	for id in roster:
		add_person(id, roster[id])


func add_person(id: String, person: Character) -> void:
	_put(characters, id, person)


## The person `id`, to be written; null for none.
func person_to_write(id: String) -> Character:
	return _edit(characters, id) as Character


## The reign's first ties, facts and trust (CampaignFactory).
func begin(ties: Array[Tie], facts: Dictionary[String, KnownFact]) -> void:
	for tie in ties:
		_add(relationships, tie)
	for code in facts:
		_put(knowledge, code, facts[code])


## The seat `who` holds, "" for none.
func seat_of(who: String) -> String:
	var seat: Variant = council.find_key(who)
	return seat if seat != null else ""


## `who` holds `seat` from now on.
func fill_seat(seat: String, who: String) -> void:
	touch()
	council[seat] = who


## Nobody holds `seat` any more.
func empty_seat(seat: String) -> void:
	touch()
	council.erase(seat)


func go_to(room: String) -> void:
	touch()
	current_location = room


## What `from` feels for `to`, to be written; made, an acquaintance without a feeling, when the pair has no tie.
func tie_or_new(from: String, to: String) -> Tie:
	var tie := _edit_where(relationships, func(held: Tie) -> bool: return held.from == from and held.to == to) as Tie
	if tie == null:
		tie = Tie.new(from, to)
		_add(relationships, tie)
	return tie


## The tie at `i` of the list, for who goes through them all.
func tie_at_to_write(i: int) -> Tie:
	return _edit_at(relationships, i) as Tie


func add_fact(code: String, fact: KnownFact) -> void:
	_put(knowledge, code, fact)


func fact_to_write(code: String) -> KnownFact:
	return _edit(knowledge, code) as KnownFact


func set_trust(pair: String, trust: SourceTrust) -> void:
	_put(source_trust, pair, trust)


func trust_to_write(pair: String) -> SourceTrust:
	return _edit(source_trust, pair) as SourceTrust


func add_claim(claim: Claim) -> void:
	_add(claims, claim)


func claim_at_to_write(i: int) -> Claim:
	return _edit_at(claims, i) as Claim


## What `who` remembers, to be written; made with the first.
func memory_or_new(who: String) -> AgentMemory:
	if not agent_memory.has(who):
		_put(agent_memory, who, AgentMemory.new())
	return _edit(agent_memory, who) as AgentMemory


## What stands against `who`, a line more.
func add_to_record(who: String, line: Dictionary) -> void:
	if not records.has(who):
		_put(records, who, PersonRecord.new())
	(_edit(records, who) as PersonRecord).add(line)


## The lines that stand against `who`, the oldest first.
func record_of(who: String) -> Array[Dictionary]:
	return records[who].lines if records.has(who) else ([] as Array[Dictionary])
