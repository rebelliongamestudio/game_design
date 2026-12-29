class_name CardAnswers
extends KernelAnswers
## The cards the kernel makes for the LEFT column (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.cards`.
## One question for everything that has a card: what it is, by its MapTarget. What a card of foreign land, a
## foreign unit or a house gives and what it keeps back is each card's own rule (MapCards, MapRegiments,
## RealmCards, FactionCards, CampCards, CourierCard). Made anew when asked.


## The card of `target`: a FactCard, for a landmark a LineCard; null for nothing, for what is there no more and
## for what the king does not know of.
func card_of(target: MapTarget) -> Variant:
	if target == null:
		return null
	var state := _state()
	match target.kind:
		MapTarget.Kind.BURG: return MapCards.burg_card(_repo, state, target.code)
		MapTarget.Kind.MANOR: return MapCards.manor_card(_repo, state, target.cell)
		MapTarget.Kind.PROVINCE: return MapCards.province_card(_repo, state, target.code)
		MapTarget.Kind.HOUSE: return MapCards.house_card(_repo, state, target.code)
		MapTarget.Kind.REALM: return RealmCards.card(_repo, state, target.code)
		MapTarget.Kind.FACTION: return FactionCards.card(_repo, state, target.code)
		MapTarget.Kind.REGIMENT: return MapRegiments.army_card(_repo, target.code, state)
		MapTarget.Kind.CAMP: return CampCards.card(_repo, state, target.code)
		MapTarget.Kind.COURIER: return CourierCard.card(_repo, state, target.id)
		MapTarget.Kind.LANDMARK: return LineCard.new(MapTargets.label(_repo, target, state), MapObjects.landmark_lines(_repo, state, target.cell))
	return null


## The few lines on the country under the pointer; null for a code the pack lacks.
func country(realm: String) -> LineCard:
	return MapObjects.kingdom_card(_repo, realm, _state())
