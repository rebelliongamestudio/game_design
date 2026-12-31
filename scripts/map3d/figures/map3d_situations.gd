class_name Map3DSituations
extends RefCounted
## What a figure on the 3D map is doing, as situation codes.
## A resolver reads the kernel's state and the battle's projection and says
## which situations hold; `map3d_animation.csv` says which clip each plays, and
## Map3DAnimator.pick takes the one of highest priority that has a row. Logic
## that needs code (a duel's schedule, a fall's timing, a step's rate) stays
## code and only says which situation it is in.
##
## Every code a resolver can emit is listed here; `test_map3d_animation_table`
## checks the table against this list both ways.

## A regiment's piece (regiment).
const MARCHING := "marching"
const GARRISONED := "garrisoned"
const STANDBY := "standby"
## The same, of a foot unit that stands on guard in its ranks (Map3DUnitGuard), and of those of its men who kneel:
## going down, held there, and getting up.
const GARRISONED_RANKS := "garrisoned_ranks"
const KNEEL_DOWN := "kneel_down"
const KNEEL_HELD := "kneel_held"
const KNEEL_UP := "kneel_up"
## The battle projection's action for a regiment (`map_units`), lower-cased.
const BATTLE_PREFIX := "battle_"
const BATTLE := ["battle_attack", "battle_defend", "battle_garrison", "battle_march"]
## A stance the regiment stands under (battle_stances.csv); a row is optional:
## a stance without one plays its order's clip.
const STANCE_PREFIX := "stance_"
## One figure of a battle group, or a duellist, finding its place (figure).
const FIGURE_STEPPING := "figure_stepping"
const FIGURE_HALTED := "figure_halted"
## An archer group's figure (volley) and one an arrow strikes.
const VOLLEY_LOOSE := "volley_loose"
const ARROW_STRUCK := "arrow_struck"
## A figure taken out of its group.
const FALLEN := "fallen"
## A courier (courier).
const COURIER_GALLOPING := "courier_galloping"
const COURIER_WAITING := "courier_waiting"
## A town's cart (town_cart).
const TOWN_CART_GOING := "town_cart_going"
const TOWN_CART_STANDING := "town_cart_standing"
## A regiment's mounted commander (commander).
const COMMANDER_GALLOP := "commander_gallop"
const COMMANDER_WALK := "commander_walk"
const COMMANDER_FIGHTING := "commander_fighting"
const COMMANDER_STANDING := "commander_standing"
## A man walking back into his rank after a rally, and a beaten unit's men leaving.
const RALLY_CLOSING := "rally_closing"
const LEAVING_FIELD := "leaving_field"
## A battle figure's stepped turn ending, walking or standing.
const TURN_WALKING_OFF := "turn_walking_off"
const TURN_SETTLED := "turn_settled"
## A man with a spear going down behind it for horse that charge him, held there, and getting up.
const BRACE_DOWN := "brace_down"
const BRACE_HELD := "brace_held"
const BRACE_UP := "brace_up"

## A stale sighting's ghost piece.
const GHOST_STANDING := "ghost_standing"
## A battle block's herald and standard-bearer (Map3DBattleSignals).
const SIGNAL_HERALD := "signal_herald"
const SIGNAL_STANDARD := "signal_standard"
## A duellist's guard; the guard between a chain's strikes; a figure let go.
const DUEL_GUARD := "duel_guard"
const CHAIN_GUARD := "chain_guard"
const FIGURE_RELEASED := "figure_released"

## The codes every table needs a row for (a stance's row is optional).
const REQUIRED := [MARCHING, GARRISONED, STANDBY, FIGURE_STEPPING, FIGURE_HALTED,
	VOLLEY_LOOSE, ARROW_STRUCK, FALLEN,
	COURIER_GALLOPING, COURIER_WAITING,
	TOWN_CART_GOING, TOWN_CART_STANDING,
	COMMANDER_GALLOP, COMMANDER_WALK, COMMANDER_FIGHTING, COMMANDER_STANDING,
	RALLY_CLOSING, LEAVING_FIELD, TURN_WALKING_OFF, TURN_SETTLED,
	GHOST_STANDING, SIGNAL_HERALD, SIGNAL_STANDARD, DUEL_GUARD, CHAIN_GUARD, FIGURE_RELEASED] + BATTLE
