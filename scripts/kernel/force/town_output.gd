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


## Every town at or over war_works_min_gold: {burg: {gold, family, glyph,
## goods: [{good, units, gold}]}}, goods largest gold first (ties on the code).
## A town none of whose strategic goods is listed in war_works is not a work.
static func works(repo: DataRepository) -> Dictionary:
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
	var out: Dictionary = {}
	var burgs: Array = by.keys()
	burgs.sort()
	for burg: String in burgs:
		var goods: Array = []
		var total := 0
		var codes: Array = (by[burg] as Dictionary).keys()
		codes.sort()
		for good: String in codes:
			var units := float(by[burg][good])
			var gold := roundi(units * float(repo.goods_economy_of(good).price_gold))
			total += gold
			goods.append({"good": good, "units": units, "gold": gold})
		if total < floor_gold:
			continue
		goods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["gold"]) > int(b["gold"]) or (int(a["gold"]) == int(b["gold"]) and String(a["good"]) < String(b["good"])))
		var top := ""
		for g: Dictionary in goods:
			if repo.war_works.has(String(g["good"])):
				top = String(g["good"])
				break
		if top == "":
			continue
		var made := repo.war_works[top]
		out[burg] = {"gold": total, "family": made.family, "glyph": made.glyph, "goods": goods}
	kept["works"] = out
	return out
