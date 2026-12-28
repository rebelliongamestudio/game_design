class_name TopBar
extends Control
## The top resource strip: the date and the clock left, the purses in the middle, MENU
## right. Self-wiring: handles the session's &"revision", so screens just instance it.
##
## TWO PURSES, told apart at a glance: the crown's —
## the realm's treasury, strategic and civil goods — marked with a crown, and
## the LORD's own purse, marked with the house's arms. No other figure sits in
## the bar: the realm's temper is on the realm's card.
##
## The two
## purses are ONE grid — a mark and three pools a row — so gold stands over
## gold; the type is small; each pool shows its stock and ONE change (the
## month just settled, or before any has, what this month should bring, in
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
## metric -> what this month brings, for the tooltip and monthly_text.
var _monthly: Dictionary = {}
## What the month will do to a treasury that cannot pay (MonthAhead); null while it can. The figure beside it
## is then this month's, and not the last one's, which had gold to spend.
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
	(_clock_buttons[1] as Button).tooltip_text = Words.say(session.kernel.data, session.kernel.state, "ui.top.play", {"seconds": "%.1f" % session.kernel.data.bal("time_day_seconds")})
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
	(_clock_buttons[1] as Button).tooltip_text = Words.say(session.kernel.data, session.kernel.state, "ui.top.play", {"seconds": "%.1f" % session.kernel.data.bal("time_day_seconds")})
	refresh()

func refresh() -> void:
	if session.kernel.state == null:
		return
	# the day of the season on the brass, the season and year on the wood: the date as every letter writes it;
	# the hint has it whole, and the day the month closes
	var tick := session.kernel.state.tick
	%DateDial.set_day(Calendar.day_of_season(tick, session.kernel.state.day),
		Words.say(session.kernel.data, session.kernel.state, "ui.top.date_tip",
			{"date": Calendar.date(tick, session.kernel.state.day), "closes": Calendar.date(tick)}))
	%DateLabel.text = Words.say(session.kernel.data, session.kernel.state, "calendar.season_year",
		{"season": Calendar.season_name(session.kernel.state.tick), "year": Calendar.year_of(session.kernel.state.tick)})
	# The crown's arms mark the lord's purse; without art the purse keeps the realm's colour and the
	# house's initial.
	var family := MapManors.crown(session.kernel.state)
	var arms := HouseArms.texture_of_house(session.kernel.data, session.kernel.state, family)
	%LordCrest.set_arms(MapPalette.color_of(session.kernel.data, session.kernel.data.resolve_realm("player_realm")),
		family.substr(0, 1).to_upper())
	%LordCrest.set_texture(arms)
	# "House Valorin", not a bare surname that could be anyone's.
	%HouseName.text = Words.say(session.kernel.data, session.kernel.state, "card.house", {"house": family})
	var deltas := __deltas()
	var settled := session.kernel.current_report != null
	__ahead_due = MonthAhead.is_short(session.kernel.state)
	if not __ahead_due:
		__ahead = null
		__reading = null
	# The change is a month's ("+1597" alone says nothing of when).
	for m: String in _value_labels:
		_value_labels[m].text = UiPalette.format_int(int(session.kernel.state.metrics.get(m, 0.0)))
		var delta := int(deltas.get(m, 0.0))
		var dl: Label = _delta_labels[m]
		# ONE change a pool: the month just settled when
		# there is one; before that, what this month should bring, in grey.
		if settled and not (m == "treasury" and __ahead != null):
			dl.text = __a_month(delta) if delta != 0 else ""
			dl.add_theme_color_override("font_color",
				UiPalette.good_color() if delta > 0 else UiPalette.bad_color())
	# What the month brings (RealmEconomy.purses) takes milliseconds whether or not the day moved the
	# realm: it waits for what is left of the next frames, with the figures shown standing
	# meanwhile. The first ones are filled at once.
	if _monthly.is_empty():
		_fill_monthly()
		if __ahead_due:
			FrameShare.soon(session.frame_share, __monthly_later)
	else:
		__provinces_owed.clear()
		if not RealmEconomy.is_warm(session.kernel.data, session.kernel.state):
			__provinces_owed = MapOwnership.provinces_of(session.kernel.data, session.kernel.state,
				session.kernel.data.resolve_realm("player_realm"))
		FrameShare.soon(session.frame_share, __monthly_later)


## The provinces whose month is still to be worked out before the figures can be filled in.
var __provinces_owed: Array[String] = []
var __monthly_later := FrameWork.new(FrameWork.For.DAY, __monthly_step)


