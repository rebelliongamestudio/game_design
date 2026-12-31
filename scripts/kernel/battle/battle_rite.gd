class_name BattleRite
extends StateRecord
## Where the rites before a field battle stand (BattleParley): a choice waiting for the player,
## the champions' step settled that day, or the king's rite.


@export_group(UNLESS_AT_REST)
var pending: Choice = null
var day := -1
## The settled choice's token; `pending` has its own.
var token := ""
var duel: Duel = null
## null while no rite has been done.
var king: KingsRite = null


static func from_dict(d: Dictionary) -> BattleRite:
	var rite := BattleRite.new()
	rite.read(d)
	return rite


static func _waiting(choice: Choice) -> BattleRite:
	var rite := BattleRite.new()
	rite.pending = choice
	return rite


static func _settled(p_day: int, p_token: String, p_duel: Duel) -> BattleRite:
	var rite := BattleRite.new()
	rite.day = p_day
	rite.token = p_token
	rite.duel = p_duel
	return rite


func _new_part(field: String) -> StateRecord:
	match field:
		"pending":
			return Choice.new()
		"duel":
			return Duel.new()
		"king":
			return KingsRite.new()
	return super._new_part(field)


## A choice of the parley the player has not answered: the envoys' (`step` of BattleEnvoys, and
## `called` the enemy's opening), the champions' (`called` the enemy's caller, "" for none) or the
## king's rite (BattleKingsRite).
class Choice:
	extends StateRecord
	var token := ""
	var kind := ""
	var battle_id := 0
	var step := ""
	var called := ""
	var choices: Array = []
	var selected := ""


## The champions' step as it ended: who challenged, who rode or refused, the fight and its fate.
class Duel:
	extends StateRecord
	var called_by := ""  ## a side, "" when nobody called
	var crown := ""      ## the crown's champion
	var enemy := ""
	var crown_code := ""  ## the units they ride from
	var enemy_code := ""
	var refused_by := ""
	var winner := ""
	var fate := ""
	var passes := 0
	var lapsed := false
	## What it cost and gave, as the battle's report takes it.
	var effects: Array[Moved] = []


## The king's rite done before the lines went forward (BattleKingsRite).
class KingsRite:
	extends StateRecord
	var kind := ""  ## "raise", "pray", "banner" or "strike"
	var man := ""   ## the banneret, "" for another rite
	## What it cost and gave, as a Duel's.
	var effects: Array[Moved] = []


## Something a rite, a duel, a talk or a small force moved: whose, by how much, and why.
class Moved:
	extends StateRecord
	const MORALE := "morale"          ## of a unit, `who` its code; as these two
	const TRAINING := "training"
	const SUPPLIES := "supplies"
	const OPINION := "opinion"        ## of a person, `who` his id; as this one
	const PRESTIGE := "prestige"
	const LEGITIMACY := "legitimacy"  ## of a realm, `who` its code; as these three
	const CHURCH := "church"
	const CHIVALRY := "chivalry"
	const GOLD := "gold"
	## One of these, or the fate that befell a champion (DuelFate.__ALL).
	var kind := ""
	var who := ""
	var delta := 0
	var reason: Variant = ""   ## a message

	static func of(p_kind: String, p_who: String, p_delta: int, p_reason: Variant) -> Moved:
		var out := Moved.new()
		out.kind = p_kind
		out.who = p_who
		out.delta = p_delta
		out.reason = p_reason
		return out

	## Copies of `all`: neither list sees what is written in the other.
	static func copies_of(all: Array[Moved]) -> Array[Moved]:
		var out: Array[Moved] = []
		for one in all:
			out.append(one.clone() as Moved)
		return out
