class_name BattleNews
extends StateRecord
## Something that happened in a battle: an event of the day (DayJournal.battles), of the battle's own book
## while it is fought (Battle.Book) and after (BattleRecord), and of what no letter has told yet
## (GameState.battle_untold). What a kind has beside its battle stands in a class of its own below; `of_row`
## knows which by the kind. Never changed once it is written, but by who takes it with `edit`.

const START := "start"
const ERROR := "error"
const DECLINED := "declined"
const JOIN := "join"
const MERGE := "merge"
const BREAK := "break"
const WITHDRAWAL := "withdrawal"
const ROUND := "round"
const END := "end"
const PURSUIT := "pursuit"
const DUEL := "duel"
const ENVOYS := "envoys"
const RITE := "rite"
const SMALL_FORCE := "small_force"
const DECISION := "battle_event"

const ALWAYS: Array[String] = ["kind", "battle_id"]
const SOMETIMES: Array[String] = ["substep_index", "reason"]

var kind := ""
var battle_id := -1
## The tactical substep of the day it came in; -1 until the day has filed it.
var substep_index := -1
## Why, a message, where the kind has one.
var reason: Variant = null
## Who faced whom and where; null for a kind that does not say (a join, a merge).
var field: Field = null


func _init(p_kind := "", p_battle_id := -1, p_field: Field = null) -> void:
	kind = p_kind
	battle_id = p_battle_id
	field = p_field


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


func _flat() -> Array[String]:
	return ["field"]


func _new_part(_field: String) -> StateRecord:
	return Field.new()


## A saved row reads as the class of its kind.
func _as_saved(row: Dictionary) -> StateRecord:
	return of_kind(String(row.get("kind", "")))


## The news a saved row holds.
static func of_row(row: Dictionary) -> BattleNews:
	var news := of_kind(String(row.get("kind", "")))
	news.read(row)
	return news


## A new one of `p_kind`, of the kind's class.
static func of_kind(p_kind: String) -> BattleNews:
	var news: BattleNews
	match p_kind:
		DECLINED: news = Declined.new()
		JOIN: news = Joined.new()
		MERGE: news = Merged.new()
		BREAK: news = Broke.new()
		WITHDRAWAL: news = Withdrawal.new()
		ROUND: news = Round.new()
		END: news = Over.new()
		PURSUIT: news = Pursuit.new()
		DUEL: news = Duel.new()
		ENVOYS: news = Talk.new()
		RITE: news = Rite.new()
		SMALL_FORCE: news = SmallForceNews.new()
		DECISION: news = Decision.new()
		_: news = BattleNews.new()
	news.kind = p_kind
	return news


static func of_rows(rows: Array) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for row: Dictionary in rows:
		out.append(of_row(row))
	return out


## A list of copies: neither list sees what is written in the other.
static func copy_of(news: Array[BattleNews]) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for one in news:
		out.append(one.clone() as BattleNews)
	return out


## Whether both say the same thing, as the save writes it.
func says_the_same(other: BattleNews) -> bool:
	return kind == other.kind and battle_id == other.battle_id and to_dict() == other.to_dict()


## The units that left the field in it.
func leavers() -> Array[Leaver]:
	return []


## Whether it answers the choice whose token is `asked`.
func answers(asked: String) -> bool:
	return asked != "" and token_of() == asked


## The token of the choice it answers; "" for a kind that answers none.
func token_of() -> String:
	return ""


## What it moved, {kind, who, delta, reason}; nothing for a kind that moves nothing itself.
func moved() -> Array:
	return []


## The units of `which`, "att" or "def"; none for a kind that names no sides.
func units_of(which: String) -> Array[String]:
	return field.units_of(which) if field != null else ([] as Array[String])


## Every unit it names, those of the field first; one may stand there twice.
func named() -> Array[String]:
	var out := units_of("att") + units_of("def")
	for gone in leavers():
		out.append(gone.code)
	return out


