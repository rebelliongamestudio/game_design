class_name EconomyScreen
extends MapPage
## The prices: ECONOMY in the bottom bar opens it over the map. On one sheet: what a cart of bread or of arms
## fetches, in the realm's column on the left; in the middle, for the realm or the province in hand, what makes
## the price what it is, what it would be two months on and what the king can do about it (EconomyLever); on the
## right, the provinces (EconomyProvince): a press takes one in hand, the realm's row the realm. A sale or a road is
## ordered from the page through the kernel's try_execute; a decree and a building are given on their own pages,
## which the page asks for by its signals. Esc closes it before the pause menu. The look is
## scenes/screens/economy_screen.tscn; the screen reads the kernel and computes nothing.
##
## What a lever would bring the price to takes longer than a frame has (MarketAhead): it is read a little at a
## time, a reading under way is finished before the next begins, and what stood stands till then.

## An order was given here: the result of the kernel's try_execute.
signal ordered(outcome: OrderOutcome)
## A law's lever was pressed: the laws are wanted with that law in hand.
signal laws_wanted(law: String)
## The mill's lever was pressed: that province's manors are wanted.
signal manors_wanted(province: String)

const REASON := preload("res://scenes/panels/economy_reason.tscn")
const LEVER := preload("res://scenes/panels/economy_lever.tscn")
const PROVINCE := preload("res://scenes/panels/economy_province.tscn")
## What the table of provinces is sorted by besides a pool.
const BY_NAME := "name"

## The province in hand, "" for the realm, and the goods the middle speaks of.
var __place := ""
var __pool := "civil"
var __sort := "civil"
var __falling := true   ## dearest first, or for names A to Z when false
## What the page was last drawn from: the place, the pool and the markets' change key.
var __drawn_for: Array = []
## The levers on the price in hand, as last read.
var __levers: Array[MarketLever] = []
## The reading under way or last finished, what it was asked of and the levers it was handed.
var __ahead: MarketAhead
var __ahead_for: Array = []
var __looked: Array[MarketLever] = []
## The figures that stand, and the place and pool they are of: as things stand, and with each lever.
var __told_for: Array = []
var __told_as_is := 0
var __told: Dictionary[String, int] = {}
var __lever_rows: Dictionary[String, EconomyLever] = {}
var __province_rows: Dictionary[String, EconomyProvince] = {}
## The ledger lines of the last order given here, or why it was refused.
var __said: Variant = ""
var __look_later := FrameWork.new(FrameWork.For.NOW, __look_step)
## The reign the page last read (its instance id): a new one goes back to the realm.
var __reign := 0


## Its nodes are the scene's: this wires them.
func _ready() -> void:
	super()
	%Close.pressed.connect(close)
	for pool: String in GoodWorth.POOLS:
		pool_button(pool).pressed.connect(show_pool.bind(pool))
	for column: String in [BY_NAME, "civil", "strategic"]:
		sort_button(column).pressed.connect(__sort_by.bind(column))
	%RealmRow.pressed.connect(show_place.bind(""))
	%Laws.pressed.connect(func() -> void: laws_wanted.emit("tariff_rate"))


## A language change words the page again, after the scene's own words are back (GameRoot).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__drawn_for = []
		if visible:
			_refresh()


## The province in hand, "" for the realm; a province the realm has no market in is the realm.
func show_place(code: String) -> void:
	var to := code if __provinces().has(code) else ""
	if to != __place:
		__place = to
		__leave_behind()
	if visible:
		__drawn_for = []
		_refresh()


func show_pool(pool: String) -> void:
	if pool != __pool:
		__pool = pool
		__leave_behind()
	if visible:
		__drawn_for = []
		_refresh()


func place() -> String:
	return __place


func pool() -> String:
	return __pool


func pool_button(of_pool: String) -> Button:
	return %Bread if of_pool == "civil" else %Arms


func sort_button(column: String) -> Button:
	if column == BY_NAME:
		return %NameHead
	return %BreadHead if column == "civil" else %ArmsHead


func price_text() -> String:
	return %Price.text


func why_heading() -> String:
	return %Why.text


func ahead_text() -> String:
	return %Ahead.text


## What the line of the look ahead says for `gold` a cart.
func ahead_line(gold: int) -> String:
	return Words.say(session.kernel.names, "economy.ahead", {"gold": Msg.grouped(gold)})


func ahead_pending() -> String:
	return Words.say(session.kernel.names, "law.pending")


func told_text() -> String:
	return %Told.text


func reason_rows() -> Array[EconomyReason]:
	var out: Array[EconomyReason] = []
	out.assign(%Reasons.get_children().filter(func(row: Node) -> bool: return not row.is_queued_for_deletion()))
	return out


