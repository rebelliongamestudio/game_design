class_name CourierArrivals
extends RefCounted
## The couriers' day and what they bring: each rides (CourierSystem), and one who arrives hands over what
## he carries. What comes of each kind of it is its own class's (Errand). A courier of a prisoner's letter rides by
## PrisonerCommunications.


## An order on its way to a unit, or obeyed at once because the king gave it himself.
class Sent:
	extends RefCounted
	var order_id := 0  ## his courier's id, or the number the king's own order took
	var rider: Courier  ## null for an order the king gave himself
	var obeyed: Delivery  ## null while it rides


## Where a courier's next day on the road takes him.
class Ahead:
	extends RefCounted
	var points: Array = []  ## the points he passes, whole metres, the last where the day leaves him; empty when he will not ride
	var share := 1.0  ## of the day that his ride takes
	var ends := false  ## it delivers, as the day ends


## One DAY on the road for every courier, in id order (TickEngine, after
## the day's marches are set up: an order delivered today is marched
## on from tomorrow). Returns what the day brought, and tells it (CourierTold); his setting
## out is said when the day he rides begins (setting_out), not here. `paid` gets what the realm paid for it, for the
## caller to file.
static func ride_day(repo: DataRepository, state: GameState, paid: Array[Change.OfMetric] = []) -> Array[CourierRide]:
	var events: Array[CourierRide] = []
	var today := state.absolute_day()
	state.post.take_couriers_to_write()
	var keep: Array[Courier] = []
	for c in CourierSystem.riders(state):
		if _ride_one(repo, state, c, today, events, paid):
			keep.append(c)
	state.post.keep_couriers(keep)
	# a decree whose last courier is home files its reach letter
	LawDecrees.close_rides(repo, state, events)
	for ride in events:
		NewsBus.post(repo, state, CourierTold._of(ride))
	return events


## One day of courier `c`, who is the caller's to write; false when he is done (delivered, lost, or
## out of time).
static func _ride_one(repo: DataRepository, state: GameState, c: Courier, today: int, events: Array[CourierRide],
		paid: Array[Change.OfMetric]) -> bool:
	if c.is_letter():
		return PrisonerCommunications.ride(repo, state, c, today, events)
	if not state.force.regiments.has(c.target) and c.orders.any(func(o: CourierOrder) -> bool: return o is CourierOrder.Warrant):
		__lapse(repo, state, c, Msg.make("army.warrant.target_not_ours"))
		events.append(CourierSystem.event_of(CourierRide.LOST, c))
		return false
	if CourierSystem._lost_his_unit(repo, state, c):
		__lapse(repo, state, c, Msg.make("army.warrant.target_lost"))
		OrderLetters.undelivered(state, c.target, c.issued, OrderLetters.asked_of(repo, state, c), Msg.make("letter.receipt.gone"))
		events.append(CourierSystem.event_of(CourierRide.LOST, c))
		return false
	c.days += 1
	if c.days > int(repo.bal("courier_max_days")):
		__lapse(repo, state, c, Msg.make("army.warrant.deadline_passed"))
		OrderLetters.undelivered(state, c.target, c.issued, OrderLetters.asked_of(repo, state, c), Msg.make("letter.receipt.never_found"))
		events.append(CourierSystem._spy_placed(repo, state, c, CourierSystem.event_of(CourierRide.FUSE, c)))
		return false
	CourierSystem._aim_anew(repo, state, c)
	@warning_ignore("return_value_discarded")  # the budget left matters only to the preview
	CourierSystem.advance(repo, state, c, today, events)
	if not c.path.is_empty():
		return true
	events.append(_deliver(repo, state, c, paid))
	return false


