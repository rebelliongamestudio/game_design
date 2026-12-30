extends "res://tools/units3d/spearman/review.gd"
## Look check of the INSTALLED infantryman (or another arm of the foot) falling under a horse, getting up and kneeling on guard, in a real Godot
## window, dressed as the map dresses him (the spearman's check, with these rows):
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/infantry_arp/falls_review.gd -- --out DIR [--only NAME[,NAME…]] [--arm UNIT]

const LOW := [Vector3(0, 3.6, 9.5), Vector3(0, 0.55, 0), 34.0]
const FALLS := {
	"kneel_front": [[["infantry", "player_realm", "CROUCH_IN", 0.5], ["infantry", "player_realm", "BRACE", 0.0], ["infantry", "raider_realm", "BRACE", 0.4], ["infantry", "player_realm", "CROUCH_OUT", 0.5]],
		FRONT, 2.4, LOW],
	"kneel_back": [[["infantry", "player_realm", "CROUCH_IN", 0.5], ["infantry", "player_realm", "BRACE", 0.0], ["infantry", "raider_realm", "BRACE", 0.4], ["infantry", "player_realm", "CROUCH_OUT", 0.5]],
		BACK, 2.4, LOW],
	"fall_back": [[["infantry", "player_realm", "STANDBY_FALL_BACK", 0.25], ["infantry", "player_realm", "STANDBY_FALL_BACK", 0.5], ["infantry", "player_realm", "STANDBY_FALL_BACK", 0.7], ["infantry", "player_realm", "STANDBY_FALL_BACK", 1.0]],
		FRONT, 2.6, LOW],
	"rise_back": [[["infantry", "player_realm", "STANDBY_RISE_BACK", 0.17], ["infantry", "player_realm", "STANDBY_RISE_BACK", 0.34], ["infantry", "player_realm", "STANDBY_RISE_BACK", 0.51], ["infantry", "player_realm", "STANDBY_RISE_BACK", 0.7]],
		FRONT, 2.6, LOW],
	"fall_side": [[["infantry", "player_realm", "STANDBY_FALL_SIDE", 0.25], ["infantry", "player_realm", "STANDBY_FALL_SIDE", 0.45], ["infantry", "player_realm", "STANDBY_FALL_SIDE", 0.65], ["infantry", "player_realm", "STANDBY_FALL_SIDE", 1.0]],
		FRONT, 2.6, LOW],
	"rise_side": [[["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.17], ["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.35], ["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.51], ["infantry", "player_realm", "STANDBY_RISE_SIDE", 0.7]],
		FRONT, 2.6, LOW],
}


## The rows, for the arm `--arm` names when one is given.
func shots() -> Dictionary:
	var args := OS.get_cmdline_user_args()
	if not args.has("--arm"):
		return FALLS
	return str_to_var(var_to_str(FALLS).replace("\"infantry\"", "\"%s\"" % args[args.find("--arm") + 1]))
