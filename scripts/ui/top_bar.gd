class_name TopBar
extends Control
## The top resource strip: the date and the clock left, the purses in the middle, MENU
## right. Self-wiring: handles the session's &"revision", so screens just instance it.
##
## TWO PURSES, told apart at a glance: the crown's —
## the realm's treasury, strategic and civil goods — marked with a crown, and
## the LORD's own purse, marked with the house's arms. Beside the crown's civil
## goods stands what a cart of bread fetches over the realm (BreadPrice), which
## leads to the prices. No other figure sits in the bar: the realm's temper is on
## the realm's card.
##
## The two
## purses are ONE grid — a mark and three pools a row — so gold stands over
## gold; the type is small; each pool shows its stock and ONE change (the
## month just closed, or before any has, what this month should bring, in
## grey), the other figure in the tooltip; the clock and MENU are compact
## buttons centred in the strip.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

## The crown's pools, in order.
const ORDER := ["treasury", "strategic", "grain"]
## The lord's own purse, in the same order, so each column is one good.
const LORD := ["lord_gold", "lord_strategic", "lord_civil"]

var _value_labels: Dictionary = {}
var _delta_labels: Dictionary = {}
var _icons: Dictionary = {}
var _cells: Dictionary = {}
## What the month under way will do to each purse (MonthAhead), as last told; null until the first. The figure
## beside a purse is this and not the last month's before any month has been lived, and beside a treasury that
## cannot pay, since the last one had gold to spend.
var __ahead: MonthAhead = null
## The next such reading: still to begin, or under way.
var __ahead_due := false
var __reading: MonthAhead = null
## speed -> its clock button (0 pause, 1 play, 2x, 4x).
var _clock_buttons: Dictionary = {}

func _enter_tree() -> void:
	session = Session.of(self)


## The bar is laid out in scenes/hud/top_bar.tscn (the look is
## edited in the editor) — the brass dial, the four studs, the tally board
## with its two named rows of pools, Menu — dressed for THE WAR TABLE. This
## only finds its nodes, wires them and fills them.
func _ready() -> void:
	for m: String in ORDER + LORD:
		var cell := %Purses.get_node("Cell_" + m) as HBoxContainer
		_cells[m] = cell
		_icons[m] = cell.get_node("Icon_" + m)
		_value_labels[m] = cell.get_node("Value")
		_delta_labels[m] = cell.get_node("Change")
	for b: Button in %Clock.get_children():
		var speed := int(String(b.name).trim_prefix("Clock_"))
		_clock_buttons[speed] = b
		b.pressed.connect(func() -> void: session.clock.set_speed(speed))
	%MenuButton.pressed.connect(func() -> void: session.menu_requested.emit())
	%Purses.get_node("CrownNameBox").gui_input.connect(_on_crown_input)
	(_clock_buttons[1] as Button).tooltip_text = Words.say(session.kernel.names, "ui.top.play", {"seconds": "%.1f" % LookTables.number("time_day_seconds")})
	session.clock.speed_changed.connect(func(_s: int) -> void: _refresh_clock())
	session.clock.held_changed.connect(func(_h: bool) -> void: _refresh_clock())
	_refresh_clock()
	session.on(&"revision", refresh)   # a month's close moves it too
	refresh()

## A click on the Crown's name opens or closes the realm's card.
func _on_crown_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		session.realm_card_requested.emit()
		accept_event()

## The strip's real height: its panel's minimum, never less than the scene's.
func bar_height() -> float:
	return maxf(offset_bottom, %Bar.get_combined_minimum_size().y)

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The bar's own lines in the current language: the play button's tooltip and
## every figure's (again on a language change).
func reword() -> void:
	(_clock_buttons[1] as Button).tooltip_text = Words.say(session.kernel.names, "ui.top.play", {"seconds": "%.1f" % LookTables.number("time_day_seconds")})
	refresh()

