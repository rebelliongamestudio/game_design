class_name ArmyOrderNews
extends RefCounted
## What the news bar says when the king has given regiments their orders. An order given to several at once
## is one line for all whom it goes to alike; each refusal is a line of its own.


## An order given to one regiment, and what came of it.
class Given:
	extends RefCounted
	var request: ActionRequest
	var outcome: OrderOutcome

	func _init(p_request: ActionRequest, p_outcome: OrderOutcome) -> void:
		request = p_request
		outcome = p_outcome


## The lines that several regiments share, by the key of one regiment's: the same with {who} for {regiment}.
const TOGETHER: Dictionary[String, String] = {
	"ui.map.army.courier_will_ride": "ui.map.army.couriers_will_ride",
	"outcome.courier.rides": "ui.map.army.couriers_ride", "outcome.courier.carries_too": "ui.map.army.couriers_ride",
	"outcome.courier.king_direct": "ui.map.army.king_direct_to"}
## The orders that wait for play on a stopped clock, besides those of supply.
const WAITING: Array[String] = ["ARMY_MARCH", "ARMY_GARRISON", "ARMY_STANCE", "ARMY_SEAT",
	CampOrders.PITCH, CampOrders.STRIKE]


static func lines(session: Session, given: Array[Given]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var shared: Dictionary[String, Array] = {}   # what they share -> the lines of the regiments
	for one in given:
		if not one.outcome.ok:
			out.append(one.outcome.error)
			continue
		# a draft the order set aside is said even on a stopped clock
		out.append_array(one.outcome.reasons_under("war_draft"))
		var line := __line(session, one)
		if TOGETHER.has(Msg.key_of(line)):
			(shared.get_or_add("%s %s" % [TOGETHER[line["key"]], line["params"].get("what", "")], []) as Array).append(line)
		elif not line.is_empty():
			out.append(line)
	for alike: Array in shared.values():
		out.append(alike[0] if alike.size() == 1 else __together(alike))
	return out


## What came of one order; {} when there is nothing to say. An order on a stopped clock waits for play, and
## since it rides by courier, who waits in the capital with it.
static func __line(session: Session, one: Given) -> Dictionary:
	var action := one.request.action_code
	if session.clock.speed <= 0 and (action in WAITING or action.begins_with("SUPPLY_")):
		var code: String = one.request.params["regiment"]
		if CourierSystem.carries_orders(Units.row(session.kernel.data, code, session.kernel.state)):
			return Msg.make("ui.map.army.courier_will_ride", {"regiment": code})
		if action == "ARMY_MARCH":
			return Msg.make("ui.map.army.will_set_out", {"regiment": code})
	var told := one.outcome.reasons_under("army")
	return told[0] if not told.is_empty() else {}


## One line for `alike`; of the days their couriers ride it says the most.
static func __together(alike: Array) -> Dictionary:
	var said: Dictionary = alike[0]["params"].duplicate()
	said.erase("regiment")
	said["who"] = Msg.short_list(alike.map(func(line: Dictionary) -> Dictionary:
		return Msg.make("words.regiment", {"regiment": line["params"]["regiment"]})))
	if said.has("n"):
		said["n"] = alike.map(func(line: Dictionary) -> int: return line["params"]["n"]).max()
	return Msg.make(TOGETHER[alike[0]["key"]], said)
