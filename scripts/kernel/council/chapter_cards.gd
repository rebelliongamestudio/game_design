class_name ChapterCards
extends RefCounted
## The chapter's full-screen cards: its title, the close of an act
## (docs/design/PROLOGUE_ACTS.md §7.2). Every card is one or more rows of
## data/story/chapter_cards.csv: when it is due (TriggerDsl), the last month it may still
## come, its words and its picture. A card with several rows says a different line for each
## `variant`. A card without a picture stands on the screen's dark ground.
##
## A card is due until the player has gone on from it, which leaves a flag, so a save made
## under a card brings it back and one made after it does not. From one that ends the reign
## nobody goes on.


## The flag of a card the player has gone on from: this and the card's id.
const __SEEN := "card_"


## The first card that is due, null when none is.
static func due(repo: DataRepository, state: GameState) -> TitleCard:
	for card in repo.chapter_cards:
		if __seen(state, card.card_id):
			continue
		if card.to_tick > 0 and state.tick > card.to_tick:
			continue
		if TriggerDsl.evaluate(card.requires, state, repo):
			return card
	return null


## Whether the player has gone on from the card.
static func __seen(state: GameState, card: String) -> bool:
	return __SEEN + card in state.court.event_state.flags


## The player went on from the card. False for a card the table lacks, for one seen before, and for the end.
static func mark_seen(repo: DataRepository, state: GameState, card: String) -> bool:
	if __seen(state, card) or not repo.chapter_cards.any(func(known: TitleCard) -> bool: return known.card_id == card and not known.ends):
		return false
	state.court.event_state_to_write()._raise_flag(__SEEN + card)
	return true
