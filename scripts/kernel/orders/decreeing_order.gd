@abstract
class_name DecreeingOrder
extends CrownOrder
## An order that sends a decree: a law set (LawSetOrder), or a faction given what it demands (NegotiateOrder). The council
## judges the decree too, over the law itself: what it was and what it is now. ActionSystem asks these for it and no others.

## The minister who proposed the order, "" for nobody; ActionSystem says who, before `carry_out`.
var adviser := ""
## What the council judges the decree by (LawDecrees.judged_by); one sent again carries no value, and moves nobody.
## Empty until it is sent.
var decreed := {}
## The law's value before it.
var law_before := ""


## Whether the council judges the decree beside the order. An order that is its decree makes it its `judged`, and is
## judged once.
func is_judged_beside() -> bool:
	return not decreed.is_empty() and not is_same(judged, decreed)


## Sends the law's couriers (EventEffects.send_decree) and tells how many ride and how long the last takes. A law that
## costs opinion spares `proposer`.
func send_decree(law: String, wanted: Variant, proposer := "") -> void:
	var value := LawRule.canonical(data, law, wanted)
	law_before = LawSystem.decreed(data, state, law)
	var again := LawDecrees.is_resend(data, state, law, value)
	var sent := EventEffects.send_decree(data, state, effects, law, value, proposer)
	note("law", sent.reason)
	decreed = {"law": law, "resend": 1} if again else LawDecrees.judged_by(data, law, str(sent.was), value)
