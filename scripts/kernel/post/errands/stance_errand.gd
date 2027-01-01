class_name StanceErrand
extends Errand
## ARMY_STANCE: a standing battle order, which has its own newest-wins count (`stance_order_id`), apart from the march's:
## it waits in `stance_next` and BattleSystem._settle_stances makes it the stance at the end of the day's battles, so it
## fights from the next day. A front's `on_arrival` stance is parked as `hold_after` {stance, facing, id} while its march
## (the same courier's, delivered just before) runs, and ArmyMarch._march_day gives it on the day the column arrives; a
## stale march (a newer order_id) makes it stale too, and a column not marching takes it at once.


func carried() -> Dictionary:
	return Msg.make("courier.order.stance", {"stance_label": __label()})


func said() -> Dictionary:
	var stance := order as CourierOrder.Stance
	if stance.facing < 0:
		return Msg.make("letter.order.stance", {"stance_label": __label()})
	return Msg.make("letter.order.stance_facing_arrival" if stance.on_arrival else "letter.order.stance_facing",
		{"stance_label": __label(), "compass": MapCoords.compass_words(stance.facing)})


func _give_here() -> void:
	var stance := order as CourierOrder.Stance
	if stance.on_arrival:
		var entry: Regiment = state.force.regiments.get(courier.target)
		stance.march_order_id = entry.order_given() if entry != null else 0


func _arrive(local: bool) -> Delivery:
	var entry: Regiment = state.force.regiments.get(courier.target)
	if entry == null or entry.stance_order_id > courier.id:
		return _stale()
	var given := order as CourierOrder.Stance
	var stance := given.stance if given.stance != "" else ArmySystem.STANCE_DEFAULT
	if given.on_arrival:
		if entry.order_given() != (given.march_order_id if given.march_order_id >= 0 else courier.id):
			return _stale()
		if entry.order == ArmySystem.ORDER_MARCH:
			ArmyRoute.park_hold(Regiment.edit_of(state, courier.target), Regiment.HoldAfter.new(stance, maxi(given.facing, 0), courier.id))
			return super(local)
	ArmyRoute.apply_hold(Regiment.edit_of(state, courier.target), stance, given.facing, courier.id)
	return super(local)


func __label() -> Variant:
	return BattleSystem.stance_label(data, (order as CourierOrder.Stance).stance)
