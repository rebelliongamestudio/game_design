class_name CouncilDebates
extends RefCounted
## Council debates (COUNCIL_SYSTEM.md, "Council debates"): two ministers whom one decision of
## the king's moved opposite ways fall out over it, and he rules by COUNCIL_DEBATE_RULE.
## One stands at a time (GameState.debate); after it the council rests for the order's own
## cooldown. No random number. The lines and what a ruling moves are the `debate_*` rows of
## data/council/balance.csv.

const RULE := "COUNCIL_DEBATE_RULE"
## The `side` of a ruling that takes neither.
const NEITHER := "neither"


## The debate that waits for the king, null for none: one whose minister has left the council
## is over.
static func standing(state: GameState) -> CouncilDebate:
	var debate := state.debate
	if debate == null or not __sits(state, debate.favours) or not __sits(state, debate.opposes):
		return null
	return debate


## After a decision of the king's: `sig` its signature and `drift` what it moved in the council.
## Opens a debate where two ministers clash over it and the council is not at rest, with a
## letter to the king. A decree is told by its `law` and the value it had before (`law_before`).
static func open(data: DataRepository, state: GameState, order: String, label: Variant,
		sig: Dictionary, drift: Array[Change.OfOpinion], law := "", law_before := "") -> void:
	if standing(state) != null or int(state.cooldowns.get(RULE, 0)) > state.tick:
		return
	var debate := clash(data, state, sig, drift)
	if debate == null:
		return
	debate.order = order
	debate.label = label
	debate.since_day = state.absolute_day()
	if law != "":
		debate.law = law
		debate.was = int(law_before) if LawSystem.def(data, law).is_range() else law_before
	state.debate = debate
	MissiveLog.add(data, state, CouncilLetters.council_debate(debate))


## The two who clash over a decision, null where nobody does: it moved one up and the other
## down, for the same axis, on which it is no trifle and they lie far apart, and both have the
## temper to say so. Of several pairs the one farthest apart, then the first by seat.
static func clash(data: DataRepository, state: GameState, sig: Dictionary, drift: Array[Change.OfOpinion]) -> CouncilDebate:
	var found: CouncilDebate = null
	var widest := data.bal("debate_distance")
	var hot := drift.filter(func(moved: Change.OfOpinion) -> bool:
		return int((state.characters[moved.character_id] as Character).attributes["temper"]) >= int(data.bal("debate_temper")))
	for one: Change.OfOpinion in hot:
		for two: Change.OfOpinion in hot:
			if one.delta <= 0.0 or two.delta >= 0.0:
				continue
			var ones: Dictionary = (state.characters[one.character_id] as Character).ideology
			var twos: Dictionary = (state.characters[two.character_id] as Character).ideology
			var axis := OpinionDrift.dominant_axis(sig, ones)
			if axis != OpinionDrift.dominant_axis(sig, twos) or absf(float(sig[axis])) < data.bal("debate_weight"):
				continue
			var apart := absf(float(ones[axis]) - float(twos[axis]))
			if apart > widest or (found == null and apart == widest):
				widest = apart
				found = CouncilDebate.new()
				found.favours = one.character_id
				found.opposes = two.character_id
				found.axis = axis
	return found


## Whether the decree quarrelled over can still be taken back: it is the one that stands, the king
## has not decreed that law anew.
static func __withdrawable(state: GameState, debate: CouncilDebate) -> bool:
	if debate.law == "":
		return false
	var now: LawDecree = state.law_decree.get(debate.law)
	return now != null and now.day == debate.since_day and LawEffects.phrase(debate.law, now.value) == debate.label


## Whether a ruling's `params` ask for the decree to be taken back with it.
static func withdraws(params: Dictionary) -> bool:
	return str(params.get("withdraw", false)) == "true"


## Whether one of the answers `offers` gave takes the decree back.
static func can_withdraw(answers: Array[OrderOffer]) -> bool:
	return answers.any(func(offer: OrderOffer) -> bool: return withdraws(offer.request.params))


## Why COUNCIL_DEBATE_RULE is refused, Msg.ok() when it may be given.
static func refusal(state: GameState, params: Dictionary) -> Dictionary:
	var debate := standing(state)
	if debate == null:
		return Msg.make("order.refused.no_debate")
	var side := str(params.get("side", ""))
	if side != NEITHER and not debate.has(side):
		return Msg.make("order.refused.debate_bad_side", {"character": debate.favours, "character_to": debate.opposes})
	if withdraws(params) and (side != debate.opposes or not __withdrawable(state, debate)):
		return Msg.make("order.refused.debate_nothing_to_withdraw")
	return Msg.ok()


