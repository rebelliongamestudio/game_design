class_name ManorNames
extends RefCounted
## The manor table's names (MANOR_SYSTEM.md §1): one proper, unique name per
## land cell. A cell with a burg is named after it ("Shole Manor"); every
## other cell gets a name forged in its culture's style by NameForge, seeded
## from the map seed and the cell id, so
## tools/bake_manors.gd forges the same table from the same export. Pure.

## `specs`: [{cell_id, bank, burg_label, province_code, burg_code}]
## in any order; `banks`: {bank key: {names: PackedStringArray, min, max}}.
## Returns rows sorted by cell id.
static func _forge_table(map_seed: int, specs: Array, banks: Dictionary) -> Array[__Row]:
	var ordered := specs.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["cell_id"]) < int(b["cell_id"]))
	var models: Dictionary = {}
	var taken: Dictionary = {}
	var rows: Array[__Row] = []
	# Burg manors first: the town's name is spoken for before any forging.
	for spec: Dictionary in ordered:
		var burg := String(spec.get("burg_label", ""))
		if burg == "":
			continue
		var label := burg + " Manor"
		var n := 2
		while taken.has(label.to_lower()):
			label = "%s Manor %d" % [burg, n]
			n += 1
		taken[label.to_lower()] = true
		rows.append(_row(spec, label))
	for spec: Dictionary in ordered:
		if String(spec.get("burg_label", "")) != "":
			continue
		var key: Variant = spec.get("bank", 0)
		if not models.has(key):
			var bank: Dictionary = banks.get(key, {})
			models[key] = NameForge.chain(bank.get("names", PackedStringArray()))
		var bank_row: Dictionary = banks.get(key, {})
		var rng := RandomNumberGenerator.new()
		# Plain arithmetic, so the seed is the same on every platform.
		rng.seed = map_seed * 1000003 + int(spec["cell_id"])
		var label := NameForge.forge_unique(models[key], rng,
			int(bank_row.get("min", 5)), int(bank_row.get("max", 12)), taken)
		if label == "":
			label = "Manor %d" % int(spec["cell_id"])
		taken[label.to_lower()] = true
		rows.append(_row(spec, label))
	rows.sort_custom(func(a: __Row, b: __Row) -> bool:
		return a.cell_id < b.cell_id)
	_unique_codes(rows)
	return rows

## A manor of the pack: a row of its political/manors.csv.
class __Row:
	extends RefCounted
	var cell_id := -1
	var manor_code := ""
	var label := ""
	var province_code := ""
	var burg_code := ""

static func _row(spec: Dictionary, label: String) -> __Row:
	var out := __Row.new()
	out.cell_id = int(spec["cell_id"])
	out.manor_code = NameForge.slug(label)
	out.label = label
	out.province_code = String(spec.get("province_code", ""))
	out.burg_code = String(spec.get("burg_code", ""))
	return out

## Two labels can slug alike ("Aldern-Wick" / "Aldern Wick"); the later one
## takes a numbered code, so a code always names one manor.
static func _unique_codes(rows: Array[__Row]) -> void:
	var seen: Dictionary = {}
	for row in rows:
		var code := row.manor_code
		var n := 2
		while seen.has(code):
			code = "%s_%d" % [row.manor_code, n]
			n += 1
		row.manor_code = code
		seen[code] = true
