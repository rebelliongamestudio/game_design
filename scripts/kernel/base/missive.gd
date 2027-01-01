class_name Missive
extends StateRecord
## One letter to the crown, an entry of PostData.missives: what it is about, its title and what it
## says, a fact a line. Each subject writes its own letters; MissiveLog files them and is the one that
## changes a filed letter. Whole numbers and strings only.
## A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): a writer takes one with edit_of.
##
## A title and a fact's label are messages (letter.title.*, letter.label.*), or a data table's label
## as it stands; the screens word them. A fact with no label ("") is a sentence of the
## letter, printed alone (Words.fact_line).


## One line of a letter, found by its `key`. `told` is what the line says after its label.
@abstract class Fact:
	extends StateRecord

	var key := ""
	var label: Variant = ""

	## A sentence, or a message the screen words.
	@abstract func told() -> Variant

	static func from_dict(row: Dictionary) -> Fact:
		var fact: Fact
		if row.has("claimed"):
			fact = Audited.new()
		elif row.has("exact"):
			fact = Exact.new()
		elif row.has("lo"):
			fact = Span.new()
		else:
			fact = Said.new()
		fact.read(row)
		return fact

	static func of_rows(rows: Array) -> Array[Fact]:
		var out: Array[Fact] = []
		out.assign(rows.map(from_dict))
		return out


## A number the crown knows.
class Exact:
	extends Fact

	var exact := 0

	func _init(p_key := "", p_label: Variant = "", value := 0) -> void:
		key = p_key
		label = p_label
		exact = value

	func told() -> Variant:
		return Msg.num(exact)


## The true figure of a governed flow, beside what its governor claims (AuditWriter).
class Audited:
	extends Exact

	var claimed := 0
	@export_group(_UNLESS_AT_REST)
	## The figures are goods, told at their worth in gold.
	var in_worth := false

	func _init(p_key := "", p_label: Variant = "", truth := 0, his_word := 0) -> void:
		super(p_key, p_label, truth)
		claimed = his_word

	## The books audited count goods: in carts a truth and a claim a few units apart read alike, so both are
	## told at their worth.
	func tell_in_worth() -> void:
		touch()
		in_worth = true

	## His word is named when the truth is not what he said.
	func told() -> Variant:
		if claimed == exact:
			return __figure(exact)
		return Msg.make("intel.reported", {"exact": __figure(exact), "claimed": __figure(claimed)})

	func __figure(value: int) -> Variant:
		return GoodsFigure._worth(value) if in_worth else Msg.num(value)


## A number known only to lie between two.
class Span:
	extends Fact

	var lo := 0
	var hi := 0
	@export_group(_UNLESS_AT_REST)
	## Where `lo` and `hi` count units of one good: the pool it goes into and what a unit is worth to it.
	var pool := ""
	var price_gold := 0

	func _init(p_key := "", p_label: Variant = "", low := 0, high := 0) -> void:
		key = p_key
		label = p_label
		lo = low
		hi = high

	## The figures count a good of `p_pool`, worth `p_price_gold` a unit: they are told in carts.
	func of_good(p_pool: String, p_price_gold: int) -> void:
		touch()
		pool = p_pool
		price_gold = p_price_gold

	## With no width it is one number, and a count of nobody is "none", not "≈ 0–0".
	func told() -> Variant:
		if lo != hi:
			return Msg.make("intel.span", {"lo": Msg.num(lo), "hi": Msg.num(hi)}) if pool == "" \
				else GoodsFigure._span(pool, lo * price_gold, hi * price_gold)
		return Msg.make("intel.none") if lo == 0 else Msg.make("intel.about", {"figure": __figure(lo)})

	func __figure(count: int) -> Variant:
		return Msg.num(count) if pool == "" else GoodsFigure.stored(pool, count * price_gold)


## A fact in words: a sentence, or a message the screen words.
class Said:
	extends Fact

	var text: Variant = ""

	func _init(p_key := "", p_label: Variant = "", p_text: Variant = "") -> void:
		key = p_key
		label = p_label
		text = p_text

	func told() -> Variant:
		return text


