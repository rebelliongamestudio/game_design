class_name FreeOrder
extends CrownOrder
## CHARACTER_FREE: the king lets go one he holds (docs/design/COUNCIL_SYSTEM.md, "Arrest and exile"). They are at
## court again, with nothing of what they had, and their kin's feud stands. Its target is the person; no params.
## Figures: the `free_*` rows of data/council/balance.csv.


## Whom a scene of the chapter still counts on finding in a cell stays there until it has played.
func refusal(_fee: float) -> Dictionary:
	var who := request.target
	if not (state.people.characters[who] as Character).is_held():
		return Msg.make("order.refused.free_not_held", {"character": who})
	if FactionSystem.in_a_cell(state, who) and StoryPeople.needed(state, who) and not StoryPeople.may_be_taken(state, who):
		return Msg.make("order.refused.punish_unsettled", {"character": who})
	return Msg.ok()


func carry_out() -> void:
	var who := request.target
	var person := Character.edit_of(state, who)
	person.hold(false)
	CouncilSeats.come_back(state, who)
	person.change_opinion(int(data.bal("free_opinion")), Msg.make("opinion.reason.freed"), state.tick)
	effects.append(Effect.Deed.new("freed", "", who, Msg.make("outcome.council.freed", {"character": who})))
	pay("legitimacy", int(data.bal("free_legitimacy")), Msg.make("outcome.council.let_go", {"character": who}))
