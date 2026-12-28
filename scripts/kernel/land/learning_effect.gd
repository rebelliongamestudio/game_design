class_name LearningEffect
extends DevelopmentEffect
## What a thing the realm has mastered brings it: a row of data/realm/learning_effects.csv.

var code := ""         ## the thing (LearningRule.code)


static func of(line: CsvLine) -> LearningEffect:
	var out := LearningEffect.new()
	out.code = line.text("code")
	out._take(line)
	return out
