class_name OrderLetters
extends RefCounted
## What a regiment writes back when an order has reached it, and when its march after a foe has ended.
##
## What the king ordered once he is told once: the regiments that an order of one day went to answer in one
## receipt, which grows as his couriers reach them. It is found again by the day it answers (its line
## `given`) and by an order they have in common. While it is one regiment's alone it tells how that
## regiment does; then it names those that have the order, and has a line for each that has not: for one
## that it can no longer reach, kept in the letter, and for one that a courier still rides to, worked out
## when it is read (`riding`).

## The lines of a receipt that tell of the regiment, and go when it is no longer one regiment's alone.
const OF_ONE: Array[String] = ["morale", "supplies", "wounded", "ground", "weather"]


## Files the answer of regiment `code` to a courier who was sent on the day `given` with `asked` (`asked_of`):
## `said`, a line an order, or, when he could give none of them (not `obeyed`), why.
static func file(repo: DataRepository, state: GameState, code: String, given: int, asked: Array, said: Array, obeyed: bool) -> void:
	var lines := said.filter(func(line: Variant) -> bool: return not Msg.is_ok(line))
	if lines.is_empty():
		return
	if obeyed or asked.is_empty():
		var open := __receipt_of(state, given, asked)
		if open != null:
			__grow(state, open, code, lines)
			return
		var letter := __receipt(repo, state, code, lines)
		letter.facts.insert(lines.size(), __given(given))
		MissiveLog.add(repo, state, letter)
		return
	if not undelivered(state, code, given, asked, lines.back()):
		var letter := __receipt(repo, state, code, asked)
		letter.facts.resize(asked.size())
		letter.facts.append(__given(given))
		letter.facts.append(__without(code, lines.back()))
		MissiveLog.add(repo, state, letter)


## Tells in the receipt of an order that regiment `code` has not had it, and `why`; false when there is no
## such receipt. The king has not read that yet.
static func undelivered(state: GameState, code: String, given: int, asked: Array, why: Variant) -> bool:
	var open := __receipt_of(state, given, asked)
	if open == null:
		return false
	var had := __had(open)
	var letter := MissiveLog.to_write(state, open.id)
	__share(letter, had)
	letter.facts.append(__without(code, why))
	letter.opened = false
	return true


## What courier `c` asks of the regiment he rides to, a line an order, as its receipt says it. A battle's
## warrants are nobody else's: none for them.
static func asked_of(repo: DataRepository, state: GameState, c: Courier) -> Array:
	return c.orders.filter(func(order: CourierOrder) -> bool:
			return not (order is CourierOrder.UnitWarrant or order is CourierOrder.BattleWarrant)) \
		.map(func(order: CourierOrder) -> Dictionary: return order_said(repo, state, order))


## The lines of receipt `m` for the regiments that its order still rides to.
static func riding(repo: DataRepository, state: GameState, m: Missive) -> Array[Missive.Fact]:
	var out: Array[Missive.Fact] = []
	for c in CourierSystem.in_order(state):
		if c.chases() and c.to_town() == "" and __answers(m, c.issued, asked_of(repo, state, c)):
			out.append(Missive.Said.new("riding_" + c.target, Msg.make("words.regiment", {"regiment": c.target}),
				Msg.make("letter.receipt.riding", {"n": CourierSystem.days_left(repo, state, c)})))
	return out


static func __receipt_of(state: GameState, given: int, asked: Array) -> Missive:
	for m in MissiveLog.letters(state):
		if __answers(m, given, asked):
			return m
	return null


## Whether receipt `m` answers an order of the day `given` that is among `asked`.
static func __answers(m: Missive, given: int, asked: Array) -> bool:
	var day := m.fact("given") as Missive.Said
	return day != null and day.text == Calendar.date_of_day(given) and m.facts.any(func(line: Missive.Fact) -> bool:
		return line.key.begins_with("orders") and line.told() in asked)


