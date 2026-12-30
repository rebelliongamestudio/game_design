class_name AttackOver
extends News
## A regiment's order to attack a foe (ArmyAttack), or to burn his camp (CampBurning), has come to its end.

var said: Dictionary = {}   ## how, a message


static func of(p_said: Dictionary) -> AttackOver:
	var out := AttackOver.new()
	out.said = p_said.duplicate(true)
	return out
