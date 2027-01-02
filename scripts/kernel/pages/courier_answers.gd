class_name CourierAnswers
extends KernelAnswers
## What the kernel answers about the couriers and the decrees they carry (docs/architecture/KERNEL_INTERFACE.md
## §6): `kernel.couriers`. A view asks by a unit's code, a place in pack px or a law's code. Each answer is
## worked out when asked: the views that draw a ride every frame ask once for its day.

## Days until a courier sent now reaches the unit, the day now running the first; 0 for no unit.
func days_to_unit(code: String) -> int:
	return CourierSystem.eta_days(_repo, _state(), CourierKind.ORDINARY, code)


## The same to a place.
func days_to(to_px: Vector2) -> int:
	return CourierSystem.eta_days_to(_repo, _state(), CourierKind.ORDINARY, to_px)


## The same for a spy.
func spy_days_to(to_px: Vector2) -> int:
	return CourierSystem.eta_days_to(_repo, _state(), CourierKind.SPY, to_px)


## The courier's gold for an order to the unit: 0 when it rides with one who has not set out yet.
func fee_of(code: String) -> int:
	return CourierSystem.fee_for(_repo, _state(), code)


## The march on its way to the unit, a copy; null when none rides or a halt overtakes it.
func riding_march(code: String) -> CourierOrder.March:
	var march := CourierSystem.riding_march(_state(), code)
	return march.clone() as CourierOrder.March if march != null else null


## The couriers on the road at the last step, the kernel's own: read them, never write them.
func riding() -> Array[Courier]:
	return _once(&"riding", func() -> Array[Courier]: return CourierSystem.riders(_state()) if _state() != null else ([] as Array[Courier]))


## How many couriers have set out in this reign.
func sent() -> int:
	return CourierSystem.last_number(_state())


## Where the next day on the road takes `courier`.
func ride_ahead(courier: Courier) -> CourierArrivals.Ahead:
	return CourierArrivals.ride_ahead(_repo, _state(), courier)


# --- Decrees ---------------------------------------------------------------------

## Moves with anything `decree_reach` and `decree_quote` read of the reign, for any law: the day and its weather, what
## was decreed and who holds it, the riders and where they are, whose the land is, where the units lie, which houses
## lay a decree aside, and the purses. A change key (KERNEL_INTERFACE.md §6.3).
func decree_key() -> int:
	return _once(&"decree_key", func() -> int:
		var state := _state()
		if state == null:
			return 0
		var riders := CourierSystem.riders(state).map(func(c: Courier) -> Array: return [c.id, c.at()])
		var asides: Array = []
		var held_back := FactionSystem.obstructing(_repo, state)
		for family in held_back:
			asides.append([family, held_back[family].lays_decrees_aside])
		return hash([state.get_instance_id(), state.absolute_day(), _table_key(state.country.law_decree),
			LawsHeld.key_of(state), state.country.law_cooldown.hash(), riders, state.land.tree_revision, state.land.houses_revision, Occupation.key_of(state), _table_key(state.force.army_roster),
			_table_key(state.force.regiments),
			asides, state.realm.figures().hash()]))


## How far the standing decree of `law` has got.
func decree_reach(law: String) -> LawDecrees.Reach:
	return LawDecrees.delivery(_repo, _state(), law)


## What decreeing `value` would cost and take, or why it is refused.
func decree_quote(law: String, value: String) -> LawDecrees.Quote:
	return LawDecrees.preview(_repo, _state(), law, value)


## The places the standing decree of `law` has not reached.
func decree_untold(law: String) -> Array[LawDecrees.Untold]:
	return LawDecrees.untold(_repo, _state(), law)