## The levers that stand, from the top.
func lever_rows() -> Array[EconomyLever]:
	var out: Array[EconomyLever] = []
	out.assign(%Levers.get_children().filter(func(row: Control) -> bool: return row.visible))
	return out


## The provinces' rows as they stand in the table.
func province_rows() -> Array[EconomyProvince]:
	var out: Array[EconomyProvince] = []
	out.assign(%Provinces.get_children().filter(func(row: Node) -> bool: return not row.is_queued_for_deletion()))
	return out


func realm_row() -> EconomyProvince:
	return %RealmRow


## Closing goes back to the realm and its bread.
func _put_away() -> void:
	__place = ""
	__pool = "civil"
	__leave_behind()
	__drawn_for = []


## What belongs to the place and the goods left behind: the figures of the look ahead and what an order here did.
func __leave_behind() -> void:
	__ahead = null   # what was still being told is dropped with it
	__ahead_for = []
	__told_for = []
	__told.clear()
	__said = ""


func _refresh() -> void:
	if session.kernel.state == null:
		return
	if session.kernel.time.reign() != __reign:
		__reign = session.kernel.time.reign()
		__place = ""
		__leave_behind()
		__drawn_for = []
	__keep_place()
	var wanted := [__place, __pool, session.kernel.market.key()]
	if wanted == __drawn_for:
		return
	__drawn_for = wanted
	__levers = session.kernel.market.levers(__place, __pool)
	for of_pool: String in GoodWorth.POOLS:
		pool_button(of_pool).set_pressed_no_signal(of_pool == __pool)
	__draw_realm()
	__draw_price()
	__draw_table()
	__look()
	__show_levers()
	__show_ahead()
	%Told.text = Words.text(session.kernel.names, __said)
	%Told.visible = %Told.text != ""


## A province the realm no longer has a market in gives way to the realm.
func __keep_place() -> void:
	if __place != "" and not __provinces().has(__place):
		__place = ""
		__leave_behind()
		__drawn_for = []


## The realm's provinces that have a market.
func __provinces() -> Array[String]:
	var mine := session.kernel.land.provinces_of(session.kernel.data.resolve_realm("player_realm"))
	var out: Array[String] = []
	for code: String in session.kernel.market.provinces():
		if mine.has(code):
			out.append(code)
	return out


func __draw_realm() -> void:
	var names := session.kernel.names
	%RealmHead.text = Words.say(names, "economy.the_realm")
	for of_pool: String in GoodWorth.POOLS:
		var at := "Bread" if of_pool == "civil" else "Arms"
		var metric := GoodsTrade.crowns_metric(of_pool)
		var goods := Words.icon_label(names, metric)
		(get_node("%" + at + "Name") as Label).text = goods
		(get_node("%" + at + "Price") as Label).text = Words.say(names, "economy.cart_price",
			{"gold": Msg.grouped(session.kernel.market.gold_a_cart("", of_pool))})
		__show_trend(get_node("%" + at + "Trend") as Control, session.kernel.market.trend("", of_pool))
		(get_node("%" + at + "Stock") as Label).text = Words.say(names, "economy.stock",
			{"months": "%.1f" % (session.kernel.market.cover("", of_pool) / 1000.0)})
		(get_node("%" + at + "StoreName") as Label).text = goods
		(get_node("%" + at + "Store") as Label).text = Words.text(names,
			GoodsFigure.stored(metric, int(session.kernel.realm.figure(metric))))
	var rationed := session.kernel.laws.decreed("grain_ration") == "ration"
	%LawsLine.text = Words.say(names, "economy.laws", {"value": session.kernel.laws.decreed("tariff_rate"),
		"policy": Msg.make("economy.grain.ration" if rationed else "economy.grain.market")})


## The arrow of a price that is dearer or cheaper than it was a month ago; neither where it has not moved.
func __show_trend(cell: Control, trend: int) -> void:
	(cell.get_node("Up") as Label).visible = trend > 0
	(cell.get_node("Down") as Label).visible = trend < 0


## The middle's heading, the price and what makes it.
func __draw_price() -> void:
	var names := session.kernel.names
	var gold := session.kernel.market.gold_a_cart(__place, __pool)
	var base := GoodsFigure.units_a_cart(__pool, session.kernel.data)   # a unit of goods is worth a gold
	var stands := "base" if gold == base else ("dear" if gold > base else "cheap")
	%Why.text = Words.say(names, "economy.head.%s.%s" % [__pool, stands])
	%Place.text = Words.say(names, "economy.the_realm") if __place == "" \
		else session.kernel.data.province_label(__place)
	%Price.text = Words.say(names, "economy.price", {"gold": Msg.grouped(gold), "base": Msg.grouped(base)})
	for row: Node in %Reasons.get_children():
		%Reasons.remove_child(row)
		row.queue_free()
	for line in session.kernel.market.why(__place, __pool):
		var row: EconomyReason = REASON.instantiate()
		%Reasons.add_child(row)
		row.show_line(line.gold, Words.say(names, __why_key(line.cause, line.gold)))
	%Nothing.visible = %Reasons.get_child_count() == 0


