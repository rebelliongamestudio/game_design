class_name CourtAnswers
extends KernelAnswers
## What the kernel answers about the council and the story before the crown
## (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.court`. Each answer is worked out when asked: what is
## wanted every frame, whether the crown is lost, is one field.

## What a month's report still gives the council to say.
class Matters:
	var concerns: Array[Concern] = []                              ## as they stand today, in the council's order
	var proposals: Dictionary[String, Suggestion] = {}    ## the orders that can still be given, by SuggestionGenerator.order_key

## The first card of the chapter that is due, null when none is.
func title_card_due() -> TitleCard:
	return ChapterCards.due(_repo, _state())


## Whether a faction has taken the crown: the reign is over.
func is_crown_lost() -> bool:
	return FactionCourse.crown_is_lost(_state())


# --- The event before the crown ----------------------------------------------------

## The id of the event that waits before the crown, "" when none does.
func event_waiting() -> String:
	return PendingEvent.id_of(PendingEvent.waiting(_state())) if _state() != null else ""


## That event with its answers, a copy; null for none.
func event() -> PendingEvent:
	var waits := PendingEvent.waiting(_state()) if _state() != null else null
	return waits.clone() as PendingEvent if waits != null else null


## Whether the king has answered the scene of `event_id`, one that comes once.
func has_heard(event_id: String) -> bool:
	return EventState.has_heard(_state(), event_id)


# --- Who sits at the council --------------------------------------------------------

## Who holds each seat, "" for an empty one: seat -> a person's id, in the council's order. A copy.
func seats() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if _state() != null:
		out.assign(_state().people.council)
	return out


## Who holds `seat`, "" for nobody.
func holder_of(seat: String) -> String:
	return String(_state().people.council.get(seat, ""))


# --- What the council says -------------------------------------------------------

## Whether the council proposes orders; in its later phase it only reminds.
func proposes_orders() -> bool:
	return CouncilPhase.of(_repo, _state()).proposes


## Whether the king has settled which phase the council keeps to; else its first year proposes, and no later one.
func keeps_to_a_phase() -> bool:
	return CouncilPhase.kept(_state()) != ""


## Whether it stopped proposing them with this month.
func begins_to_remind() -> bool:
	return CouncilPhase.begins_to_remind(_repo, _state())


func matters(report: TickReport) -> Matters:
	var out := Matters.new()
	out.concerns = ConcernScanner.today(_state(), _repo, report)
	out.proposals = SuggestionGenerator.today(_repo, _state(), report, out.concerns)
	return out


## Whether the king has heard what the month's report gave the council to say: all of it, or what `who` had.
func is_heard_out() -> bool:
	return MattersHeard.all_heard(_state())


func was_heard(who: String) -> bool:
	return MattersHeard.was_heard(_state(), who)


## Whether a proposal that was made can still be given.
func still_holds(proposal: Suggestion) -> bool:
	return SuggestionGenerator.holds(_repo, _state(), proposal)


## What the minister `who` adds to their matter in the month `tick`, a message; "" for nothing.
func remark_of(tick: int, who: String) -> Variant:
	return Remarks.of(_repo, _state(), tick, who)


## Whether the realm's figure `metric` would worry a minister today.
func worries(metric: String) -> bool:
	return ConcernScanner.worries(_state(), _repo, metric, RealmFigures.now(_repo, _state(), metric))


## Who speaks for `seat` at the council: its holder, else the first minister there is; "" for nobody.
func spokesman_for(seat: String) -> String:
	return String(_state().people.council.get(EmptySeats.speaker(_repo, _state(), seat), ""))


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
	return Chronicle._stories(_repo, _state())
