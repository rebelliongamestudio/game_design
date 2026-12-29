class_name CampCards
extends RefCounted
## The card of an enemy host's camp with the order it offers: what the crown knows of it (EnemyFood.camp_card), and
## to burn it (CampBurning), whose sheet says who could go and what it costs.


## The card of the camp of `host`; null for one the crown does not know of.
static func card(repo: DataRepository, state: GameState, host: String) -> FactCard:
	var out := EnemyFood.camp_card(repo, state, host)
	if out == null:
		return null
	var burn := OrderOffer.make("ARMY_MARCH", {"burn": host}, Msg.make("card.camp.burn"))
	burn.sheet = CampBurning.SHEET
	burn.hint = Msg.make("card.camp.burn_hint")
	burn.error = CampBurning.unfit(repo, state, host)
	out.actions.append(burn)
	return out
