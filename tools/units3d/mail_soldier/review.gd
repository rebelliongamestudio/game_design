extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED mail soldier as both his arms (scenes/models/units/infantry.tscn, axemen.tscn): the
## spearman's check (tools/units3d/spearman/review.gd, whose header says how it draws) with his rows. Never --headless:
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/mail_soldier/review.gd -- --out DIR [--only NAME[,NAME…]]
##
## `both_*`: the infantryman and the axeman in two realms' colours; `sword`, `axe`: the strikes at their contact share;
## `low`: the poses that bend skirt and mail the most; `belt_*`: the belt's hanging end on the skirt;
## `grip_*`: the hands on sword, axe and shield.

const NEAR := [Vector3(0, 1.45, 3.0), Vector3(0, 1.15, 0), 30.0]
const BELT := [Vector3(0, 0.95, 4.6), Vector3(0, 0.85, 0), 30.0]
const MAIL_SHOTS := {
	"both_front": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["axemen", "raider_realm", "STANDBY", 0.0]],
		FRONT, 2.6, ROW],
	"both_back": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["axemen", "raider_realm", "STANDBY", 0.0]],
		BACK, 2.6, ROW],
	"close_front": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "raider_realm", "GARRISON", 0.0]],
		FRONT, 1.9, CLOSE],
	"close_back": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "raider_realm", "GARRISON", 0.0]],
		BACK, 1.9, CLOSE],
	"sword": [[["infantry", "player_realm", "ATTACK", 0.5], ["infantry", "player_realm", "SLASH", 0.42], ["infantry", "player_realm", "ATTACK_VAR1", 0.46], ["infantry", "player_realm", "SLASH_2", 0.53]],
		FRONT, 2.8, WIDE],
	"axe": [[["axemen", "player_realm", "ATTACK", 0.4], ["axemen", "player_realm", "ATTACK", 0.58], ["axemen", "player_realm", "SLASH", 0.42], ["axemen", "player_realm", "WALL_CHOP", 0.35]],
		FRONT, 2.8, WIDE],
	"low": [[["axemen", "player_realm", "KNEEL", 0.5], ["axemen", "player_realm", "TURTLE", 0.0], ["infantry", "player_realm", "BRACE", 0.0], ["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.5]],
		FRONT, 2.6, ROW],
	"belt_1": [[["infantry", "player_realm", "GARRISON", 0.0], ["infantry", "player_realm", "DEFEND", 0.0], ["infantry", "player_realm", "STANDBY", 0.0], ["infantry", "player_realm", "MARCH", 0.25], ["infantry", "player_realm", "MARCH", 0.75]],
		180.0, 1.0, BELT],
	"belt_2": [[["axemen", "player_realm", "ATTACK", 0.58], ["infantry", "player_realm", "SLASH", 0.42], ["axemen", "player_realm", "SLASH_3", 0.44], ["infantry", "player_realm", "BLOCK_3", 0.6], ["infantry", "player_realm", "HIT_2", 0.3]],
		180.0, 1.0, BELT],
	"belt_3": [[["infantry", "player_realm", "BRACE", 0.0], ["axemen", "player_realm", "KNEEL", 0.5], ["axemen", "player_realm", "TURTLE", 0.0], ["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.5], ["infantry", "player_realm", "CHEER", 0.5]],
		180.0, 1.0, BELT],
	"grip_axe": [[["axemen", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "ATTACK", 0.58]],
		65.0, 1.3, NEAR],
	"grip_sword": [[["infantry", "player_realm", "GARRISON", 0.0], ["infantry", "player_realm", "ATTACK", 0.5]],
		65.0, 1.3, NEAR],
	"grip_shield": [[["infantry", "player_realm", "DEFEND", 0.0], ["axemen", "player_realm", "TURTLE", 0.0]],
		-100.0, 1.5, NEAR],
}


func shots() -> Dictionary:
	return MAIL_SHOTS