func refresh() -> void:
	if not session.kernel.has_reign():
		return
	# the day of the season on the brass, the season and year on the wood: the date as every letter writes it;
	# the hint has it whole, and the day the month closes
	var time := session.kernel.time
	%DateDial.set_day(time.day_of_season(),
		Words.say(session.kernel.names, "ui.top.date_tip",
			{"date": time.date(), "closes": time.month_ends()}))
	%DateLabel.text = Words.say(session.kernel.names, "calendar.season_year",
		{"season": time.season(), "year": time.year()})
	# The crown's arms mark the lord's purse; without art the purse keeps the realm's colour and the
	# house's initial.
	var family := session.kernel.land.crown()
	var arms := HouseArms.texture_of_house(session.kernel.data, session.kernel.land, family)
	%LordCrest.set_arms(MapPalette.color_of(session.kernel.data, session.kernel.data.resolve_realm("player_realm")),
		family.substr(0, 1).to_upper())
	%LordCrest.set_texture(arms)
	# "House Valorin", not a bare surname that could be anyone's.
	%HouseName.text = Words.say(session.kernel.names, "card.house", {"house": family})
	var deltas := __deltas()
	__ahead_due = true
	# The change is a month's ("+1597" alone says nothing of when).
	for m: String in _value_labels:
		_value_labels[m].text = __stored(m, int(session.kernel.realm.figure(m)))
		var delta := int(deltas.get(m, 0.0))
		var dl: Label = _delta_labels[m]
		# ONE change a pool: the month just closed when
		# there is one; before that, what this month should bring, in grey.
		if not __shows_ahead(m):
			dl.text = __a_month(m, delta) if delta != 0 else ""
			dl.add_theme_color_override("font_color",
				UiPalette.good_color() if delta > 0 else UiPalette.bad_color())
	if __ahead == null:   # until the first is told, nothing: the scene's stand-ins are no figures of this reign
		for m: String in _value_labels:
			_value_labels[m].tooltip_text = ""
			_delta_labels[m].tooltip_text = ""
			if __shows_ahead(m):
				_delta_labels[m].text = ""
	# What this month brings (MonthAhead) takes tens of milliseconds, and so may the realm it is reckoned from:
	# they wait for what is left of the next frames, with the figures shown standing meanwhile.
	FrameShare.soon(session.frame_share, __monthly_later)
	%Bread.refresh()   # behind the month's figures: they are handed over first


## Whether the figure beside `purse` is this month's to come, and not what the last one did.
func __shows_ahead(purse: String) -> bool:
	return not __has_last_month() or (purse == "treasury" and session.kernel.month.is_short())


## Whether there is a month lived and closed to speak of.
func __has_last_month() -> bool:
	return session.kernel.current_report != null and session.kernel.month.has_lived_one()


var __monthly_later := FrameWork.new(FrameWork.For.DAY, __monthly_step)


## A province a step, then the realm from all of them, then the month ahead, then the figures.
func __monthly_step() -> bool:
	if not is_inside_tree() or not session.kernel.has_reign():
		return true
	if not session.kernel.realm.reckon_a_part():
		return false
	# a reading under way is told before the next begins: days faster than a reading would leave none told
	if __reading == null and __ahead_due:
		__ahead_due = false
		__reading = session.kernel.month.ahead()
		return false
	if __reading != null:
		if not __reading.step():
			return false
		__ahead = __reading
		__reading = null
		if __ahead_due:
			_fill_monthly()
			return false
	_fill_monthly()
	return true


## What the last month settled brought each pool, by metric; empty before any has settled.
func __deltas() -> Dictionary:
	var deltas := {}
	if session.kernel.current_report != null:
		for purse: String in session.kernel.current_report.purses:
			deltas[purse] = session.kernel.current_report.purses[purse].gained()
	return deltas


## A purse's stock as the bar writes it: gold as it is, goods in carts.
func __stored(purse: String, amount: int) -> String:
	var pool := GoodsFigure.pool_of(purse)
	return UiPalette.format_int(amount) if pool == "" else Carts.stored(amount, pool, session.kernel.data)


## A change of a purse with its sign, goods in carts.
func __change(purse: String, amount: int) -> String:
	var pool := GoodsFigure.pool_of(purse)
	return UiPalette.format_delta(amount) if pool == "" else Carts.signed(amount, pool, session.kernel.data)


## A month's change in words: "+1,597/mo".
func __a_month(purse: String, amount: int) -> String:
	return Words.say(session.kernel.names, "card.per_month", {"count": __change(purse, amount)})