## What the page of the king's bond binds (Bond._write): the branches that read it, and the month they do.
class Terms:
	extends StateRecord

	var branches: Array[String] = []
	var due_tick := 0


## What a letter of the Marshal's on supplies, deserters or plunder is about (ArmyLetters._about).
class SupplyNews:
	extends StateRecord

	var about: Array[String] = []


## The battle a report tells of: its `details` (BattleReport.for_realm, null until it is over) and
## what was settled after it, already only what the crown may know.
class Fought:
	extends StateRecord

	var battle_id := -1
	var settlements: Array[KingReport.Settlement] = []
	@export_group(_UNLESS_AT_REST)
	var details: KingReport.Told = null

	func _new_part(field: String) -> StateRecord:
		return KingReport.Told.new() if field == "details" else super._new_part(field)

	## What a report (MissiveWriter._king_report_payload) says of it.
	static func of_report(report: KingReport) -> Fought:
		var fought := Fought.new()
		fought.battle_id = report.battle_id
		if report.details != null:
			fought.details = report.details.clone() as KingReport.Told
		for settlement in report.settlements:
			fought.settlements.append(settlement.clone() as KingReport.Settlement)
		return fought


## A fact, and the letter it was found in.
class Found:
	extends RefCounted

	var letter: Missive
	var fact: Fact


var id := 0
var kind := ""
var column := ""  ## how far it is to be believed: one of MissiveLog._COLUMNS
var day := 0
var title: Variant = ""
var facts: Array[Fact] = []
var opened := false  ## the king has read it, on his desk or in its dialog
@export_group(_UNLESS_AT_REST)
var seen := false    ## he knows of it from its dialog, not from the board (PostData.missives_seen_id)
var bond: Terms = null         ## a bond's page while the bond stands
@export_group(_FLAT_PARTS)
var supply: SupplyNews = null  ## a letter on supplies, deserters or plunder
var battle: Fought = null      ## a report of one battle
@export_group(_SAVED_BY_HAND)
var subject: MapTarget  ## what it is about, and where the map shows it; never changed
## The orders it offers, as they were written, saved as `actions`; never changed. A reader who checks
## them takes copies (MissiveBoard._orders_of).
var orders: Array[OrderOffer] = []


func _init(p_kind := "", p_column := "", p_day := 0, about: MapTarget = null, p_title: Variant = "",
		said: Array[Fact] = [], offers: Array[OrderOffer] = []) -> void:
	kind = p_kind
	column = p_column
	day = p_day
	subject = about
	title = p_title
	facts = said
	orders = offers


func _new_part(field: String) -> StateRecord:
	match field:
		"bond":
			return Terms.new()
		"supply":
			return SupplyNews.new()
		"battle":
			return Fought.new()
	return super(field)


static func from_dict(row: Dictionary) -> Missive:
	var m := Missive.new()
	m.read(row)
	return m


func to_dict() -> Dictionary:
	var row := super()
	row["subject"] = subject.to_dict()
	if not orders.is_empty():
		row["actions"] = orders.map(func(offer: OrderOffer) -> Dictionary: return offer.to_dict())
	return row


func read(row: Dictionary) -> void:
	var plain := row.duplicate()
	for key: String in ["subject", "facts", "actions"]:
		plain.erase(key)
	super(plain)
	subject = MapTarget.from_dict(row["subject"])
	facts = Fact.of_rows(row["facts"])
	orders.assign(row.get("actions", []).map(OrderOffer.from_dict))


func clone() -> Missive:
	var other := super() as Missive
	other.subject = subject
	other.orders = orders.duplicate()
	return other


func fingerprint() -> int:
	return hash([super(), subject.key(), orders.map(func(offer: OrderOffer) -> int: return offer.fingerprint())])


## Its line `key`, or null. Of two with one key the later stands.
func fact(line: String) -> Fact:
	for i in range(facts.size() - 1, -1, -1):
		if facts[i].key == line:
			return facts[i]
	return null
