class_name AuditOrder
extends CrownOrder
## LEDGER_AUDIT: the crown's clerks go through the books of a flow (Governance). They find every man's uncaught
## skim on it, the governor's now or one the flow was taken from, and write to the king. params: flow.


func refusal(_fee: float) -> Dictionary:
	var flow := String(params.get("flow", ""))
	if not data.ledger_governance.has(flow):
		return Msg.make("order.refused.no_flow", {"flow": flow})
	# The building works keep no books: nothing to audit until their master has a skim to hide.
	if not Governance.keeps_books(data, flow):
		return Msg.make("order.refused.audit_no_books", {"flow": flow})
	if Governance.governor_of(data, state, flow) == "":
		return Msg.make("order.refused.audit_no_governor", {"flow": flow})
	return Msg.ok()


func carry_out() -> void:
	var flow := String(params["flow"])
	(state.characters[Governance.governor_of(data, state, flow)] as Character).change_opinion(int(data.bal("gov_audited_opinion")),
		Msg.make("opinion.reason.audited", {"flow_lower": flow}), state.tick)
	var found := Governance.skimmers_of(state, flow)
	for who: String in found:
		__catch(who, flow)
	if found.is_empty():
		note("council", Msg.make("outcome.council.books_in_order", {"flow_lower": flow}))


## The letter is written LAST: the governor's opinion sets how well he runs the flow, so its figures are the flow
## as it runs once every opinion the order moves has moved. An audit is a snapshot of ITS month: the LEDGER
## counts it only in the month it was filed (Ledger._audit_figure). The crown's own audit of its own flow is
## ground truth.
func conclude() -> void:
	var flow := String(params["flow"])
	MissiveLog.add(data, state, Missive.new("audit", "truth", state.absolute_day(), MapTarget.ledger(flow),
		Msg.make("letter.title.audit", {"flow": flow}), AuditWriter.facts(data, state, flow)))


## One man caught skimming `flow`: his `caught` entry, his record line and the opinion it costs him; his count on
## that flow starts again.
func __catch(who: String, flow: String) -> void:
	var amount := Governance.skimmed_on(state, who, flow)
	state.caught.append(CaughtSkim.new(who, flow, state.absolute_day(), amount))
	if not state.records.has(who):
		state.records[who] = []
	state.records[who].append(Msg.make("record.caught_skimming",
		{"flow": flow, "season": state.season(), "year": state.year(), "gold": amount}))
	var his: Dictionary = state.skims[who]
	his.erase(flow)
	if his.is_empty():
		state.skims.erase(who)
	if state.characters.has(who):
		(state.characters[who] as Character).change_opinion(int(data.bal("gov_caught_opinion")),
			Msg.make("opinion.reason.caught_skimming", {"flow_lower": flow}), state.tick)
	note("council", Msg.make("outcome.council.caught_skimming", {"character": who, "flow_lower": flow, "gold": amount}))
