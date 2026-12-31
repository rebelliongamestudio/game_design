class_name TownOutput
extends RefCounted
## What a town makes of a good in a month: a row of a map pack's economy/production.csv.

var burg_code := ""
var good_code := ""
var units := 0.0


static func of(line: CsvLine) -> TownOutput:
	var out := TownOutput.new()
	out.burg_code = line.text("burg_code")
	out.good_code = line.text("good_code")
	out.units = line.number("units")
	return out


static func key_of(burg: String, good: String) -> String:
	return "%s:%s" % [burg, good]


## What a town makes for war in a month.
class Works:
	extends RefCounted
	var gold := 0                  ## worth in all
	var family := ""               ## of its first good that war_works lists, and the mark it is drawn with
	var glyph := ""
	var goods: Array[Made] = []    ## most gold first, ties on the code


class Made:
	extends RefCounted
	var good := ""
	var units := 0.0
	var gold := 0

	func _init(p_good: String, p_units: float, p_gold: int) -> void:
		good = p_good
		units = p_units
		gold = p_gold


## Every town at or over war_works_min_gold, by its burg.
## A town none of whose strategic goods is listed in war_works is not a work.
static func works(repo: DataRepository) -> Dictionary[String, Works]:
	var kept := repo.derived_cache.bucket(&"town_works")
	if kept.has("works"):
		return kept["works"]
	var by: Dictionary = {}   # burg -> {good: units}
	for row: TownOutput in repo.production.values():
		var good := row.good_code
		var burg := row.burg_code
		if not repo.burgs.has(burg) or repo.goods_economy_of(good).pool != "strategic":
			continue
		if not by.has(burg):
			by[burg] = {}
		by[burg][good] = float((by[burg] as Dictionary).get(good, 0.0)) + row.units
	var floor_gold := int(repo.bal("war_works_min_gold"))
	var out: Dictionary[String, Works] = {}
	var burgs: Array = by.keys()
	burgs.sort()
	for burg: String in burgs:
		var here := Works.new()
		var codes: Array = (by[burg] as Dictionary).keys()
		codes.sort()
		for good: String in codes:
			var units := float(by[burg][good])
			var gold := roundi(units * float(repo.goods_economy_of(good).price_gold))
			here.gold += gold
			here.goods.append(Made.new(good, units, gold))
		if here.gold < floor_gold:
			continue
		here.goods.sort_custom(func(a: Made, b: Made) -> bool:
			return a.gold > b.gold or (a.gold == b.gold and a.good < b.good))
		var top := ""
		for made in here.goods:
			if repo.war_works.has(made.good):
				top = made.good
				break
		if top == "":
			continue
		here.family = repo.war_works[top].family
		here.glyph = repo.war_works[top].glyph
		out[burg] = here
	kept["works"] = out
	return out