## Who faced whom, and where.
class Field:
	extends StateRecord
	const ALWAYS: Array[String] = ["att", "def", "town", "place_x_m", "place_y_m"]
	var att: Array[String] = []
	var def: Array[String] = []
	## The town it is fought at; "" in the open.
	var town := ""
	## Whole metres.
	var place_x_m := 0
	var place_y_m := 0

	func _always() -> Array[String]:
		return ALWAYS

	## The units of `which`, "att" or "def".
	func units_of(which: String) -> Array[String]:
		return att if which == "att" else def

	func at() -> Vector2i:
		return Vector2i(place_x_m, place_y_m)

	func stand_at(at_m: Vector2i) -> void:
		touch()
		place_x_m = at_m.x
		place_y_m = at_m.y

	static func at_place(p_town: String, at_m: Vector2i) -> Field:
		var out := Field.new()
		out.town = p_town
		out.place_x_m = at_m.x
		out.place_y_m = at_m.y
		return out

	static func of(battle: Battle) -> Field:
		var out := Field.new()
		out.att.assign(battle.att.codes())
		out.def.assign(battle.def.codes())
		out.town = battle.town
		out.place_x_m = battle.at().x
		out.place_y_m = battle.at().y
		return out


## A unit that left the field: from which side, why, and whether it had broken.
class Leaver:
	extends StateRecord
	const ALWAYS: Array[String] = ["code", "side", "why"]
	const SOMETIMES: Array[String] = ["broke"]
	var code := ""
	var side := ""
	var why := ""
	var broke := false

	func _init(p_code := "", p_side := "", p_why := "", p_broke := false) -> void:
		code = p_code
		side = p_side
		why = p_why
		broke = p_broke

	func _always() -> Array[String]:
		return ALWAYS

	func _sometimes() -> Array[String]:
		return SOMETIMES


## Copies of `gone`: news keeps its own.
static func copies(gone: Array[Leaver]) -> Array[Leaver]:
	var out: Array[Leaver] = []
	for one in gone:
		out.append(one.clone() as Leaver)
	return out


## What a day's fighting did to a unit: men, and points of morale.
class Toll:
	extends StateRecord
	const ALWAYS: Array[String] = ["dead", "wounded", "morale"]
	const SOMETIMES: Array[String] = ["reason"]
	var dead := 0
	var wounded := 0
	var morale := 0
	var reason: Variant = null

	func _init(p_dead := 0, p_wounded := 0, p_morale := 0) -> void:
		dead = p_dead
		wounded = p_wounded
		morale = p_morale

	func _always() -> Array[String]:
		return ALWAYS

	func _sometimes() -> Array[String]:
		return SOMETIMES


## Two met and no battle came of it. It has no battle, so it says itself who they were.
class Declined:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "fighters"]
	var fighters: Dictionary = {}   ## unit -> BattleReport.identity

	func _always() -> Array[String]:
		return __ALWAYS


## A unit came into the battle.
class Joined:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "code", "side"]
	var code := ""
	var side := ""

	func named() -> Array[String]:
		return super() + ([code] as Array[String])

	static func of(p_battle_id: int, p_code: String, p_side: String) -> Joined:
		var news := Joined.new(JOIN, p_battle_id)
		news.code = p_code
		news.side = p_side
		return news

	func _always() -> Array[String]:
		return __ALWAYS


## Two battles became one: `battle_id` goes on, `absorbed` is gone.
class Merged:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "absorbed"]
	var absorbed := -1

	func _always() -> Array[String]:
		return __ALWAYS


## Units broke, and take to the road.
class Broke:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "codes"]
	var codes: Array[String] = []

	func _always() -> Array[String]:
		return __ALWAYS

	func named() -> Array[String]:
		return super() + codes


## Units left a battle in which nobody fought that day.
class Withdrawal:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "day", "left"]
	var day := 0
	var left: Array[Leaver] = []

	func _always() -> Array[String]:
		return __ALWAYS

	func leavers() -> Array[Leaver]:
		return left


