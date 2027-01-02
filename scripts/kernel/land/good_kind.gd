class_name GoodKind
extends WordedRow
## A good of the world: a row of a map pack's economy/goods.csv. What it is worth is its GoodWorth
## (DataRepository.goods_economy_of).

const __FOOD := "food"

var good_code := ""
var label := ""
var tags: Array[String] = []   ## what it is filed under, the first above all


static func _of(line: CsvLine) -> GoodKind:
	var out := GoodKind.new()
	out.good_code = line.text("good_code")
	out.label = line.text("label")
	out.tags = line.parts("tags")
	return out


func named() -> Variant:
	return said("label", label)


func first_tag() -> String:
	return tags[0] if not tags.is_empty() else ""


func is_food() -> bool:
	return tags.has(__FOOD)


## A good's name: its mirrored label (a message), its code for one the pack's
## goods.csv lacks.
static func label_of(repo: DataRepository, good_code: String) -> Variant:
	return repo.goods[good_code].named() if repo.goods.has(good_code) else good_code


## The tag a good is filed under — its first, which is the one the palette
## and the economy map colour by. "" when the good is unknown.
static func tag_of(repo: DataRepository, good_code: String) -> String:
	return repo.goods[good_code].first_tag() if repo.goods.has(good_code) else ""