static func __given(day: int) -> Missive.Fact:
	return Missive.Said.new("given", Msg.make("letter.label.given"), Calendar.date_of_day(day))


static func __without(code: String, why: Variant) -> Missive.Fact:
	return Missive.Said.new("without_" + code, Msg.make("words.regiment", {"regiment": code}), why)


## The regiments that have the order of receipt `m`: those it names, or the one that it is of.
static func __had(m: Missive) -> Array[String]:
	var out: Array[String] = []
	var named := m.fact("had") as Missive.Said
	if named != null:
		var names: Dictionary = named.text
		for name: Dictionary in names["params"].get("items", []) + [names["params"].get("last", names)]:
			out.append(name["params"]["regiment"])
	elif m.fact("without_" + m.subject.code) == null:
		out.append(m.subject.code)
	return out


static func __grow(state: GameState, open: Missive, code: String, lines: Array) -> void:
	var had := __had(open)
	if not code in had:
		had.append(code)
	var letter := MissiveLog.to_write(state, open.id)
	for line: Variant in lines:
		if not line in letter.facts.map(func(fact: Missive.Fact) -> Variant: return fact.told()):
			var orders := letter.facts.filter(func(fact: Missive.Fact) -> bool: return fact.key.begins_with("orders")).size()
			letter.facts.insert(orders, Missive.Said.new("orders_%d" % (orders + 1), Msg.make("letter.label.orders"), line))
	if had != [letter.subject.code]:
		__share(letter, had)


## Makes `letter` the receipt of several regiments, of which `had` have the order.
static func __share(letter: Missive, had: Array[String]) -> void:
	letter.facts.assign(letter.facts.filter(func(fact: Missive.Fact) -> bool: return not fact.key in OF_ONE and fact.key != "had"))
	if had.is_empty():
		return
	var names := had.map(func(code: String) -> Dictionary: return Msg.make("words.regiment", {"regiment": code}))
	var at := letter.facts.find_custom(func(fact: Missive.Fact) -> bool: return fact.key == "given") + 1
	letter.facts.insert(at, Missive.Said.new("had", Msg.make("letter.label.delivered_to"), Msg.list(names)))
	letter.title = Msg.make("letter.title.receipt_of", {"who": Msg.short_list(names)})


static func __receipt(repo: DataRepository, state: GameState, code: String, said: Array) -> Missive:
	var reg := Units.row(repo, code, state)
	var label := reg.label if reg != null else code
	var at := Units.position_of(repo, state, reg) if reg != null else Vector2.ZERO
	var st := Units.record_or_start(repo, state, code)
	# a line an order: the first keyed `orders`, the next `orders_2`, …
	var facts: Array[Missive.Fact] = []
	for t: Variant in said:   # a sentence, or a message the letter's screen words
		if not Msg.is_ok(t):
			facts.append(Missive.Said.new("orders" if facts.is_empty() else "orders_%d" % (facts.size() + 1),
				Msg.make("letter.label.orders"), t))
	if st != null:
		facts.append(Missive.Exact.new("morale", Msg.make("letter.label.morale"), st.morale))
		facts.append(Missive.Exact.new("supplies", Msg.make("letter.label.supplies"), st.supplies))
		facts.append(Missive.Exact.new("wounded", Msg.make("letter.label.wounded"), ArmySystem.wounded_count(repo, state, code)))
		facts.append(Missive.Said.new("ground", Msg.make("letter.label.ground"), ArmyTerrain.word(ArmyTerrain.terrain_of(repo, reg, state))))
		facts.append(Missive.Said.new("weather", Msg.make("letter.label.weather"),
			WeatherKind.label_of(repo, Weather.at(repo, state, at, state.absolute_day()))))
	# the crown's own orders received: ground truth
	return Missive.new("receipt", "truth", state.absolute_day(),
		MapTarget.regiment(code).placed(at), Msg.make("letter.title.receipt", {"regiment": code}), facts)


