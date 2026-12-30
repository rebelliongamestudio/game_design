extends GutTest
## The subjects of the kernel's rules, in their order (docs/architecture/KERNEL_INTERNALS.md §1, #1536):
## a rule names its own subject and those before it, never a later one, so whoever changes a subject
## needs to know only what stands before it. Which file is a rule: test_kernel_layers.gd.
##
## - The first folder under scripts/kernel/ a file stands in is its subject; one inside it only sorts
##   the subject's files (orders/court). A new rule goes into the folder whose rules it
##   changes; the first in which it names nothing later is the lowest it can stand in.
## - LEFT: the pairs that still name a later subject, sorted. It only shrinks: nothing joins it, and a
##   pair that no longer occurs is taken out. A pair goes when what only looks into the state moves to
##   the record it reads, when the call moves up to the caller, or when the caller hands the value in,
##   not through a function that only passes the call on. One that could go only so stays, with a word why.
## - Rules of one subject may name each other.

const SourceCode := preload("res://tests/source_code.gd")
const Layers := preload("res://tests/kernel/test_kernel_layers.gd")

## Lowest first.
const SUBJECTS: Array[String] = [
	"base", "land", "people", "realm", "force", "march", "post", "sight", "battle", "siege", "regiments",
	"enemy", "council", "orders", "letters", "pages", "month",
]
## The way in: it stands in no folder, and above them all.
const KERNEL := "res://scripts/kernel/kernel.gd"

const LEFT: Array[String] = []


func test_no_rule_names_a_later_subject() -> void:
	var found := upward()
	var new := found.filter(func(e: String) -> bool: return not e in LEFT)
	assert_eq(new.size(), 0, "a rule names a later subject: move what it asks for down, or the call up (#1536): "
		+ ", ".join(new))
	var gone := LEFT.filter(func(e: String) -> bool: return not e in found)
	assert_eq(gone.size(), 0, "gone, take it out of LEFT: " + ", ".join(gone))


## Where a rule stands in SUBJECTS. One in no subject's folder stands below them all, so that
## whatever it names is above it.
static func place_of(path: String) -> int:
	if path == KERNEL:
		return SUBJECTS.size()
	return SUBJECTS.find(path.get_base_dir().trim_prefix("res://scripts/kernel/").get_slice("/", 0))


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
