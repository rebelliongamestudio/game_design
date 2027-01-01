extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED scale soldier (scenes/models/units/scale_infantry.tscn): the spearman's check
## (tools/units3d/spearman/review.gd, whose header says how it draws) with his rows. Never --headless:
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/scale_soldier/review.gd -- --out DIR [--only NAME[,NAME…]]
##
## `beside_*`: between the infantryman and the heavy infantryman; `realms`: the dye of two realms; `strikes`, `low`,
## `march_side`, `rise`: the clips that work the skirt; `close_*`: scales, helmet and hands.

const NEAR := [Vector3(0, 1.4, 3.4), Vector3(0, 1.1, 0), 30.0]
const SCALE_SHOTS := {
	"beside_front": [[["infantry", "player_realm", "GARRISON", 0.0], ["scale_infantry", "player_realm", "GARRISON", 0.0], ["heavy_infantry", "player_realm", "GARRISON", 0.0]],
		FRONT, 2.6, ROW],
	"beside_back": [[["infantry", "player_realm", "GARRISON", 0.0], ["scale_infantry", "player_realm", "GARRISON", 0.0], ["heavy_infantry", "player_realm", "GARRISON", 0.0]],
		BACK, 2.6, ROW],
	"realms": [[["scale_infantry", "player_realm", "STANDBY", 0.0], ["scale_infantry", "raider_realm", "STANDBY", 0.0], ["scale_infantry", "player_realm", "DEFEND", 0.0], ["scale_infantry", "raider_realm", "MARCH", 0.3]],
		FRONT, 2.6, ROW],
	"strikes": [[["scale_infantry", "player_realm", "ATTACK", 0.5], ["scale_infantry", "player_realm", "SLASH", 0.42], ["scale_infantry", "player_realm", "ATTACK_VAR1", 0.46], ["scale_infantry", "player_realm", "SLASH_2", 0.53]],
		FRONT, 2.8, WIDE],
	"march_side": [[["scale_infantry", "player_realm", "MARCH", 0.0], ["scale_infantry", "player_realm", "MARCH", 0.25], ["scale_infantry", "player_realm", "MARCH", 0.5], ["scale_infantry", "player_realm", "MARCH", 0.75]],
		SIDE, 2.4, ROW],
	"low": [[["scale_infantry", "player_realm", "BRACE", 0.0], ["scale_infantry", "player_realm", "BLOCK_3", 0.6], ["scale_infantry", "player_realm", "DEATH", 1.0], ["scale_infantry", "player_realm", "CHEER", 0.5]],
		FRONT, 3.0, WIDE],
	"rise": [[["scale_infantry", "player_realm", "STANDBY_FALL_BACK", 1.0], ["scale_infantry", "player_realm", "STANDBY_RISE_BACK", 0.25], ["scale_infantry", "player_realm", "STANDBY_RISE_BACK", 0.5], ["scale_infantry", "player_realm", "STANDBY_RISE_BACK", 0.75]],
		FRONT, 3.0, WIDE],
	"close_front": [[["scale_infantry", "player_realm", "GARRISON", 0.0], ["scale_infantry", "raider_realm", "STANDBY", 0.0]],
		FRONT, 1.9, NEAR],
	"close_back": [[["scale_infantry", "player_realm", "GARRISON", 0.0], ["scale_infantry", "raider_realm", "STANDBY", 0.0]],
		BACK, 1.9, NEAR],
}


func shots() -> Dictionary:
	return SCALE_SHOTS