## A regiment's letter that its march after a foe has ended, and why (`said`, ArmyAttack.follow_day).
static func attack_ended(repo: DataRepository, state: GameState, said: Dictionary) -> Missive:
	var code := String(said["params"]["regiment"])
	var letter := __receipt(repo, state, code, [said])
	letter.title = Msg.make("letter.title.attack_ended", {"regiment": code})
	letter.facts[0].label = Msg.make("letter.label.report")
	return letter


## A regiment's letter from the enemy's camp it was sent to burn, or of why it never came to it (`said`, CampBurning.day_step).
static func camp_burning(repo: DataRepository, state: GameState, said: Dictionary) -> Missive:
	var code := String(said["params"]["regiment"])
	var letter := __receipt(repo, state, code, [said])
	letter.title = Msg.make("letter.title.camp_burnt" if said["key"] == CampBurning.BURNT else "letter.title.camp_not_burnt", {"regiment": code})
	letter.facts[0].label = Msg.make("letter.label.report")
	return letter


## A regiment's letter that it could make no camp where it came to stand, and why.
static func no_camp(repo: DataRepository, state: GameState, unpitched: CampSystem.Unpitched) -> Missive:
	var letter := __receipt(repo, state, unpitched.regiment, [unpitched.why])
	letter.title = Msg.make("letter.title.no_camp", {"regiment": unpitched.regiment})
	letter.facts[0].label = Msg.make("letter.label.report")
	return letter


## A receipt's line for one order carried out: what the column now does.
static func order_said(repo: DataRepository, state: GameState, order: CourierOrder) -> Dictionary:
	match order.action_code:
		"ARMY_MARCH":
			var march := order as CourierOrder.March
			if march.foe != "":
				return Msg.make("letter.order.attack", {"foe": ArmyAttack.name_of(repo, state, march.foe)})
			if march.burn != "":
				return Msg.make("letter.order.burn")
			return Msg.make("letter.order.march")
		"ARMY_SEAT":
			return Msg.make("letter.order.seat")
		CampOrders.PITCH:
			return Msg.make("letter.order.camp")
		CampOrders.STRIKE:
			return Msg.make("letter.order.camp_strike")
		"ARMY_STANCE":
			var stance := order as CourierOrder.Stance
			var label: Variant = BattleSystem.stance_label(repo, stance.stance)
			if stance.facing >= 0:
				return Msg.make("letter.order.stance_facing_arrival" if stance.on_arrival else "letter.order.stance_facing",
					{"stance_label": label, "compass": MapCoords.compass_words(stance.facing)})
			return Msg.make("letter.order.stance", {"stance_label": label})
		"SUPPLY_POINT_SET":
			var supply := order as CourierOrder.Supply
			return Msg.make("letter.order.supply_from", {"town": supply.town, "times": "%.1f" % (float(supply.rate) / 1000.0)})
		"SUPPLY_POINT_CLEAR":
			return Msg.make("letter.order.supply_withdrawn")
		"SUPPLY_CARRY_SET":
			return Msg.make("letter.order.carry", {"days": (order as CourierOrder.Carry).days})
		"SIEGE_PLAN":
			return Msg.make("letter.order.siege_plan", {"town": (order as CourierOrder.SiegePlan).town})
		"ARMY_TASK":
			var warrant := order as CourierOrder.AreaWarrant
			var task := ArmyTask.find(state, warrant.army_task_id)
			var given := task.numbered(warrant.task_revision) if task != null else null
			if given != null:
				return ArmyTasks._reached_words(repo, given, warrant.task_revision)
		"SIEGE_ASSAULT":
			return Msg.make("letter.order.siege_assault", {"town": (order as CourierOrder.Assault).town})
		"SIEGE_TERMS":
			return Msg.make("letter.order.siege_terms", {"town": (order as CourierOrder.Terms).town})
	return Msg.make("letter.order.stand")