## A rider who charges: his lance coming down at the gallop, the gallop with it couched, his blow as he pulls up.
const CHARGE_LOWER := "charge_lower"
const CHARGE_RUN := "charge_run"
const CHARGE_STRIKE := "charge_strike"
const CHARGE_REAR := "charge_rear"  ## before a clash of horse: the horn sounds and his horse goes up
## A man horse strike in one of the GUARDS falls on his back or, spun by the horse, on his face, and gets up again
## (Map3DBattleFall; `fall`, `rise`).
const GUARDS := ["standby", "defend", "brace"]
const RIDDEN_DOWN := ["fall_standby_back", "fall_standby_side", "fall_defend_back", "fall_defend_side", "fall_brace_back", "fall_brace_side",
	"rise_standby_back", "rise_standby_side", "rise_defend_back", "rise_defend_side", "rise_brace_back", "rise_brace_side"]
## Those only an arm that has the clips has rows for.
const OF_SOME_ARMS := [GARRISONED_RANKS, KNEEL_DOWN, KNEEL_HELD, KNEEL_UP, BRACE_DOWN, BRACE_HELD, BRACE_UP, CHARGE_LOWER, CHARGE_RUN, CHARGE_STRIKE, CHARGE_REAR] + RIDDEN_DOWN


## The situation of a man who falls out of `guard`, one of GUARDS, `way` "back" or "side".
static func fall(guard: String, way: String) -> String:
	return "fall_%s_%s" % [guard, way]


## And of him getting up into it.
static func rise(guard: String, way: String) -> String:
	return "rise_%s_%s" % [guard, way]


## Whether `situation` is one a resolver can emit (`stances`: battle_stances' ids).
static func known(situation: String, stances: Array) -> bool:
	if situation in REQUIRED or situation in OF_SOME_ARMS:
		return true
	return situation.begins_with(STANCE_PREFIX) and situation.trim_prefix(STANCE_PREFIX) in stances


## A regiment's piece: it walks (`walking`, while the clock runs, or easing
## in); the battle projection's `battle_action` for it ("" outside a battle);
## its stance; its standing order, which its men stand under `on_guard` in their ranks or not. A stance's
## standing clip never applies under a march order.
static func regiment(walking: bool, order: String, stance: String, battle_action: String, on_guard := false) -> Array:
	var out: Array = []
	if walking:
		out.append(MARCHING)
	if battle_action != "":
		out.append(BATTLE_PREFIX + battle_action.to_lower())
	if stance != "" and order != ArmySystem.ORDER_MARCH:
		out.append(STANCE_PREFIX + stance)
	if on_guard:
		out.append(GARRISONED_RANKS)
	out.append(GARRISONED if order == ArmySystem.ORDER_GARRISON else STANDBY)
	return out


## A battle figure finding its place: stepping at `rate` (its ground over its
## stride), or held, or too slow to show a step.
static func figure(walking: bool, rate: float) -> String:
	return FIGURE_STEPPING if walking and absf(rate) >= 0.05 else FIGURE_HALTED


## A courier: galloping while he rides on a running clock, else waiting.
static func courier(moving: bool, clock_running: bool) -> String:
	return COURIER_GALLOPING if moving and clock_running else COURIER_WAITING


## A town's cart: on its way while the clock runs, else standing.
static func town_cart(going: bool) -> String:
	return TOWN_CART_GOING if going else TOWN_CART_STANDING


## A mounted commander standing with his piece (its `action`, whether it is `in_battle`): he
## commands a battle block that fights; he stands while his men stand or in a
## battle block's stand-off; marching, he gallops ahead of cavalry (`gallops`)
## and walks ahead of foot.
static func commander(action: String, in_battle: bool, gallops: bool, fight: bool = false) -> String:
	if in_battle and fight:
		return COMMANDER_FIGHTING
	if action != "MARCH" or in_battle:
		return COMMANDER_STANDING
	return COMMANDER_GALLOP if gallops else COMMANDER_WALK


## A battle figure's turn ending: walking on, or settling into its guard.
static func turn_end(walking: bool) -> String:
	return TURN_WALKING_OFF if walking else TURN_SETTLED
