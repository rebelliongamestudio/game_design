class_name BreadPrice
extends Button
## The price of bread in the top bar: what a cart of it fetches over the whole realm, with the arrow of the last
## month (up where it is dearer, down where cheaper, none where it has not moved). A press asks for the prices
## (Session.economy_requested). The hint, worked out when it is asked for, says the price against an ordinary
## year's and the causes of the most gold either way. Hidden where the realm has no market. The look is the Bread
## node of scenes/hud/top_bar.tscn.

## This view's session: the nearest provider above it, found once as the view enters the tree (Session.of).
var session: Session
## The price and the way it went as last read, which the button words, and whether they have been read at all.
var __gold := 0
var __trend := 0
var __read := false
## Reading them weighs every market of the realm, over and over: after the first it waits for a share of a frame.
var __read_later := FrameWork.new(FrameWork.For.DAY, __read_step)


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	($Up as Label).add_theme_color_override("font_color", UiPalette.bad_color())
	($Down as Label).add_theme_color_override("font_color", UiPalette.good_color())
	pressed.connect(func() -> void: session.economy_requested.emit(""))
	visible = false   # the scene's stand-in is no figure of this reign


## A language change words the price again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__show()


## Reads the price and the way it went: at once where nothing stands yet, else when there is a share of a frame for
## it, and what stands stands till then.
func refresh() -> void:
	if __read:
		FrameShare.soon(session.frame_share, __read_later)
	else:
		__read_step()


func __read_step() -> bool:
	if is_inside_tree() and session.kernel.has_reign():
		__read = true
		__gold = session.kernel.market.gold_a_cart("", "civil")
		__trend = session.kernel.market.trend("", "civil")
		__show()
	return true


func __show() -> void:
	visible = __gold > 0
	($Up as Label).visible = __trend > 0
	($Down as Label).visible = __trend < 0
	if visible:
		text = Words.say(session.kernel.names, "ui.top.bread", {"gold": Msg.grouped(__gold)})


## The hint: the engine asks for it as the pointer rests here.
func _get_tooltip(_at: Vector2) -> String:
	if not session.kernel.has_reign():
		return ""
	var names := session.kernel.names
	var trend := session.kernel.market.trend("", "civil")
	var moved := Msg.make("ui.top.bread_same")
	if trend != 0:
		moved = Msg.make("ui.top.bread_more" if trend > 0 else "ui.top.bread_less", {"by": Msg.grouped(absi(trend))})
	var lines: PackedStringArray = [Words.say(names, "ui.top.bread_tip", {
		"gold": Msg.grouped(session.kernel.market.gold_a_cart("", "civil")), "trend": moved,
		"base": Msg.grouped(GoodsFigure.units_a_cart("civil", session.kernel.data))})]
	for line: MarketCauses.Line in __chief(session.kernel.market.why("", "civil")):
		lines.append(Words.say(names, "economy.cause", {"gold_signed": line.gold, "why": line.told("", "civil")}))
	lines.append(Words.say(names, "ui.top.bread_click"))
	return "\n".join(lines)


## Of `why` (the dearest first) the lines of the most gold either way, as many as `top_bread_causes`, in its order.
static func __chief(why: Array[MarketCauses.Line]) -> Array:
	var by_size := why.duplicate()
	by_size.sort_custom(func(a: MarketCauses.Line, b: MarketCauses.Line) -> bool: return absi(a.gold) > absi(b.gold))
	by_size = by_size.slice(0, int(LookTables.number("top_bread_causes")))
	return why.filter(func(line: MarketCauses.Line) -> bool: return line in by_size)
