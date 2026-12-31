extends GutTest
## The kernel's subjects in their three layers (docs/architecture/KERNEL_INTERNALS.md §1): the ground, what everybody
## stands on; the peers, who call one another; the top, which calls them all. Which file is a rule: test_kernel_layers.gd.
##
## - The first folder under scripts/kernel/ a file stands in is its subject; one inside it only sorts
##   the subject's files (orders/court). A new rule goes into the folder whose rules it changes.
## - `base` lies under all. The other subjects of the ground stand at one place, and so do the peers: each names those
##   beside it. TOP is an order: a rule there names its own subject and those before it.
## - LEFT: the pairs that still name a later one, sorted. It only shrinks: nothing joins it, and a
##   pair that no longer occurs is taken out. A pair goes when what only looks into the state moves to
##   the record it reads, when the call moves up to the caller, or when the caller hands the value in,
##   not through a function that only passes the call on.

const SourceCode := preload("res://tests/source_code.gd")
const Layers := preload("res://tests/kernel/test_kernel_layers.gd")

const GROUND: Array[String] = ["base", "land", "people", "realm", "market", "force"]
const PEERS: Array[String] = ["march", "post", "sight", "battle", "siege", "regiments", "enemy", "council", "letters"]
const TOP: Array[String] = ["orders", "pages", "month"]
## The way in: it stands in no folder, and above them all.
const KERNEL := "res://scripts/kernel/kernel.gd"

## The letters stood above the orders once: what they ask of them moves up to the pages, or down.
const LEFT: Array[String] = [
	"ArmyPlight -> SupplyRelief", "BattleLetters -> ActionSystem", "BattlePresentation -> ActionSystem",
	"BattlePresentation -> BattleWarrantOrder", "BattlePresentation -> CrownOrders", "BattlePresentation -> UnitTaskOrder",
	"MissiveBoard -> ActionSystem", "SupplyReading -> SupplyRelief",
]


func test_no_rule_names_a_later_subject() -> void:
	var found := upward()
	var new := found.filter(func(e: String) -> bool: return not e in LEFT)
	assert_eq(new.size(), 0, "a rule names a later subject: move what it asks for down, or the call up (#1536): "
		+ ", ".join(new))
	var gone := LEFT.filter(func(e: String) -> bool: return not e in found)
	assert_eq(gone.size(), 0, "gone, take it out of LEFT: " + ", ".join(gone))


func test_every_folder_of_the_kernel_is_in_one_layer() -> void:
	var there := Array(DirAccess.get_directories_at("res://scripts/kernel"))
	var named := GROUND + PEERS + TOP
	named.sort()
	there.sort()
	assert_eq(named, there as Array[String])


## Where a script stands: `base` lowest, then the ground's other subjects at one place, the peers at the next, and those of
## the top each at its own. One in no subject's folder stands below them all, so that whatever it names is above it.
static func place_of(path: String) -> int:
	if path == KERNEL:
		return 3 + TOP.size()
	var subject := subject_of(path)
	if subject in TOP:
		return 3 + TOP.find(subject)
	return 2 if subject in PEERS else mini(GROUND.find(subject), 1)


func test_who_stands_beside_whom() -> void:
	var at := func(subject: String) -> int: return place_of("res://scripts/kernel/%s/a.gd" % subject)
	for beside: Array in [GROUND.slice(1), PEERS]:
		assert_eq(beside.map(at), beside.map(func(_subject: String) -> int: return at.call(beside[0])), str(beside))
	var lowest_first := (["base", "land", "march"] + TOP).map(at)
	for i in range(1, lowest_first.size()):
		assert_lt(lowest_first[i - 1], lowest_first[i])


## The folder of its subject, "" for kernel.gd and for what is not the kernel's.
static func subject_of(path: String) -> String:
	var inside := path.get_base_dir().trim_prefix("res://scripts/kernel")
	return inside.get_slice("/", 1) if path.begins_with("res://scripts/kernel/") else ""


## Every reference of a rule to a rule of a later subject, "<class> -> <class>", sorted.
static func upward() -> Array:
	var out: Array = []
	var them := rules()
	for path: String in them:
		var place := place_of(path)
		for target: String in SourceCode.named_by(path):
			if target in them and place_of(target) > place:
				out.append("%s -> %s" % [SourceCode.shown(path), SourceCode.shown(target)])
	out.sort()
	return out


## The scripts of the kernel that are rules.
static func rules() -> Array:
	return Layers.kernel_scripts().filter(func(path: String) -> bool: return Layers.layer_of(path) == Layers.RULES)
