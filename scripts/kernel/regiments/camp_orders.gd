class_name CampOrders
extends RefCounted
## What the king may order about a regiment's camp (docs/design/GAME_RULES.md, "Camps"): that it makes one
## where it stands, that it takes it down, and that it drills there alone. The first two ride with a
## courier and take effect when he arrives; the drill, as the whole army's, names no place and needs none.

const PITCH := "ARMY_CAMP"  ## params: regiment
const STRIKE := "ARMY_CAMP_STRIKE"  ## params: regiment
const DRILL := "ARMY_DRILL"  ## params: regiment


## Why the order to `code`, a land regiment of the crown's, cannot be given now; Msg.ok() when it can.
## One on the march halts to make its camp: what the ground there is, it finds out.
static func pitch_refusal(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	var entry := Units.record_or_start(repo, state, code)
	if __fights(state, code, entry):
		return Msg.make("order.refused.camp_in_battle", {"regiment": code})
	if CampSystem.is_building(entry) or CampSystem.lives_in(entry):
		return Msg.make("order.refused.camp_stands", {"regiment": code})
	return Msg.ok() if entry.order == ArmySystem.ORDER_MARCH else CampSystem.ground_refusal(repo, state, code)


static func strike_refusal(state: GameState, code: String) -> Dictionary:
	var entry: Regiment = state.regiments.get(code)
	if entry != null and CampSystem.is_packing(entry):
		return Msg.make("order.refused.camp_coming_down", {"regiment": code})
	if entry == null or not (CampSystem.is_building(entry) or CampSystem.lives_in(entry)):
		return Msg.make("order.refused.no_camp", {"regiment": code})
	return Msg.ok()


static func drill_refusal(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	if not code in ArmyTraining.under_orders(repo, state):
		return Msg.make("order.refused.not_yours", {"regiment": code}) if Units.row(repo, code, state) != null \
			else Msg.make("order.refused.no_regiment", {"code": code})
	if HouseLevies.engaged(repo, state, code):
		return Msg.make("order.refused.camp_in_battle", {"regiment": code})
	if not CampSystem.lives_in(state.regiments[code]):
		return Msg.make("order.refused.drill_no_camp", {"regiment": code})
	if state.regiments[code].training >= int(repo.bal("drill_training_most")):
		return Msg.make("order.refused.drill_known", {"regiment": code})
	return Msg.ok()


## The gold the drill of `code` alone takes; 0 for one that is not there.
static func drill_price(repo: DataRepository, state: GameState, code: String) -> int:
	return ArmyTraining.price_of(repo, state, code) if state.regiments.has(code) else 0


## The order to make a camp has reached `code`: it halts, and begins. Msg.ok(), or why it cannot.
## `today_is_over` as in CampSystem.pitch.
static func pitch(repo: DataRepository, state: GameState, code: String, today_is_over: bool) -> Dictionary:
	if not state.regiments.has(code):
		return Msg.make("order.refused.no_regiment", {"code": code})
	var why := pitch_refusal(repo, state, code)
	if not Msg.is_ok(why):
		return why
	ArmyRoute.set_garrison(repo, state, code)
	CampSystem.pitch(state, code, today_is_over)
	return Msg.ok()


## The order to take the camp down has reached `code`.
static func strike(state: GameState, code: String, today_is_over: bool) -> Dictionary:
	var why := strike_refusal(state, code)
	if Msg.is_ok(why):
		CampSystem.strike(state, code, today_is_over)
	return why


## Whether it is in a battle, or on its way out of one.
static func __fights(state: GameState, code: String, entry: Regiment) -> bool:
	return Battle.of(state, code) != null or entry.tie.battle_retreat or entry.tie.disengaging != 0
