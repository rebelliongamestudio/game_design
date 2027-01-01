class_name BattleNews
extends StateRecord
## Something that happened in a battle: an event of the day (DayJournal.battles), of the battle's own book
## while it is fought (Battle.Book) and after (BattleRecord), and of what no letter has told yet
## (LettersData.battle_untold). What a kind has beside its battle stands in a class of its own below; `_of_row`
## knows which by the kind. Never changed once it is written, but by who takes it with `edit`.

const START := "start"
const ERROR := "error"
const _DECLINED := "declined"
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


var kind := ""
var battle_id := -1
@export_group(_UNLESS_AT_REST)
## The tactical substep of the day it came in; -1 until the day has filed it.
var substep_index := -1
## Why, a message, where the kind has one.
var reason: Variant = null
@export_group(_FLAT_PARTS)
## Who faced whom and where; null for a kind that does not say (a join, a merge).
var field: Field = null


func _init(p_kind := "", p_battle_id := -1, p_field: Field = null) -> void:
	kind = p_kind
	battle_id = p_battle_id
	field = p_field


func _new_part(_field: String) -> StateRecord:
	return Field.new()


## A saved row reads as the class of its kind.
func _as_saved(row: Dictionary) -> StateRecord:
	return of_kind(String(row.get("kind", "")))


## The news a saved row holds.
static func _of_row(row: Dictionary) -> BattleNews:
	var news := of_kind(String(row.get("kind", "")))
	news.read(row)
	return news


## A new one of `p_kind`, of the kind's class.
static func of_kind(p_kind: String) -> BattleNews:
	var news: BattleNews
	match p_kind:
		_DECLINED: news = Declined.new()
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


static func _of_rows(rows: Array) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for row: Dictionary in rows:
		out.append(_of_row(row))
	return out


## A list of copies: neither list sees what is written in the other.
static func copy_of(news: Array[BattleNews]) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for one in news:
		out.append(one.clone() as BattleNews)
	return out


## Whether both say the same thing, as the save writes it.
func _says_the_same(other: BattleNews) -> bool:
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


## What it moved; nothing for a kind that moves nothing itself.
func moved() -> Array[BattleRite.Moved]:
	return []


## The units of `which`, "att" or "def"; none for a kind that names no sides.
func units_of(which: String) -> Array[String]:
	return field.units_of(which) if field != null else ([] as Array[String])


## The units of `which`, those that left the field in it last.
func with_leavers(which: String) -> Array[String]:
	var out := units_of(which).duplicate()
	for gone in leavers():
		if gone.side == which and not gone.code in out:
			out.append(gone.code)
	return out


## Every unit it names, those of the field first; one may stand there twice.
func named() -> Array[String]:
	var out := units_of("att") + units_of("def")
	for gone in leavers():
		out.append(gone.code)
	return out


## Who faced whom, and where.
class Field:
	extends StateRecord
	var att: Array[String] = []
	var def: Array[String] = []
	## The town it is fought at; "" in the open.
	var town := ""
	## Whole metres.
	var place_x_m := 0
	var place_y_m := 0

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
	var code := ""
	var side := ""
	var why := ""
	@export_group(_UNLESS_AT_REST)
	var broke := false

	func _init(p_code := "", p_side := "", p_why := "", p_broke := false) -> void:
		code = p_code
		side = p_side
		why = p_why
		broke = p_broke


## Copies of `gone`: news keeps its own.
static func copies(gone: Array[Leaver]) -> Array[Leaver]:
	var out: Array[Leaver] = []
	for one in gone:
		out.append(one.clone() as Leaver)
	return out


## Who a unit is: its name and its realm, "" when nobody knows it.
class Fighter:
	extends StateRecord
	var label := ""
	var realm := ""

	static func of(p_label: String, p_realm: String) -> Fighter:
		var out := Fighter.new()
		out.label = p_label
		out.realm = p_realm
		return out


## One unit that strikes another.
class Strike:
	extends StateRecord
	var by := ""
	var on := ""

	static func of(p_by: String, p_on: String) -> Strike:
		var out := Strike.new()
		out.by = p_by
		out.on = p_on
		return out


## Two met and no battle came of it. It has no battle, so it says itself who they were.
class Declined:
	extends BattleNews
	var fighters: Dictionary[String, Fighter] = {}   ## by unit


## A unit came into the battle.
class Joined:
	extends BattleNews
	var code := ""
	var side := ""

	func named() -> Array[String]:
		return super() + ([code] as Array[String])

	static func of(p_battle_id: int, p_code: String, p_side: String) -> Joined:
		var news := Joined.new(JOIN, p_battle_id)
		news.code = p_code
		news.side = p_side
		return news


