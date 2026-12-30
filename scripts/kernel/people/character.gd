class_name Character
extends StateRecord

## In `flags` of a person who has gone from the court (EventEffects `leave_court`).
const LEFT_COURT := "left_court"
## Beside LEFT_COURT, in `flags` of one who left the court to stand with a faction (`go_over`).
const WENT_OVER := "went_over"
## In `flags` of one the crown holds (EventEffects `hold`, `free`): in a cell where they have left
## the court as well, else at court under the king's eye. Nothing else says who is held.
const HELD := "held"
## In `flags` of one the king raised to banneret on a field of battle (BattleKingsRite), for life.
const BANNERET := "banneret"

var id: String = ""
var display_name: String = ""
var seat: String = ""
## Role taxonomy (data/council/roles.csv): player|family|relative|council|officer|
## noble|enemy|foreign|celebrity. Empty for pre-roster saves.
var category: String = ""
var family_name: String = ""
var kingdom: String = ""
var attributes: Dictionary = {}
var skills: Dictionary = {}
var ideology: Dictionary = {}
var traits: Array = []
var opinion: int = 0
var opinion_log: Array[Change.Entry] = []
## Every move of a role-level metric (health, wealth, prestige, influence),
## with its reason — the same rule as opinion_log. A line is about the metric.
var attribute_log: Array[Change.Entry] = []
var flags: Array = []

## `reason`: a message (Msg, opinion.reason.*); a String only from
## effect ops no translation table mirrors (EventEffects.apply).
func change_opinion(delta: int, reason: Variant, tick: int) -> void:
	touch()
	opinion = clampi(opinion + delta, -100, 100)
	opinion_log.append(Change.Entry.new(tick, delta, reason, true))

## Role-level metrics move with a reason, like opinion: an attribute that
## changed without one is a number nobody can explain later.
func change_attribute(name: String, delta: int, reason: Variant, tick: int) -> void:
	touch()
	attributes[name] = clampi(int(attributes.get(name, 50)) + delta, 0, 100)
	attribute_log.append(Change.Entry.of(tick, name, "", reason).by(delta, true))

## Whether the person died of age or illness: their health is gone (EventEffects
## `die`). One who fell in battle keeps his health; MilitaryIndex.is_dead knows both.
func is_dead() -> bool:
	return attributes.has("health") and int(attributes["health"]) <= 0

func is_held() -> bool:
	return HELD in flags

func is_banneret() -> bool:
	return BANNERET in flags

func raise_to_banneret() -> void:
	if not is_banneret():
		touch()
		flags.append(BANNERET)

## The crown holds them from now on, or lets them go.
func hold(held: bool) -> void:
	touch()
	flags.erase(HELD)
	if held:
		flags.append(HELD)

func to_dict() -> Dictionary:
	# Route every numeric field through GameState's hex-encoding walkers so
	# floats survive JSON serialization bit-exactly (Godot 4.7.1 JSON
	# float round-trip has a verified ~1-ULP bug; see GameState.encode_values).
	return {
		"id": id, "display_name": display_name, "seat": seat,
		"category": category, "family_name": family_name, "kingdom": kingdom,
		"attributes": GameState.encode_values(attributes.duplicate()),
		"skills": GameState.encode_values(skills.duplicate()),
		"ideology": GameState.encode_values(ideology.duplicate()),
		"traits": traits.duplicate(),
		"opinion": GameState.encode_values(opinion),
		"opinion_log": GameState.encode_values(StateRecord.save_list(opinion_log)),
		"attribute_log": GameState.encode_values(StateRecord.save_list(attribute_log)),
		"flags": flags.duplicate(),
	}

static func from_dict(d: Dictionary) -> Character:
	var c := Character.new()
	c.read(d)
	return c

## Of a row as `to_dict` writes it, its numbers encoded.
func read(d: Dictionary) -> void:
	super(GameState.decode_values(d))


func clone() -> Character:
	return super() as Character


## The person `id` of `state`, to be written; null for none (StateRecord, "SHARING").
static func edit_of(state: GameState, id: String) -> Character:
	if not state.characters.has(id):
		return null
	var person := StateRecord.edit(state.characters, id) as Character
	person.touch()
	return person
