class_name CourtAnswers
extends KernelAnswers
## What the kernel answers about the council and the story before the crown
## (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.court`. Each answer is worked out when asked: what is
## wanted every frame, whether the crown is lost, is one field.

## What a month's report still gives the council to say.
class Matters:
	var concerns: Array = []                              ## as they stand today, in the council's order
	var proposals: Dictionary[String, Dictionary] = {}    ## the orders that can still be given, by SuggestionGenerator.order_key

## The first card of the chapter that is due, null when none is.
func title_card_due() -> TitleCard:
	return ChapterCards.due(_repo, _state())


## Whether a faction has taken the crown: the reign is over.
func is_crown_lost() -> bool:
	return FactionCourse.crown_is_lost(_state())


## Whether the king has answered the scene of `event_id`, one that comes once.
func has_heard(event_id: String) -> bool:
	return EventSystem.has_heard(_state(), event_id)


# --- What the council says -------------------------------------------------------

## Whether the council proposes orders; in its later phase it only reminds.
func proposes_orders() -> bool:
	return CouncilPhase.of(_repo, _state()).proposes


## Whether it stopped proposing them with this month.
func begins_to_remind() -> bool:
	return CouncilPhase.begins_to_remind(_repo, _state())


func matters(report: TickReport) -> Matters:
	var out := Matters.new()
	out.concerns = ConcernScanner.today(_state(), _repo, report)
	out.proposals = SuggestionGenerator.today(_repo, _state(), report, out.concerns)
	return out


## Whether a proposal that was made can still be given.
func still_holds(proposal: Dictionary) -> bool:
	return SuggestionGenerator.holds(_repo, _state(), proposal)


## What the minister `who` adds to their matter in the month `tick`, a message; "" for nothing.
func remark_of(tick: int, who: String) -> Variant:
	return Remarks.of(_repo, _state(), tick, who)


## Whether the realm's figure `metric` would worry a minister today.
func worries(metric: String) -> bool:
	return ConcernScanner.worries(_state(), _repo, metric, RealmFigures.now(_repo, _state(), metric))


## Who speaks for `seat` at the council: its holder, else the first minister there is; "" for nobody.
func spokesman_for(seat: String) -> String:
	return String(_state().council.get(ConcernScanner.speaker(_state(), _repo, seat), ""))


## What the king prepared that told against the invasion, null for nothing.
func war_preparation() -> WarPreparation.Named:
	return WarPreparation.of(_repo, _state())


## What a scene's own placeholders stand for ({the_steward}, {works_manor}), as the params of its message.
func scene_words() -> Dictionary:
	return CouncilSeats.spoken_of(_state()).merged(StoryWorks.words(_repo, _state()))


# --- Two who have fallen out -----------------------------------------------------

## The debate that waits for the king, a copy; null for none.
func debate() -> CouncilDebate:
	var standing := CouncilDebates.standing(_state())
	return standing.clone() as CouncilDebate if standing != null else null


## The king's answers to the debate that broke out on `day`, none once it is over. Whether the decree can still
## be taken back is among them (CouncilDebates.can_withdraw).
func debate_answers(day: int) -> Array[OrderOffer]:
	return CouncilDebates.offers(_state(), day)


# --- Empty chairs ----------------------------------------------------------------

## The empty seats that the king sees, whether or not anybody can be asked to them today.
func empty_chairs() -> Array[String]:
	return CouncilSeats.on_view(_repo, _state())


## The ids of those who can be asked to `seat` now; none for one that is held.
func candidates_for(seat: String) -> Array[String]:
	var out: Array[String] = []
	for row in CouncilSeats.open_rows(_repo, _state(), seat):
		out.append(row.candidate)
	return out


## The orders that would fill `seat`, one for each candidate, with what refuses it now.
func seat_offers(seat: String) -> Array[OrderOffer]:
	var out := CouncilSeats.offers(_repo, _state(), seat)
	ActionSystem.check_offers(out, _repo, _state())
	return out


# --- The CHRONICLE ----------------------------------------------------------------

## The stories that have opened, in the table's order.
func stories() -> Array[Chronicle.Story]:
	return Chronicle.stories(_repo, _state())