## A day's fighting, or several days' made one for a letter (BattleLetters.fold).
class Round:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "round", "tier", "results", "left"]
	const __SOMETIMES: Array[String] = ["substep_index", "reason", "from_round"]
	var round := 0
	## The first of the days made one; 0 for a day by itself.
	var from_round := 0
	var tier := ""   ## a tier of battle_outcomes.csv
	var results: Dictionary[String, Toll] = {}   ## by unit
	var left: Array[Leaver] = []
	## How it was drawn; null for days made one.
	var drawn: Drawn = null

	func _always() -> Array[String]:
		return __ALWAYS

	func _sometimes() -> Array[String]:
		return __SOMETIMES

	func _flat() -> Array[String]:
		return ["field", "drawn"]

	func _new_part(part: String) -> StateRecord:
		return Drawn.new() if part == "drawn" else super(part)

	func leavers() -> Array[Leaver]:
		return left

	## The round `pending` of `battle` as it was fought: `tolls` as BattleRounds.apply_round has them.
	static func of(battle: Battle, pending: PendingRound, number: int, tolls: Dictionary, gone: Array[Leaver]) -> Round:
		var news := Round.new(ROUND, battle.id, Field.of(battle))
		news.field.att.assign(pending.att)
		news.field.def.assign(pending.def)
		news.round = number
		news.tier = pending.tier.tier
		for code: String in tolls:
			news.results[code] = Toll.new()
			news.results[code].read(tolls[code])
		news.left = copies(gone)
		news.drawn = Drawn.of(pending)
		return news

	## The first day it tells of.
	func begins() -> int:
		return from_round if from_round > 0 else round


## The draw behind a round, as PendingRound had it. Each side's power, the odds and the roll are per mille.
class Drawn:
	extends StateRecord
	const ALWAYS: Array[String] = ["att_power", "def_power", "odds", "roll", "eff", "contexts", "costs",
		"unit_actions", "pairs"]
	var att_power := 0
	var def_power := 0
	var odds := 0
	var roll := 0
	var eff := 0
	var contexts: Dictionary[String, PendingRound.Context] = {}   ## by side
	var costs: Array[PendingRound.Cost] = []
	var unit_actions: Dictionary[String, UnitAction] = {}         ## by unit
	var pairs: Array[LinePair] = []

	static func of(pending: PendingRound) -> Drawn:
		var out := Drawn.new()
		out.att_power = pending.att_power
		out.def_power = pending.def_power
		out.odds = pending.odds
		out.roll = pending.roll
		out.eff = pending.eff
		for side in pending.contexts:
			out.contexts[side] = pending.contexts[side].clone() as PendingRound.Context
		for cost in pending.costs:
			out.costs.append(cost.clone() as PendingRound.Cost)
		for code in pending.unit_actions:
			out.unit_actions[code] = pending.unit_actions[code].clone() as UnitAction
		for pair in pending.pairs:
			out.pairs.append(pair.clone() as LinePair)
		return out

	func _always() -> Array[String]:
		return ALWAYS


## The battle is over: why, and who won ("att", "def", "" for neither).
class Over:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "why", "winner", "rounds", "left"]
	var why := ""
	var winner := ""
	var rounds := 0
	var left: Array[Leaver] = []

	func _always() -> Array[String]:
		return __ALWAYS

	func leavers() -> Array[Leaver]:
		return left


## What the foe took of those who left (BattlePursuit).
class Pursuit:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "day", "results", "strikes"]
	var day := 0
	var results: Dictionary[String, Toll] = {}   ## by unit
	var strikes: Array = []   ## {by, on}: who struck whom

	func _always() -> Array[String]:
		return __ALWAYS


## What a talk before the lines, a rite or a small force moved: the base of those three. `effects` are
## {kind, who, delta, reason}.
class Staked:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "crown_side", "effects"]
	const __SOMETIMES: Array[String] = ["substep_index", "reason", "token"]
	var token := ""        ## of the choice it answers
	var crown_side := ""   ## "att" or "def"
	var effects: Array = []

	func _always() -> Array[String]:
		return __ALWAYS

	func _sometimes() -> Array[String]:
		return __SOMETIMES

	func moved() -> Array:
		return effects

	func token_of() -> String:
		return token


