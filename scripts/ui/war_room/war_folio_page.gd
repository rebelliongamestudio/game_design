class_name WarFolioPage
extends RefCounted
## The right page of the WAR ROOM's folio as it is laid: what the kernel says of a regiment (WarFolio._sections)
## in the order and under the headings of data/screens/war_room/war_folio_sections.csv, each arm's kit
## (war_equipment.csv) before what the arm is good against.


## The page's sections, {key, label, rows}, of `told`; one the table does not name is not on the page.
static func of(told: Array[WarFolio.Section]) -> Array:
	var out: Array = []
	for heading in LookTables.all().war_folio_sections:
		for section in told:
			if section.key == heading.key:
				out.append({"key": heading.key, "label": heading.named(),
					"rows": section.rows if section.arms.is_empty() else __with_the_kit(section)})
	return out


## The rows of the arms' section with the pieces each arm wears; what two arms share is told once, with the first.
static func __with_the_kit(section: WarFolio.Section) -> Array[WarFolio.Row]:
	var rows: Array[WarFolio.Row] = []
	var seen := {}
	for arm in section.arms:
		for piece in KitPiece.kit_of(arm):
			if not seen.has(piece.label):
				seen[piece.label] = true
				rows.append(WarFolio.Row.new(piece.named(), piece.noted()))
		rows.append_array(section.rows.filter(func(row: WarFolio.Row) -> bool: return row.arm == arm))
	return rows