## The words of one thing that pulls at a price. Over the whole realm the merchants, the land and the king's and
## the army's buying are told otherwise than in a province.
func __why_key(cause: String, gold: int) -> String:
	var table := "economy.why"
	if __place == "" and cause in ["trade", "land", "king", "army"]:
		table = "economy.why_realm"
	return "%s.%s.%s.%s" % [table, cause, __pool, "dearer" if gold > 0 else "cheaper"]


## The table: the realm's row, then the provinces sorted by the head chosen.
func __draw_table() -> void:
	var names := session.kernel.names
	var codes := __provinces()
	for code: String in __province_rows.keys():
		if not codes.has(code):
			var gone := __province_rows[code]
			__province_rows.erase(code)
			%Provinces.remove_child(gone)
			gone.queue_free()
	for code: String in codes:
		if not __province_rows.has(code):
			var made: EconomyProvince = PROVINCE.instantiate()
			made.name = "Province_" + code
			%Provinces.add_child(made)
			made.pressed.connect(show_place.bind(code))
			__province_rows[code] = made
		__fill_row(__province_rows[code], code, session.kernel.data.province_label(code))
	__fill_row(%RealmRow, "", Words.say(names, "economy.whole_realm"))
	codes.sort_custom(__stands_before)
	for at in codes.size():
		%Provinces.move_child(__province_rows[codes[at]], at)
	for column: String in [BY_NAME, "civil", "strategic"]:
		sort_button(column).set_pressed_no_signal(column == __sort)


func __fill_row(row: EconomyProvince, code: String, named: String) -> void:
	var market := session.kernel.market
	row.show_row(code, named, Msg.grouped(market.gold_a_cart(code, "civil")),
		Msg.grouped(market.gold_a_cart(code, "strategic")))
	__show_trend(row.bread_trend(), market.trend(code, "civil"))
	__show_trend(row.arms_trend(), market.trend(code, "strategic"))
	row.set_pressed_no_signal(code == __place)


func __stands_before(a: String, b: String) -> bool:
	var names := [session.kernel.data.province_label(a), session.kernel.data.province_label(b)]
	var by_name := String(names[0]).naturalnocasecmp_to(String(names[1]))
	if __sort == BY_NAME:
		return by_name > 0 if __falling else by_name < 0
	var first := session.kernel.market.gold_a_cart(a, __sort)
	var second := session.kernel.market.gold_a_cart(b, __sort)
	if first == second:
		return by_name < 0
	return first > second if __falling else first < second


## A head pressed: its column sorts, dearest or A first; pressed again, the other way.
func __sort_by(column: String) -> void:
	if column == __sort:
		__falling = not __falling
	else:
		__sort = column
		__falling = column != BY_NAME
	__draw_table()


## Begins a look ahead at what the page shows, if none stands for it and none is under way.
func __look() -> void:
	if __ahead != null and (not __ahead.is_done() or __ahead_for == __drawn_for):
		return
	__begin_look()
	FrameShare.soon(session.frame_share, __look_later)


func __begin_look() -> void:
	__ahead_for = [__place, __pool, session.kernel.market.key()]
	__looked = session.kernel.market.levers(__place, __pool)
	__ahead = session.kernel.market.ahead(__place, __pool, __looked)


## A little more of the look ahead; when it is told and the reign has moved since it was asked, the next begins.
func __look_step() -> bool:
	if __ahead == null:
		return true
	if not __ahead.step():
		return false
	__take_told()
	__show_levers()
	__show_ahead()
	if not visible or __ahead_for == [__place, __pool, session.kernel.market.key()]:
		return true
	__begin_look()
	return false


func __take_told() -> void:
	__told_for = [__ahead_for[0], __ahead_for[1]]
	__told_as_is = __ahead.gold()
	__told.clear()
	for at in __looked.size():
		if __ahead.is_told(at):
			__told[__id(__looked[at])] = __ahead.gold(at)


func __show_ahead() -> void:
	%Ahead.text = ahead_line(__told_as_is) if __told_for == [__place, __pool] else ahead_pending()


static func __id(lever: MarketLever) -> String:
	return lever.kind if lever.law == "" else "%s=%s" % [lever.law, lever.value]