## The talk with the envoys (BattleEnvoys).
class Talk:
	extends Staked
	const __TALK: Array[String] = ["kind", "battle_id", "crown_side", "effects", "crown", "enemy", "opening", "choice",
		"agreed", "gold"]
	var crown := ""     ## who spoke for the crown, and for the enemy
	var enemy := ""
	var opening := ""   ## what the enemy opened with
	var choice := ""    ## what the king answered
	var agreed := ""    ## the terms; "" for none
	var gold := 0

	func _always() -> Array[String]:
		return __TALK


## The king's rite before the lines (BattleKingsRite).
class Rite:
	extends Staked
	const __RITE: Array[String] = ["kind", "battle_id", "crown_side", "effects", "rite", "man"]
	var rite := ""
	var man := ""   ## the banneret; "" for another rite

	func _always() -> Array[String]:
		return __RITE


## What became of a small force's venture (SmallForceFate).
class SmallForceNews:
	extends Staked
	const __FORCE: Array[String] = ["kind", "battle_id", "crown_side", "effects", "choice", "won", "held"]
	var choice := ""
	var won := false
	var held := false

	func _always() -> Array[String]:
		return __FORCE


## The champions' ride or its refusal, as BattleRite.Duel has it.
class Duel:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "crown_side"]
	const __SOMETIMES: Array[String] = ["substep_index", "reason", "token"]
	var token := ""
	var crown_side := ""
	var ride := BattleRite.Duel.new()

	func _always() -> Array[String]:
		return __ALWAYS

	func _sometimes() -> Array[String]:
		return __SOMETIMES

	func _flat() -> Array[String]:
		return ["field", "ride"]

	func _new_part(part: String) -> StateRecord:
		return BattleRite.Duel.new() if part == "ride" else super(part)

	func moved() -> Array:
		return ride.effects

	func named() -> Array[String]:
		return super() + (([ride.crown_code] if ride.crown_code != "" else []) as Array[String])

	func token_of() -> String:
		return token

	static func of(battle: Battle, p_token: String, p_crown_side: String, p_ride: BattleRite.Duel, p_field: Field = null) -> Duel:
		var news := Duel.new(DUEL, battle.id, p_field)
		news.token = p_token
		news.crown_side = p_crown_side
		news.ride = p_ride.clone() as BattleRite.Duel
		return news


## A choice the king made in the battle (BattleEvents).
class Decision:
	extends BattleNews
	const __ALWAYS: Array[String] = ["kind", "battle_id", "token", "event_id", "receipt", "unit"]
	var token := ""
	var event_id := ""
	var receipt: BattleEvent.Receipt = null   ## saved as {} while there is none
	var unit := ""

	func _always() -> Array[String]:
		return __ALWAYS

	func _new_part(part: String) -> StateRecord:
		return BattleEvent.Receipt.new() if part == "receipt" else super(part)

	func token_of() -> String:
		return token

	func to_dict() -> Dictionary:
		var row := super()
		if receipt == null:
			row["receipt"] = {}
		return row


## What no letter has told yet of one battle: a row of GameState.battle_untold, saved as the bare list.
class Untold:
	extends StateRecord
	const ALWAYS: Array[String] = ["news"]
	var news: Array[BattleNews] = []

	func _init(p_news: Array[BattleNews] = []) -> void:
		news = p_news

	func _always() -> Array[String]:
		return ALWAYS

	static func save_all(table: Dictionary[String, Untold]) -> Dictionary:
		var out := {}
		for id in table:
			out[id] = StateRecord.save_list(table[id].news)
		return out

	static func load_all(saved: Dictionary, table: Dictionary[String, Untold]) -> void:
		for id: String in saved:
			table[id] = Untold.new(BattleNews.of_rows(saved[id]))
