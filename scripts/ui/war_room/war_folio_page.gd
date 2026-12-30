class_name WarFolioPage
extends RefCounted
## The right page of the WAR ROOM's folio as it is laid: what the kernel says of a regiment (WarFolio.sections)
## in the order and under the headings of data/screens/war_room/war_folio_sections.csv, each arm's kit
## (war_equipment.csv) before what the arm is good against.


## The page's sections, {key, label, rows}, of `told`; one the table does not name is not on the page.
static func of(told: Array) -> Array:
	var out: Array = []
	for heading in LookTables.all().war_folio_sections:
		for section: Dictionary in told:
			if section["key"] == heading.key:
				out.append({"key": heading.key, "label": heading.named(),
					"rows": __with_the_kit(section) if section.has("arms") else section["rows"]})
	return out


## The rows of the arms' section with the pieces each arm wears; what two arms share is told once, with the first.
static func __with_the_kit(section: Dictionary) -> Array:
	var rows: Array = []
	var seen := {}
	for arm: String in section["arms"]:
		for piece in KitPiece.kit_of(arm):
			if not seen.has(piece.label):
				seen[piece.label] = true
				rows.append({"label": piece.named(), "text": piece.noted(), "code": ""})
		rows.append_array((section["rows"] as Array).filter(func(row: Dictionary) -> bool: return row["arm"] == arm))
	return rows