## A province a step, then the realm from all of them, then the month of a treasury that cannot pay, then the
## figures.
func __monthly_step() -> bool:
	if not is_inside_tree() or session.kernel.state == null:
		return true
	if not __provinces_owed.is_empty():
		RealmEconomy.province(session.kernel.data, session.kernel.state, __provinces_owed.pop_back())
		return false
	if not RealmEconomy.is_warm(session.kernel.data, session.kernel.state):
		RealmEconomy.realm(session.kernel.data, session.kernel.state)
		return false
	# a reading under way is told before the next begins: days faster than a reading would leave none told
	if __reading == null and __ahead_due:
		__ahead_due = false
		__reading = MonthAhead.new(session.kernel.data, session.kernel.state)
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


## A month's change in words: "+1,597/mo".
func __a_month(amount: int) -> String:
	return Words.say(session.kernel.data, session.kernel.state, "card.per_month", {"count": UiPalette.format_delta(amount)})


## The month's figures beside each pool, and the tooltips naming both months.
func _fill_monthly() -> void:
	var deltas := __deltas()
	var settled := session.kernel.current_report != null
	var split := RealmEconomy.purses(session.kernel.data, session.kernel.state)
	_monthly = {"treasury": split.crown.tax, "strategic": split.crown.strategic, "grain": split.crown.civil,
		"lord_gold": split.lord.tax, "lord_strategic": split.lord.strategic, "lord_civil": split.lord.civil}
	for m: String in _value_labels:
		var monthly := int(_monthly[m])
		var delta := int(deltas.get(m, 0.0))
		var dl: Label = _delta_labels[m]
		if not settled:
			dl.text = __a_month(monthly)
			dl.add_theme_color_override("font_color", UiPalette.TEXT_MUTED)
		var last := ("%+d" % delta) if settled else Words.say(session.kernel.data, session.kernel.state, "ui.top.not_settled")
		var tip := Words.say(session.kernel.data, session.kernel.state, "ui.top.metric_tip",
			{"name": Words.icon_label(session.kernel.data, m, m), "last": last, "monthly": monthly})
		if settled and session.kernel.current_report.purses.has(m):
			tip += __lines_of(session.kernel.current_report.purses[m])
		if m == "treasury" and __ahead != null:
			dl.text = __a_month(__ahead.brings)
			dl.add_theme_color_override("font_color",
				UiPalette.good_color() if __ahead.brings > 0 and __ahead.unpaid == 0 else UiPalette.bad_color())
			tip = __short_tip(last)
		_value_labels[m].tooltip_text = tip
		dl.tooltip_text = tip

## Of a treasury that cannot pay: what this month brings it, and the pay it will still owe.
func __short_tip(last: String) -> String:
	var out := Words.say(session.kernel.data, session.kernel.state, "ui.top.short_tip",
		{"name": Words.icon_label(session.kernel.data, "treasury", "treasury"), "brings_signed": __ahead.brings, "last": last})
	if __ahead.unpaid > 0:
		out += "\n" + Words.say(session.kernel.data, session.kernel.state, "ui.top.short_unpaid", {"gold": Msg.grouped(__ahead.unpaid)})
	return out


## What moved a purse last month, a line each, the largest first; what the king's own orders and
## answers moved stands apart, for no month brings it again.
func __lines_of(month: PurseMonth) -> String:
	var out := __listed(month.lines)
	if not month.ordered.is_empty():
		out += "\n" + Words.say(session.kernel.data, session.kernel.state, "ui.top.purse_ordered") + __listed(month.ordered)
	return out


func __listed(of: Array[Change.OfMetric]) -> String:
	var lines := of.duplicate()
	lines.sort_custom(func(a: Change.OfMetric, b: Change.OfMetric) -> bool: return absf(a.delta) > absf(b.delta))
	var shown := int(session.kernel.data.bal("top_purse_lines"))
	var out := ""
	for line: Change.OfMetric in lines.slice(0, shown):
		out += "\n" + Words.say(session.kernel.data, session.kernel.state, "ui.top.purse_line",
			{"amount_signed": roundi(line.delta), "reason": line.reason})
	var rest := 0.0
	for line: Change.OfMetric in lines.slice(shown):
		rest += line.delta
	if lines.size() > shown:
		out += "\n" + Words.say(session.kernel.data, session.kernel.state, "ui.top.purse_rest",
			{"amount_signed": roundi(rest), "count": lines.size() - shown})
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

## Test seam: what a pool takes in a month (in the tooltip, and shown in
## grey before the first month settles).
func monthly_text(metric: String) -> String:
	return "+%d" % int(_monthly[metric]) if _monthly.has(metric) else ""

## Test seam: the icon standing in for a pool's name.
func icon_for(metric: String) -> ResourceIcon:
	return _icons.get(metric)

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
