class_name TierEffect
extends DevelopmentEffect
## What a development tier does to the realm that stands on it: a row of
## data/realm/development_tier_effects.csv.

var axis := ""
var tier := 0


static func of(line: CsvLine) -> TierEffect:
	var out := TierEffect.new()
	out.axis = line.text("axis")
	out.tier = line.whole("tier")
	out._take(line)
	return out
