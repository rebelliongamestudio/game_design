extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED halberdier (scenes/models/units/halberdier.tscn), staged, dressed and drawn as the
## spearman's is (tools/units3d/spearman/review.gd): beside the spearman in two realms' colours, in his stands,
## his thrusts and his falls, and close on the halberd's head and the fist. Never --headless:
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/halberdier/review.gd -- --out DIR [--only NAME[,NAME…]]

const HEAD := [Vector3(0, 1.9, 4.2), Vector3(0, 1.75, 0), 30.0]
const HIS := {
	"beside_front": [[["spearman", "player_realm", "GARRISON", 0.0], ["halberdier", "player_realm", "GARRISON", 0.0], ["spearman", "raider_realm", "STANDBY", 0.0], ["halberdier", "raider_realm", "STANDBY", 0.0]],
		FRONT, 2.6, ROW],
	"stands_front": [[["halberdier", "player_realm", "MARCH", 0.0], ["halberdier", "player_realm", "STANDBY", 0.0], ["halberdier", "player_realm", "DEFEND", 0.0], ["halberdier", "player_realm", "CHEER", 0.5]],
		FRONT, 2.6, TALL],
	"attack": [[["halberdier", "player_realm", "ATTACK", 0.15], ["halberdier", "player_realm", "ATTACK", 0.4242], ["halberdier", "player_realm", "ATTACK_2", 0.4242], ["halberdier", "player_realm", "BLOCK", 0.5135]],
		SIDE, 3.4, WIDE],
	"falls": [[["halberdier", "player_realm", "DEATH", 0.35], ["halberdier", "player_realm", "DEATH", 1.0], ["halberdier", "player_realm", "DEATH_2", 0.35], ["halberdier", "player_realm", "DEATH_2", 1.0]],
		FRONT, 3.4, WIDE],
	"turn": [[["halberdier", "player_realm", "PIVOT_LEFT", 0.0], ["halberdier", "player_realm", "PIVOT_LEFT", 0.35], ["halberdier", "player_realm", "PIVOT_RIGHT", 0.65], ["halberdier", "player_realm", "PIVOT_RIGHT", 1.0]],
		FRONT, 2.6, ROW],
	"close_head": [[["halberdier", "player_realm", "GARRISON", 0.0], ["halberdier", "raider_realm", "GARRISON", 0.0]],
		SIDE, 1.8, HEAD],
}


func shots() -> Dictionary:
	return HIS