## The king's answers to the debate that broke out on `day`; none once it is over. Over a decree that
## still stands there is one more: for the one against it, and the decree taken back.
static func offers(state: GameState, day: int) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	var debate := standing(state)
	if debate == null or debate.since_day != day:
		return out
	for who: String in [debate.favours, debate.opposes]:
		out.append(OrderOffer.make(RULE, {"side": who}, Msg.make("letter.order.debate_side", {"character": who})))
	if __withdrawable(state, debate):
		out.append(OrderOffer.make(RULE, {"side": debate.opposes, "withdraw": true},
			Msg.make("letter.order.debate_withdraw", {"character": debate.opposes})))
	out.append(OrderOffer.make(RULE, {"side": NEITHER}, Msg.make("letter.order.debate_neither")))
	return out


## The king's ruling for `side`, one of the two or NEITHER, with the decree taken back if
## `withdraw` (the caller has asked `refusal`): what it moved.
static func rule(data: DataRepository, state: GameState, side: String, withdraw := false) -> Array[Effect]:
	var debate := standing(state)
	state.debate = null
	if side == NEITHER:
		return __undecided(data, state, debate, "opinion.reason.debate_neither")
	var beaten := debate.other(side)
	var out: Array[Effect] = [
		__opinion(data, state, debate, side, "debate_side_opinion", "opinion.reason.debate_upheld"),
		__opinion(data, state, debate, beaten, "debate_against_opinion", "opinion.reason.debate_overruled"),
		__tie(data, state, debate, beaten, "debate_against_tie", "opinion.reason.debate_beaten_by"),
		__tie(data, state, debate, side, "debate_side_tie", "opinion.reason.debate_argued"),
	]
	if withdraw:
		out.append_array(__withdraw(data, state, debate))
	return out


## What stood before is decreed again, as an answer in council decrees (EventEffects, `decree:`):
## the order's price and couriers, and neither the law's cooldown nor a short treasury refuses it.
## It is what the one against asks for, so its price never lowers their regard.
static func __withdraw(data: DataRepository, state: GameState, debate: CouncilDebate) -> Array[Effect]:
	var out: Array[Effect] = []
	out.append_array(OrderCosts.charge(data, state, CourierOrder.Decree.ACTION, "", debate.opposes))
	var sent := EventEffects.send_decree(data, state, out, debate.law,
		LawSystem.canonical(data, debate.law, debate.was), debate.opposes)
	out.append(sent)
	out.append(Effect.Note.new("law", sent.reason))
	return out


## At a month's turn: a debate the king left alone for a month settles itself, as if he had
## taken neither side, and one whose minister has gone is forgotten. The ties it moved, for
## the month's report.
static func settle_month(data: DataRepository, state: GameState) -> Array[Change.OfRelationship]:
	var out: Array[Change.OfRelationship] = []
	if state.debate == null:
		return out
	var debate := standing(state)
	if debate != null and state.absolute_day() - debate.since_day < Calendar.DAYS_PER_TICK:
		return out
	state.debate = null
	if debate == null:
		return out
	state.cooldowns[RULE] = state.tick + data.actions[RULE].cooldown_ticks
	for effect in __undecided(data, state, debate, "opinion.reason.debate_unheard"):
		if effect is Change.OfRelationship:
			out.append(effect)
	return out


## Neither has his way: a little lost with both, and between them.
static func __undecided(data: DataRepository, state: GameState, debate: CouncilDebate, why: String) -> Array[Effect]:
	var out: Array[Effect] = []
	for who: String in [debate.favours, debate.opposes]:
		out.append(__opinion(data, state, debate, who, "debate_neither_opinion", why))
	for who: String in [debate.favours, debate.opposes]:
		out.append(__tie(data, state, debate, who, "debate_neither_tie", "opinion.reason.debate_argued"))
	return out


static func __opinion(data: DataRepository, state: GameState, debate: CouncilDebate, who: String,
		figure: String, why: String) -> Change.OfOpinion:
	var delta := int(data.bal(figure))
	var reason := Msg.make(why, {"character": debate.other(who), "label": debate.label})
	(state.characters[who] as Character).change_opinion(delta, reason, state.tick)
	var change := Change.OfOpinion.new(who, delta, reason)
	change.kind = "opinion"
	return change


## What `who` feels for the one he argued with.
static func __tie(data: DataRepository, state: GameState, debate: CouncilDebate, who: String,
		figure: String, why: String) -> Change.OfRelationship:
	var delta := data.bal(figure)
	var reason := Msg.make(why, {"label": debate.label})
	RelationshipGraph.adjust(state, who, debate.other(who), delta, reason, state.tick)
	return Change.OfRelationship.new(who, debate.other(who), delta, reason)


static func __sits(state: GameState, who: String) -> bool:
	return who in state.council.values() and FactionSystem.at_court(state, who)
