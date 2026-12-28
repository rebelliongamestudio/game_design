extends GutTest
## The subjects of the kernel's rules, in their order (docs/architecture/KERNEL_INTERNALS.md §1, #1536):
## a rule names its own subject and those before it, never a later one, so whoever changes a subject
## needs to know only what stands before it. Which file is a rule: test_kernel_layers.gd.
##
## - A file's folder under scripts/kernel/ is its subject. A new rule goes into the folder whose rules it
##   changes; the first in which it names nothing later is the lowest it can stand in.
## - LEFT: the pairs that still name a later subject, sorted. It only shrinks: nothing joins it, and a
##   pair that no longer occurs is taken out. A pair goes when what only looks into the state moves to
##   the record it reads, when the call moves up to the caller, or when the caller hands the value in,
##   not through a function that only passes the call on. One that could go only so stays, with a word why.
## - Rules of one subject may name each other.

const SourceCode := preload("res://tests/source_code.gd")
const Layers := preload("res://tests/kernel/test_kernel_layers.gd")

## Lowest first. Kernel, the way in, stands in no folder and above them all.
const SUBJECTS: Array[String] = [
	"base", "land", "people", "realm", "force", "march", "post", "sight", "battle", "siege", "regiments",
	"enemy", "council", "orders", "letters", "pages", "month", "",
]

const LEFT: Array[String] = [
	"FactionSystem -> TriggerDsl",
	"MarchClearance -> BattleWayRound",
	"StoryPeople -> TriggerDsl",
]


func test_no_rule_names_a_later_subject() -> void:
	var found := upward()
	var new := found.filter(func(e: String) -> bool: return not e in LEFT)
	assert_eq(new.size(), 0, "a rule names a later subject: move what it asks for down, or the call up (#1536): "
		+ ", ".join(new))
	var gone := LEFT.filter(func(e: String) -> bool: return not e in found)
	assert_eq(gone.size(), 0, "gone, take it out of LEFT: " + ", ".join(gone))
	var sorted := LEFT.duplicate()
	sorted.sort()
	assert_eq(LEFT, sorted, "sorted")


func test_every_rule_stands_in_a_subject() -> void:
	var them := rules()
	assert_gt(them.size(), 150, "the scan reads the rules")
	var astray := them.filter(func(path: String) -> bool: return not subject_of(path) in SUBJECTS)
	assert_eq(astray, [], "a rule stands in the folder of its subject")
	assert_eq(them.filter(func(path: String) -> bool: return subject_of(path) == ""),
		["res://scripts/kernel/kernel.gd"], "only the way in stands in no folder")


## The folder of a script of the kernel.
static func subject_of(path: String) -> String:
	return path.get_base_dir().trim_prefix("res://scripts/kernel").trim_prefix("/")


## Every reference of a rule to a rule of a later subject, "<class> -> <class>", sorted.
static func upward() -> Array:
	var out: Array = []
	var them := rules()
	for path: String in them:
		var place := SUBJECTS.find(subject_of(path))
		for target: String in SourceCode.named_by(path):
			if target in them and SUBJECTS.find(subject_of(target)) > place:
				out.append("%s -> %s" % [SourceCode.shown(path), SourceCode.shown(target)])
	out.sort()
	return out


## The scripts of the kernel that are rules.
static func rules() -> Array:
	return Layers.kernel_scripts().filter(func(path: String) -> bool: return Layers.layer_of(path) == Layers.RULES)
