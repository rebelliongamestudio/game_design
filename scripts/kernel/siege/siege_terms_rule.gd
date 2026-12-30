class_name SiegeTermsRule
extends RefCounted
## What a town must have come to before its garrison leaves it so: a row of data/battle/siege_terms.csv.

var garrison := ""          ## one of SiegeOffer.GARRISON
var demand := 0             ## the points from which it accepts (SiegeTerms.__weigh)
var food_permille := 0      ## it hears of it with this much of its food left, or less
var breach_opens := false   ## or once its walls are broken, or where it has none
var morale := -1            ## the morale of those who leave so, -1 for no change


static func of(line: CsvLine) -> SiegeTermsRule:
	var out := SiegeTermsRule.new()
	out.garrison = line.text("garrison")
	out.demand = line.whole("demand")
	out.food_permille = line.whole("food_permille")
	out.breach_opens = line.flag("breach_opens")
	out.morale = line.whole("morale")
	return out
