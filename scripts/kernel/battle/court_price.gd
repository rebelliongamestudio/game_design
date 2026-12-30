class_name CourtPrice
extends RefCounted
## What an answer before the lines costs the king at court (BattleParley._charge_court), each figure signed: legitimacy,
## and the opinion of councillors. 0 for what it leaves alone.

var legitimacy := 0
var every := 0     ## of each councillor
var bold := 0      ## of each bold one (council_bold_min)
var cautious := 0  ## of each cautious one (council_cautious_max)
var upright := 0   ## of each upright one, for his piety or his integrity (council_upright_min)


## Whether nobody at court minds.
func is_nothing() -> bool:
	return legitimacy == 0 and every == 0 and bold == 0 and cautious == 0 and upright == 0
