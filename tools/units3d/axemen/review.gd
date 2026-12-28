extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED axeman (scenes/models/units/axemen.tscn): the spearman's check
## (tools/units3d/spearman/review.gd, whose header says how it draws) with the axeman's rows. Never --headless:
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/axemen/review.gd -- --out DIR [--only NAME[,NAME…]]
##
## `beside_*` stand him by the installed infantryman, whose body he shares; `strikes_*` hold each strike at its
## contact share (army_art.csv) and `after_*` a sixth of the clip later, where the wrist of a sword's cut was
## bent; `waiting` are the clips no hook plays yet; `close_*` are the axe arm.

## name: [figures, yaw, metres between the figures, camera]; a figure is [model, realm slot, clip, share].
const AXEMEN_SHOTS := {
	"beside_front": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["axemen", "raider_realm", "STANDBY", 0.0]],
		FRONT, 2.6, ROW],
	"beside_back": [[["infantry", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["axemen", "raider_realm", "STANDBY", 0.0]],
		BACK, 2.6, ROW],
	"stands_front": [[["axemen", "player_realm", "GARRISON", 0.0], ["axemen", "player_realm", "STANDBY", 0.0], ["axemen", "player_realm", "DEFEND", 0.0], ["axemen", "player_realm", "MARCH", 0.25]],
		FRONT, 2.6, ROW],
	"strikes_front_1": [[["axemen", "player_realm", "ATTACK", 0.58], ["axemen", "player_realm", "SLASH", 0.42], ["axemen", "player_realm", "ATTACK_VAR1", 0.46]],
		FRONT, 3.4, WIDE],
	"strikes_side_1": [[["axemen", "player_realm", "ATTACK", 0.58], ["axemen", "player_realm", "SLASH", 0.42], ["axemen", "player_realm", "ATTACK_VAR1", 0.46]],
		SIDE, 3.4, WIDE],
	"after_front_1": [[["axemen", "player_realm", "ATTACK", 0.75], ["axemen", "player_realm", "SLASH", 0.6], ["axemen", "player_realm", "ATTACK_VAR1", 0.62]],
		FRONT, 3.4, WIDE],
	"strikes_front_2": [[["axemen", "player_realm", "ATTACK_2", 0.49], ["axemen", "player_realm", "SLASH_2", 0.53], ["axemen", "player_realm", "SLASH_3", 0.44]],
		FRONT, 3.4, WIDE],
	"strikes_side_2": [[["axemen", "player_realm", "ATTACK_2", 0.49], ["axemen", "player_realm", "SLASH_2", 0.53], ["axemen", "player_realm", "SLASH_3", 0.44]],
		SIDE, 3.4, WIDE],
	"after_front_2": [[["axemen", "player_realm", "ATTACK_2", 0.65], ["axemen", "player_realm", "SLASH_2", 0.7], ["axemen", "player_realm", "SLASH_3", 0.6]],
		FRONT, 3.4, WIDE],
	"duel": [[["axemen", "player_realm", "BLOCK", 0.65], ["axemen", "player_realm", "BLOCK_2", 0.13], ["axemen", "player_realm", "HIT", 0.0541], ["axemen", "player_realm", "HIT_3", 0.1]],
		FRONT, 2.6, ROW],
	"waiting": [[["axemen", "player_realm", "WALL_HIT", 0.2], ["axemen", "player_realm", "WALL_CHOP", 0.35], ["axemen", "player_realm", "WALL_CHOP", 0.6], ["axemen", "player_realm", "TURTLE", 0.0], ["axemen", "player_realm", "KNEEL", 0.6]],
		FRONT, 2.6, WIDE],
	"waiting_side": [[["axemen", "player_realm", "WALL_HIT", 0.2], ["axemen", "player_realm", "WALL_CHOP", 0.35], ["axemen", "player_realm", "WALL_CHOP", 0.6], ["axemen", "player_realm", "TURTLE", 0.0], ["axemen", "player_realm", "KNEEL", 0.6]],
		SIDE, 2.6, WIDE],
	"close_guard_front": [[["axemen", "player_realm", "DEFEND", 0.0], ["axemen", "raider_realm", "GARRISON", 0.0]],
		FRONT, 2.2, CLOSE],
	"close_strike_front": [[["axemen", "player_realm", "ATTACK", 0.58], ["axemen", "raider_realm", "SLASH", 0.6]],
		FRONT, 2.6, CLOSE],
	"close_strike_side": [[["axemen", "player_realm", "ATTACK", 0.75], ["axemen", "raider_realm", "ATTACK_VAR1", 0.62]],
		SIDE, 2.6, CLOSE],
}


func shots() -> Dictionary:
	return AXEMEN_SHOTS
