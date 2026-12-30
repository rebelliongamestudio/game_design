class_name BattleCaptives
extends RefCounted
## Men taken in a battle: the prisoners' own rules (PrisonerSystem.capture), and what the loss of the named men leaves
## in the battle's book.


## The capture of `taking`, out of the battle it names.
static func _take(repo: DataRepository, state: GameState, taking: PrisonerSystem.Capture) -> PrisonerSystem.Captured:
	var taken := PrisonerSystem.capture(repo, state, taking, Battle.by_id(state, taking.battle_id))
	if taken.mourned == "":
		return taken
	var battle := Battle.edit_of(state, taking.battle_id)
	if battle != null and not battle.book.family_loss_ids.has(taken.mourned):
		battle.book.family_loss_ids.append(taken.mourned)
		battle.book.family_changes.append_array(taken.grief)
	return taken
