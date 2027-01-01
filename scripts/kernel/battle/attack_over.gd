class_name AttackOver
extends News
## A regiment's order to attack a foe has come to its end (ArmyAttack.follow_day).

var said: Dictionary = {}   ## how, a message


## The news that brings `p_said` to the king.
static func _of(p_said: Dictionary) -> AttackOver:
	var out := AttackOver.new()
	out.said = p_said.duplicate(true)
	return out
