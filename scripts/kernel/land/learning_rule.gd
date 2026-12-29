class_name LearningRule
extends WordedRow
## One of the things the king may have his realm learn at a tier of a development axis: a row of
## data/realm/learning.csv. What it brings: LearningEffect. The choosing: Learnings.

var code := ""
var axis := ""
var tier := 0
var gold := 0          ## paid from the treasury with the order
var days := 0          ## from the order until it is mastered
var other_score := 0   ## what the choice does to the realm's score on the other axis
var label := ""


static func of(line: CsvLine) -> LearningRule:
	var out := LearningRule.new()
	out.code = line.text("code")
	out.axis = line.text("axis")
	out.tier = line.whole("tier")
	out.gold = line.whole("gold")
	out.days = line.whole("days")
	out.other_score = line.whole("other_score")
	out.label = line.text("label")
	if not out.axis in DevelopmentTier.AXES:
		line.wrong("axis", "a thing is learned on one of the development axes")
	return out


func named() -> Variant:
	return said("label", label)


## The other development axis.
func other_axis() -> String:
	return DevelopmentTier.AXES[1 - DevelopmentTier.AXES.find(axis)]


## The things of one tier of `axis`, in the table's order.
static func at_tier(repo: DataRepository, axis: String, tier: int) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for code in repo.learnings:
		if repo.learnings[code].axis == axis and repo.learnings[code].tier == tier:
			out.append(repo.learnings[code])
	return out


## What `code`, once mastered, brings on `channel`.
static func worth(repo: DataRepository, code: String, channel: String) -> float:
	var sum := 0.0
	for row in repo.learning_effects:
		if row.code == code and row.channel == channel:
			sum += row.worth(repo)
	return sum
