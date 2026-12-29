class_name BurnCampOrder
extends SheetOrder
## The order to burn an enemy camp (CampBurning) on its sheet: one of the regiments nearest to the camp is sent.

var host := ""
## Those who could be sent, the nearest first: whoever stood near as the sheet was opened stays on it.
var __near: Array[String] = []


func _init(session: Session, p_host: String) -> void:
	host = p_host
	__near = __nearest(session, int(session.kernel.data.bal("ui_sheet_choices")))
	if not __near.is_empty():
		chosen = __near[0]


func terms(session: Session) -> FactCard:
	return CampBurning.terms(session.kernel.data, session.kernel.state, chosen, host)


func request() -> ActionRequest:
	return ActionRequest.make("ARMY_MARCH", {"regiment": chosen, "burn": host})


func label() -> Dictionary:
	return Msg.make("order.burn.give")


func news(session: Session, sent: ActionRequest, outcome: OrderOutcome) -> Array[Dictionary]:
	return ArmyOrderNews.lines(session, [ArmyOrderNews.Given.new(sent, outcome)])


func who() -> Dictionary:
	return Msg.make("order.burn.who")


func choices(session: Session) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for code in __near:
		if session.kernel.state.regiments.has(code):
			out.append({"code": code, "named": Msg.make("words.regiment", {"regiment": code}), "force": Msg.make("order.sheet.force",
				{"men": Msg.num(MilitaryRoster.fit(session.kernel.state, code)), "km": __km_off(session, code)})})
	return out


func refusal(session: Session) -> Dictionary:
	if chosen == "":
		return Msg.make("order.burn.nobody")
	return ArmyOrderChecks.refusal(session, false, "ARMY_MARCH", chosen, {"burn": host})


func gold(session: Session) -> int:
	return ArmyOrderChecks.gold_of_sends(session, [[request()]]) if chosen != "" else 0


## The `most` regiments nearest to the camp that the kernel would send there; what only the clock or the treasury
## forbids keeps nobody off the list.
func __nearest(session: Session, most: int) -> Array[String]:
	var actions := session.kernel.engine.actions
	var ranked: Array = []
	for code: String in session.kernel.state.regiments:
		ranked.append([__km_off(session, code), code])
	ranked.sort()
	var out: Array[String] = []
	for row: Array in ranked:
		if out.size() >= most:
			break
		var march := ActionRequest.make("ARMY_MARCH", {"regiment": row[1], "burn": host})
		if Msg.is_ok(actions.validate_place(march, session.kernel.state)):
			out.append(row[1])
	return out


func __km_off(session: Session, code: String) -> int:
	var camp := HostMind.home_m(session.kernel.data, session.kernel.state, host)
	return roundi(sqrt(float(MapCoords.dist2(session.kernel.state.regiments[code].at(), camp))) / 1000.0)
