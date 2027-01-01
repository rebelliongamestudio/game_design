class_name LawSetOrder
extends DecreeingOrder
## LAW_SET: the king decrees a law's value, and couriers carry it to every place it holds in (LawDecrees;
## docs/design/GAME_RULES.md, "Laws"). The value that stands already is sent again to the places it is missing in.
## params: law, value.


## A model may send a number or null for either.
func refusal(_fee: float) -> Dictionary:
	var law := str(params.get("law", ""))
	var why := LawDecrees.refusal_of(data, state, law, LawRule.canonical(data, law, params.get("value", "")))
	if not Msg.is_ok(why.error):
		return why.error
	if Purses.available_gold(state) < why.price:
		return Purses.too_dear(state, why.price, Msg.make("order.refused.decree_reserved_rewards"))
	return Msg.ok()


## Each law's code, label, values and the value decreed now: the model cannot read data/realm/laws.csv.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = [OrderChoice.new("Laws for %s (law: label, values, decreed now):" % request.action_code)]
	for law in data.laws:
		var rule := data.laws[law]
		var span := "%d..%d" % [rule.lowest, rule.highest] if rule.is_range() else "|".join(PackedStringArray(rule.options))
		out.append(OrderChoice.new("  %s: %s, %s, now %s" % [law, rule.label, span, LawSystem.decreed(data, state, law)]))
	return out


func _is_judged_beside() -> bool:
	return false


func carry_out() -> void:
	_send_decree(str(params["law"]), params["value"], adviser)
	judged = decreed