## The month's figures beside each pool, and the tooltips naming both months (before a month has been
## lived, this one alone).
func _fill_monthly() -> void:
	var deltas := __deltas()
	var lived := __has_last_month()
	for m: String in _value_labels:
		var brings: int = __ahead.brings[m]
		var short := m == "treasury" and session.kernel.month.is_short()
		var dl: Label = _delta_labels[m]
		if __shows_ahead(m):
			dl.text = __a_month(m, brings)
			var color := UiPalette.TEXT_MUTED
			if short:
				color = UiPalette.good_color() if brings > 0 and __ahead.unpaid == 0 else UiPalette.bad_color()
			dl.add_theme_color_override("font_color", color)
		var key := "ui.top.first_tip"
		if lived:
			key = "ui.top.short_tip" if short else "ui.top.metric_tip"
		var tip := Words.say(session.kernel.names, key, {"name": Words.icon_label(session.kernel.names, m, m),
			"last": __told(m, int(deltas.get(m, 0.0)), "%+d" % int(deltas.get(m, 0.0))), "brings_signed": __told(m, brings, brings)})
		if short and __ahead.unpaid > 0:
			tip += "\n" + Words.say(session.kernel.names, "ui.top.short_unpaid", {"gold": Msg.grouped(__ahead.unpaid)})
		elif lived and not short and session.kernel.current_report.purses.has(m):
			tip += __lines_of(session.kernel.current_report.purses[m])
		_value_labels[m].tooltip_text = tip
		dl.tooltip_text = tip


## A change of a purse as a line's param takes it: goods as carts, with the word; `plain` for gold.
func __told(purse: String, amount: int, plain: Variant) -> Variant:
	var goods: Variant = GoodsFigure.change(purse, amount)
	return plain if goods == null else goods


## What moved a purse last month, a line each, the largest first; what the king's own orders and
## answers moved stands apart, for no month brings it again.
func __lines_of(month: PurseMonth) -> String:
	var out := __listed(month.lines)
	if not month.ordered.is_empty():
		out += "\n" + Words.say(session.kernel.names, "ui.top.purse_ordered") + __listed(month.ordered)
	return out


func __listed(of: Array[Change.OfMetric]) -> String:
	var lines := of.duplicate()
	lines.sort_custom(func(a: Change.OfMetric, b: Change.OfMetric) -> bool: return absf(a.delta) > absf(b.delta))
	var shown := int(LookTables.number("top_purse_lines"))
	var out := ""
	for line: Change.OfMetric in lines.slice(0, shown):
		out += "\n" + Words.say(session.kernel.names, "ui.top.purse_line",
			{"amount_signed": __told(line.metric, roundi(line.delta), roundi(line.delta)), "reason": line.reason})
	var rest := 0.0
	for line: Change.OfMetric in lines.slice(shown):
		rest += line.delta
	if lines.size() > shown:
		out += "\n" + Words.say(session.kernel.names, "ui.top.purse_rest",
			{"amount_signed": __told(lines[shown].metric, roundi(rest), roundi(rest)), "count": lines.size() - shown})
	return out


## The lit clock button is the speed the game runs at.
func _refresh_clock() -> void:
	for speed: int in _clock_buttons:
		var b := _clock_buttons[speed] as Button
		b.set_pressed_no_signal(speed == session.clock.speed)
		# held still (the LEDGER is open): no play button starts it
		b.disabled = speed > 0 and session.clock.held

## Test seam: the clock button for a speed (0 is pause).
func clock_button(speed: int) -> Button:
	return _clock_buttons.get(speed)

## Test seam: the current text of a pool's value label (crown or lord).
func metric_text(metric: String) -> String:
	return String(_value_labels[metric].text) if _value_labels.has(metric) else ""

## Test seam: the pool's one change as shown.
func delta_text(metric: String) -> String:
	return String(_delta_labels[metric].text) if _delta_labels.has(metric) else ""

## Test seam: what this month brings a pool, as last told (in the tooltip, and shown in
## grey before the first month is lived).
func monthly_text(metric: String) -> String:
	if __ahead == null:
		return ""
	return "%+d" % __ahead.brings[metric] if GoodsFigure.pool_of(metric) == "" else __change(metric, __ahead.brings[metric])

## Test seam: the icon standing in for a pool's name.
func icon_for(metric: String) -> ResourceIcon:
	return _icons.get(metric)

## Test seam: the price of bread beside the crown's civil goods.
func bread_price() -> BreadPrice:
	return %Bread

## Test seams: the marks that tell the two purses apart.
func crown_mark() -> Control:
	return %CrownMark

func lord_crest() -> HeraldicShield:
	return %LordCrest

## Test seams: a pool's value label, its whole cell, and the purse grid.
func value_label(metric: String) -> Label:
	return _value_labels.get(metric)

func cell_of(metric: String) -> HBoxContainer:
	return _cells.get(metric)

func purse_grid() -> GridContainer:
	return %Purses