## Where a courier's NEXT day on the road takes him: the kernel's own ride run
## on a copy, so the map draws him riding it as the day passes instead of a
## day behind. He rides evenly to the day's end, so his ride takes the whole of it, and when it
## ends his errand the map fades him out then. Nothing of `state` or `c` is written.
static func ride_ahead(repo: DataRepository, state: GameState, c: Courier) -> Ahead:
	var ahead := Ahead.new()
	if CourierSystem._lost_his_unit(repo, state, c):
		return ahead
	var copy := c.clone()
	if not c.is_letter():
		CourierSystem._aim_anew(repo, state, copy)
	elif not Msg.is_blank(PrisonerCommunications.prepare(repo, state, copy)):
		return ahead
	var before := copy.path.duplicate()
	var day := state.absolute_day()
	var pace := CourierSystem._day_pace(repo, state, copy, day)
	var left := CourierSystem.advance(repo, state, copy, day, [])
	ahead.points = CourierSystem._passed_points(before, copy.path.size(), copy.at())
	ahead.share = 1.0 - float(left) / float(pace) if pace > 0 else 1.0
	ahead.ends = copy.path.is_empty()
	return ahead


## His orders take effect in the sequence they were given — each unless the
## column already obeys a NEWER one of its sort (a higher courier id), in
## which case that one is set aside. What the column answers is one receipt with
## all of them, and one with what the others answer who had the same order that
## day (OrderLetters.file); a supply order riding to its town files none
## (the supply dispatch tells of it). His event is "delivered" when any order
## was; what came of a supply point goes to the Marshal's letter by the bus (SupplyLines.take_set,
## MarshalNews). When none could be obeyed any more it adds `why`, the
## last one's reason ("" where nothing says it).
static func _deliver(repo: DataRepository, state: GameState, c: Courier, paid: Array[Change.OfMetric] = []) -> CourierRide:
	if c.first() != null:
		var errand := Errands.of(repo, state, c, c.first())
		var closed := errand._close()
		paid.append_array(errand.paid)
		if closed != null:
			return closed
	var said: Array = []
	var asked := OrderLetters.asked_of(repo, state, c)
	var type := Delivery.STALE
	var delivered := false
	for order in c.orders:
		var done := _deliver_one(repo, state, c, order)
		type = done.type
		delivered = delivered or type == Delivery.DELIVERED
		said.append(done.said)
		if done.supply != null:
			MarshalNews.tell(repo, state, [done.supply])
	var ride: CourierRide.Orders = CourierSystem.event_of(Delivery.DELIVERED if delivered else type, c)
	if ride.what == CourierRide.LAPSED:
		ride.why = said.back()
	if c.to_town() == "":
		OrderLetters.file(repo, state, c.target, c.issued, asked, said, delivered)
	return ride


## An order the king gives himself, obeyed at once.
static func deliver_local(repo: DataRepository, state: GameState, code: String, order: CourierOrder) -> Sent:
	var by_hand := Courier.new(state.post.number_an_order(), "", code)
	Errands.of(repo, state, by_hand, order)._give_here()
	var sent := Sent.new()
	sent.order_id = by_hand.id
	by_hand.orders = [order]
	var asked := OrderLetters.asked_of(repo, state, by_hand)
	sent.obeyed = _deliver_one(repo, state, by_hand, order, true)
	OrderLetters.file(repo, state, code, state.absolute_day(), asked, [sent.obeyed.said], sent.obeyed.type == Delivery.DELIVERED)
	return sent


## Delivers one of a courier's orders to the unit he rides to; `local`: no courier brings it
## (CourierSystem.needs_none). An order it carries out breaks the rest that would bring it into camp
## (CampSystem.stir).
static func _deliver_one(repo: DataRepository, state: GameState, c: Courier, order: CourierOrder, local := false) -> Delivery:
	var done := Errands.of(repo, state, c, order)._arrive(local)
	if done.type == Delivery.DELIVERED and c.to_town() == "":
		CampSystem.stir(state, c.target, not local)
	return done


## What courier `c` carries never arrives, for `reason`.
static func __lapse(repo: DataRepository, state: GameState, c: Courier, reason: Dictionary) -> void:
	for errand in Errands.all_of(repo, state, c):
		errand._lapse(reason)