## The levers that stand, each in its place: the sale and the mill, which are known at once, then the road and the
## laws once the look ahead has told that they would bring the price down; of the two tariffs the one that brings
## it lower, and neither where they bring it alike.
func __show_levers() -> void:
	var stand: Array[MarketLever] = []
	for kind: String in [MarketLever.GOODS, MarketLever.HANDS]:
		for lever in __levers:
			if lever.kind == kind:
				stand.append(lever)
	var tariff: MarketLever = null
	var alike := false
	for lever in __levers:
		if not __brings_down(lever):
			continue
		if lever.law != "tariff_rate":
			stand.append(lever)
		elif tariff == null or __told[__id(lever)] < __told[__id(tariff)]:
			tariff = lever
			alike = false
		elif __told[__id(lever)] == __told[__id(tariff)]:
			alike = true
	if tariff != null and not alike:
		stand.append(tariff)
	var shown: Dictionary[String, bool] = {}
	for at in stand.size():
		var lever := stand[at]
		var id := __id(lever)
		if not __lever_rows.has(id):
			var made: EconomyLever = LEVER.instantiate()
			made.name = "Lever_" + id.replace("=", "_")
			%Levers.add_child(made)
			made.pressed.connect(__pull.bind(made))
			__lever_rows[id] = made
		var row := __lever_rows[id]
		row.show_lever(lever, __does(lever), __brought(lever),
			lever.kind == MarketLever.GOODS and not Msg.is_ok(lever.refused))
		%Levers.move_child(row, at)
		row.visible = true
		shown[id] = true
	for id: String in __lever_rows:
		if not shown.has(id):
			__lever_rows[id].visible = false


## Whether a road or a law is shown: it can be had, and the look ahead has told a lower price with it.
func __brings_down(lever: MarketLever) -> bool:
	if lever.kind == MarketLever.GOODS or lever.kind == MarketLever.HANDS:
		return false
	var id := __id(lever)
	return __told_for == [__place, __pool] and Msg.is_ok(lever.refused) and __told.has(id) \
		and __told[id] < __told_as_is


## What the lever's button says it does.
func __does(lever: MarketLever) -> String:
	var names := session.kernel.names
	if lever.kind == MarketLever.GOODS:
		return Words.say(names, "economy.lever.sale", {"goods": GoodsFigure.stored(__pool, int(lever.request.params["gold"]))})
	if lever.kind == MarketLever.ROAD:
		return Words.say(names, "economy.lever.road")
	if lever.kind == MarketLever.HANDS:
		return Words.say(names, "economy.lever.mill")
	if lever.law == "grain_ration":
		return Words.say(names, "economy.lever.ration")
	return Words.say(names, "economy.lever.tariff", {"value": lever.value})


## What stands beside a lever's button: the price it would bring, what it pays or costs, or why it is refused.
func __brought(lever: MarketLever) -> String:
	var names := session.kernel.names
	var parts: PackedStringArray = []
	var id := __id(lever)
	if lever.kind == MarketLever.HANDS:
		parts.append(Words.say(names, "economy.mill_slow"))
	if not Msg.is_ok(lever.refused):
		parts.append(Words.text(names, lever.refused))
		return " · ".join(parts)
	if __told_for == [__place, __pool] and __told.has(id):
		parts.append(Words.say(names, "economy.about", {"gold": Msg.grouped(__told[id])}))
	if lever.kind == MarketLever.GOODS:
		parts.append(Words.say(names, "economy.brings", {"gold": Msg.grouped(lever.brings)}))
	if lever.kind == MarketLever.ROAD:
		parts.append(Words.say(names, "economy.costs", {"gold": Msg.grouped(lever.costs)}))
	return " · ".join(parts)


## A lever pressed: the sale and the road are ordered here, a decree and a building on their own pages.
func __pull(row: EconomyLever) -> void:
	var lever := row.lever()
	var was := __place
	__keep_place()
	if was != __place:
		_refresh()   # the province was lost since the page was drawn: nothing is ordered of it
		return
	if lever.opens == MarketLever.LAWS:
		laws_wanted.emit(lever.law)
	elif lever.opens == MarketLever.MANORS:
		manors_wanted.emit(__place)
	else:
		__order(lever.request)


func __order(request: ActionRequest) -> void:
	var at := [__place, __pool]
	var outcome: OrderOutcome = await session.ask(&"try_execute", [request])
	if at == [__place, __pool]:
		__said = OrderPipeline.describe_effects(outcome.effects, session.kernel.data) if outcome.ok else outcome.error
	__drawn_for = []
	ordered.emit(outcome)
	if visible:
		_refresh()
