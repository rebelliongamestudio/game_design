class_name LawAnswers
extends KernelAnswers
## What the kernel answers about the laws (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.laws`. A view
## asks by a law's code; the rules are LawSystem's. Worked out when asked.


## The value the crown has decreed, or the law's own where nobody has; "" for no such law.
func decreed(law: String) -> String:
	return LawSystem.decreed(_repo, _state(), law)


## The number of the decree that stands: it moves with each new one. 0 for none since the reign began.
func decree_id(law: String) -> int:
	return LawDecree.id_of(_state(), law)


## What the realm would be with `law` at `value` (LawAhead). It settles a copy: keep the answer until
## `ahead_key` moves. A figure that takes longer than a frame has is still to be told (LawAhead.step). `before`, an
## answer for the same law read while `ahead_key` stood as it does now, hands its look at the markets on.
func ahead(law: String, value: String, before: LawAhead = null) -> LawAhead:
	return LawAhead._of(_repo, _state(), law, value, before)


## Who at the table minds the decree that was given most; null where nobody does.
func objection(outcome: OrderOutcome) -> LawJudgement.Objection:
	return LawJudgement._objection(_state(), outcome)


## Moves with anything `ahead` reads of the reign for `law` but the decrees given since: a change key
## (KERNEL_INTERFACE.md §6.3). The realm's month; who sits at the table and what they think; how each house stands
## to the crown, and what its faction has it hold back; the men of each unit, where the law pays by them; the markets
## and the seats besieged, where the law reaches the markets.
func ahead_key(law: String) -> Array:
	var state := _state()
	var out: Array = [state.get_instance_id(), RealmEconomy.realm_signature(state), _table_key(state.country.development)]
	var seats: Array = state.people.council.keys()
	seats.sort()
	for seat: String in seats:
		out.append([seat, (state.people.characters[state.people.council[seat]] as Character).fingerprint()])
	out.append(HouseContract.regards(_repo, state, HouseContract.houses(_repo, state)))
	var held_back := FactionSystem.obstructing(_repo, state)
	for family in held_back:
		out.append([family, held_back[family].dues_withheld_permille, held_back[family].lays_decrees_aside])
	if _repo.law_effects.any(func(row: LawEffect) -> bool: return row.law_code == law and row.share == LawEffect.ARMY):
		for unit in Units.regiments_of(_repo, _repo.resolve_realm("player_realm"), state):
			out.append([unit.regiment_code, ArmySystem.headcount(_repo, unit)])
	if law in ProvinceMarkets.LAWS:   # the price of bread two months on (MarketAhead)
		out.append_array([ProvinceMarkets.key_of(state), TownPasses.besieged_seats(_repo, state)])
	return out
