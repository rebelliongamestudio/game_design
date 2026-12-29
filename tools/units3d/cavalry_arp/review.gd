extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED cavalryman (scenes/models/units/cavalry.tscn), as the spearman's review.gd draws him:
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/cavalry_arp/review.gd -- --out DIR [--only NAME[,NAME…]]

const RIDER := [Vector3(0, 3.0, 15.0), Vector3(0, 1.5, 0), 30.0]
const NEAR := [Vector3(0, 2.4, 9.0), Vector3(0, 1.5, 0), 30.0]


func shots() -> Dictionary:
	return {
		"stands_front": [[["cavalry", "player_realm", "STANDBY", 0.0], ["cavalry", "raider_realm", "DEFEND", 0.0], ["cavalry", "neighbor_realm", "GARRISON", 0.0]], FRONT, 3.4, RIDER],
		"stands_back": [[["cavalry", "player_realm", "STANDBY", 0.0], ["cavalry", "raider_realm", "DEFEND", 0.0], ["cavalry", "neighbor_realm", "GARRISON", 0.0]], BACK, 3.4, RIDER],
		"close": [[["cavalry", "player_realm", "DEFEND", 0.0], ["cavalry", "raider_realm", "STANDBY", 0.0]], FRONT, 2.8, NEAR],
		"march": [[["cavalry", "player_realm", "MARCH", 0.0], ["cavalry", "player_realm", "MARCH", 0.33], ["cavalry", "player_realm", "MARCH", 0.66]], SIDE, 3.8, RIDER],
		"strikes": [[["cavalry", "player_realm", "ATTACK", 0.6757], ["cavalry", "player_realm", "ATTACK_CLEAVE", 0.4915], ["cavalry", "player_realm", "ATTACK_THRUST", 0.4615]], FRONT, 3.8, RIDER],
		"replies": [[["cavalry", "player_realm", "BLOCK", 0.28], ["cavalry", "player_realm", "HIT", 0.2], ["cavalry", "player_realm", "DEATH", 1.0]], FRONT, 3.8, RIDER],
	}
