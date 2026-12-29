class_name ArmyFoeOrders
extends RefCounted
## The order rows that name an enemy, as ArmyOrderMenu lays them: Attack on a foe the crown sees,
## and Pursue and Retreat for units in a battle (ArmyOrderChecks.send_row).
## Static; each takes the menu's session.

## The battle tasks offered here (behaviors.csv) -> the row's words and what it does.
const TASKS := {"pursue": ["order.foe.pursue.label", "order.foe.pursue.hint"],
	"retreat": ["order.foe.retreat.label", "order.foe.retreat.hint"]}


## Attack `foe` with `codes`.
static func attack(session: Session, codes: Array, foe: String) -> Dictionary:
	var params := {"foe": foe}
	var judged := codes.map(func(code: String) -> Dictionary:
		return {"request": ActionRequest.make("ARMY_MARCH", params.merged({"regiment": code})),
			"why": ArmyOrderChecks.refusal(session, false, "ARMY_MARCH", code, params)})
	return __row(session, Msg.make("order.foe.attack.label", {"regiment": foe}), Msg.make("order.foe.attack.hint"), judged)


## Pursue and Retreat for those of `codes` in a battle; [] when none is.
static func in_battle(session: Session, codes: Array) -> Array:
	var fighting := codes.filter(func(code: String) -> bool:
		return session.kernel.battles.battle_of(code) >= 0)
	if fighting.is_empty():
		return []
	return TASKS.keys().map(func(task: String) -> Dictionary:
		var hint := session.kernel.battles.retreat_text(fighting, TASKS["retreat"][1], "order.foe.retreat.hint_struck") \
			if task == "retreat" else Msg.make(TASKS[task][1])
		return __row(session, Msg.make(TASKS[task][0]), hint, fighting.map(func(code: String) -> Dictionary:
			var quote := session.kernel.battles.task_quote(code, task)
			return {"request": quote.request, "why": quote.reason})))


static func __row(session: Session, label: Dictionary, hint: Dictionary, judged: Array) -> Dictionary:
	return ArmyOrderChecks.send_row(session, label, hint, judged,
		ArmyOrderChecks.gold_of_sends(session, ArmyOrderChecks.sends_of(judged)))
