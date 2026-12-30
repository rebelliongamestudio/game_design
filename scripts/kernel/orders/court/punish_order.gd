class_name PunishOrder
extends CrownOrder
## CHARACTER_PUNISH (docs/design/COUNCIL_SYSTEM.md, "Arrest and exile"): a reprimand, a cell, or exile for good,
## and what that costs. The person's kin at court never forgive a cell or exile: their tie to the king becomes a
## feud, which no month heals (Tie.FEUD). The crown's legitimacy pays, less where the king can prove what he
## punishes. No random number. Its target is the person; params: mode, one of Punishments.MODES, a reprimand
## when none is named. Figures: the `imprison_*`, `exile_*` and `feud_*` rows of data/council/balance.csv.

const __KING := "you"


## A refusal says nothing of what the king does not know.
func refusal(_fee: float) -> Dictionary:
	if not __mode() in Punishments.MODES:
		return Msg.make("order.refused.punish_bad_mode")
	return Msg.ok() if __mode() == Punishments.REPRIMAND else __removal_refusal(request.target)


func carry_out() -> void:
	if __mode() != Punishments.REPRIMAND:
		__take_away(request.target, __mode())
		return
	Character.edit_of(state, request.target).change_opinion(int(data.bal("punish_opinion")),
		Msg.make("opinion.reason.reprimanded"), state.tick)


func __mode() -> String:
	return str(params.get("mode", Punishments.REPRIMAND))


func __removal_refusal(who: String) -> Dictionary:
	if who == __KING:
		return Msg.make("order.refused.punish_king")
	if FactionSystem.in_a_cell(state, who):
		return Msg.make("order.refused.punish_in_a_cell", {"character": who})
	if not FactionSystem.at_kings_court(data, state, who):
		return Msg.make("order.refused.punish_out_of_reach", {"character": who})
	if MilitaryIndex.is_captive(state, who):
		return Msg.make("order.refused.punish_captive", {"character": who})
	var seat := (state.people.characters[who] as Character).seat
	if seat != "" and not data.candidates.any(func(row: SeatCandidate) -> bool: return row.seat == seat):
		return Msg.make("order.refused.punish_no_successor", {"character": who, "seat": seat})
	if StoryPeople.needed(state, who):
		if not StoryPeople.may_be_taken(state, who):
			return Msg.make("order.refused.punish_unsettled", {"character": who})
		if FactionSystem.known_of(data, state, who).is_empty():
			return Msg.make("order.refused.punish_no_faction", {"character": who})
	for id: String in MilitaryIndex.cohorts_of(state, who):
		var place := state.military_cohorts[id]
		if place.fit + place.wounded > 0 and HouseLevies.engaged(data, state, place.unit_code):
			return Msg.make("order.refused.punish_engaged", {"character": who, "regiment": place.unit_code})
	return Msg.ok()


func __take_away(who: String, mode: String) -> void:
	var legitimacy := Punishments.legitimacy_of(data, state, who, mode)   # before he is out of his faction
	var why := Msg.make("outcome.council.shown_why" if Punishments.is_proven(data, state, who) else "outcome.council.gave_no_reason", {"character": who})
	var jailed := mode == Punishments.IMPRISON
	Deeds.note(state, Deeds.IMPRISONED if jailed else Deeds.EXILED, who, (state.people.characters[who] as Character).seat)
	__remove(who, Msg.make("army.personnel.imprisoned" if jailed else "army.personnel.exiled"))
	var person := Character.edit_of(state, who)
	person.hold(jailed)
	person.change_opinion(int(data.bal(mode + "_opinion")), Msg.make("opinion.reason.imprisoned" if jailed else "opinion.reason.exiled"), state.tick)
	if jailed:
		effects.append(Effect.Deed.new("imprisoned", "", who, Msg.make("outcome.council.imprisoned", {"character": who})))
		__leave_feud(who, Msg.make("opinion.reason.kin_imprisoned", {"character": who}))
	else:
		effects.append(Effect.Deed.new("exiled", "", who, Msg.make("outcome.council.exiled", {"character": who})))
		__leave_feud(who, Msg.make("opinion.reason.kin_exiled", {"character": who}))
	pay("legitimacy", legitimacy, why)


## `who` is out of the court, the council, their regiment and every faction.
func __remove(who: String, why: Dictionary) -> void:
	MilitaryCommanders.relieve(state, who, why)
	var home := MilitaryRoster.person_goes_home(data, state, "punished:%d" % state.absolute_day(), who, why)
	if not home.is_ok():
		push_error("PunishOrder: %s" % [home.error])
	for faction in FactionSystem.all_of(state, who):
		if FactionSystem.leader_of(data, state, faction) == who:
			FactionSystem.end(data, state, faction, Msg.make("faction.reason.leaderless"))
		else:
			FactionSystem.leave(data, state, faction, who, Msg.make("faction.reason.gone"))
	@warning_ignore("return_value_discarded")  # the empty seat is a concern of the council's
	CouncilSeats.vacate(state, who)


## The kin of `who` at court hold it against the king for good; one line for them all and one for each who sits
## at the council.
func __leave_feud(who: String, reason: Dictionary) -> void:
	var kin := Punishments.kin_of(data, state, who)
	if kin.is_empty():
		return
	note("council", Msg.make("outcome.council.feud", {"character": who}))
	for id in kin:
		var tie := state.people.tie_or_new(id, __KING)
		tie.move(minf(0.0, data.bal("feud_tie") - tie.sentiment), reason, state.tick)
		tie.become(Tie.FEUD, tie.sentiment)
		var line := OpinionDrift.move(state, id, int(data.bal("feud_opinion")), reason)
		if id in state.people.council.values():
			effects.append(line)