## Two battles became one: `battle_id` goes on, `absorbed` is gone.
class Merged:
	extends BattleNews
	var absorbed := -1


## Units broke, and take to the road.
class Broke:
	extends BattleNews
	var codes: Array[String] = []

	func named() -> Array[String]:
		return super() + codes


## Units left a battle in which nobody fought that day.
class Withdrawal:
	extends BattleNews
	var day := 0
	var left: Array[Leaver] = []

	func leavers() -> Array[Leaver]:
		return left


## A day's fighting, or several days' made one for a letter (BattleLetters._fold).
class Round:
	extends BattleNews
	var round := 0
	var tier := ""   ## a tier of battle_outcomes.csv
	var results: Dictionary[String, UnitToll] = {}   ## by unit
	var left: Array[Leaver] = []
	@export_group(_UNLESS_AT_REST)
	## The first of the days made one; 0 for a day by itself.
	var from_round := 0
	@export_group(_FLAT_PARTS)
	## How it was drawn; null for days made one.
	var drawn: Drawn = null

	func _new_part(part: String) -> StateRecord:
		return Drawn.new() if part == "drawn" else super(part)

	func leavers() -> Array[Leaver]:
		return left

	## The round `pending` of `battle` as it was fought: `tolls` as BattleRounds._apply_round has them, copied.
	static func of(battle: Battle, pending: PendingRound, number: int, tolls: Dictionary[String, UnitToll], gone: Array[Leaver]) -> Round:
		var news := Round.new(ROUND, battle.id, Field.of(battle))
		news.field.att.assign(pending.att)
		news.field.def.assign(pending.def)
		news.round = number
		news.tier = pending.tier.tier
		for code: String in tolls:
			news.results[code] = tolls[code].clone()
		news.left = copies(gone)
		news.drawn = Drawn.of(pending)
		return news

	## The first day it tells of.
	func begins() -> int:
		return from_round if from_round > 0 else round


## The draw behind a round, as PendingRound had it. Each side's power, the odds and the roll are per mille.
class Drawn:
	extends StateRecord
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
		out.take(pending, out._always())
		return out


## The battle is over: why, and who won ("att", "def", "" for neither).
class Over:
	extends BattleNews
	var why := ""
	var winner := ""
	var rounds := 0
	var left: Array[Leaver] = []

	func leavers() -> Array[Leaver]:
		return left


## What the foe took of those who left (BattlePursuit).
class Pursuit:
	extends BattleNews
	var day := 0
	var results: Dictionary[String, UnitToll] = {}   ## by unit
	var strikes: Array[Strike] = []   ## who struck whom


## What a talk before the lines, a rite or a small force moved: the base of those three. `effects` are its.
class Staked:
	extends BattleNews
	var crown_side := ""   ## "att" or "def"
	var effects: Array[BattleRite.Moved] = []
	@export_group(_UNLESS_AT_REST)
	var token := ""   ## of the choice it answers

	func moved() -> Array[BattleRite.Moved]:
		return effects

	func token_of() -> String:
		return token


## The talk with the envoys (BattleEnvoys).
class Talk:
	extends Staked
	var crown := ""     ## who spoke for the crown, and for the enemy
	var enemy := ""
	var opening := ""   ## what the enemy opened with
	var choice := ""    ## what the king answered
	var agreed := ""    ## the terms; "" for none
	var gold := 0


## The king's rite before the lines (BattleKingsRite).
class Rite:
	extends Staked
	var rite := ""
	var man := ""   ## the banneret; "" for another rite


## What became of a small force's venture (SmallForceFate).
class SmallForceNews:
	extends Staked
	var choice := ""
	var won := false
	var held := false


## The champions' ride or its refusal, as BattleRite.Duel has it.
class Duel:
	extends BattleNews
	var crown_side := ""
	@export_group(_UNLESS_AT_REST)
	var token := ""
	@export_group(_FLAT_PARTS)
	var ride := BattleRite.Duel.new()

	func _new_part(part: String) -> StateRecord:
		return BattleRite.Duel.new() if part == "ride" else super(part)

	func moved() -> Array[BattleRite.Moved]:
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
	var token := ""
	var event_id := ""
	var receipt: BattleEvent.Receipt = null   ## saved as {} while there is none
	var unit := ""

	func _new_part(part: String) -> StateRecord:
		return BattleEvent.Receipt.new() if part == "receipt" else super(part)

	func token_of() -> String:
		return token

	func to_dict() -> Dictionary:
		var row := super()
		if receipt == null:
			row["receipt"] = {}
		return row


## What no letter has told yet of one battle: a row of LettersData.battle_untold.
class Untold:
	extends StateRecord
	var news: Array[BattleNews] = []

	func _init(p_news: Array[BattleNews] = []) -> void:
		news = p_news
