class_name SpyOrderMenu
extends PopupMenu
## A right click on open ground: with units of the player's chosen, the row that sends them there
## (ArmyOrderMenu.march_here), then "Send a spy here" — the fee and the estimated days — which runs
## SPY_SEND there. Lives in court.tscn / conversation.tscn as %SpyOrders.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

const SEND := 0
const MARCH := 1

var _map: Map3DOrderView = null
var _army: ArmyOrderMenu = null
var _target := Vector2(-1, -1)
## Where the click was, in the map's own px.
var __at := Vector2.ZERO


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	id_pressed.connect(_on_id)


## Follow a map, as ArmyOrderMenu.follow does. `army` is the same screen's
## regiment menu: while it is aiming a march, the ground's right click is
## its to answer.
func follow(map: Map3DOrderView, army: ArmyOrderMenu = null) -> void:
	_map = map
	_army = army
	map.ground_menu_requested.connect(_open_at)


func _open_at(pack_px: Vector2, at: Vector2) -> void:
	# A march being aimed: a right click on the ground gives the aim up, as
	# Escape does, rather than offering a spy.
	if _army != null and (_army.aiming() != "" or _army.supply_picking() != ""):
		_army.withdraw_aim()
		return
	_target = pack_px
	__at = at
	clear()
	__add_march_row()
	var gold := ArmyOrderChecks.spy_gold(session.kernel.data)
	# day-ends, the day now running the first, as the ride counts them
	var days := CourierSystem.spy_eta_days(session.kernel.data, session.kernel.state, pack_px)
	add_item(Words.say(session.kernel.data, session.kernel.state, "ui.map.spy.send", {"n": days, "gold": gold}), SEND)
	var row := get_item_index(SEND)
	set_item_tooltip(row, Words.text(session.kernel.data, session.kernel.state, MapManors.place_label(session.kernel.data, session.kernel.state, pack_px)))
	# The kernel decides (ActionSystem.validate): a refused spy shows greyed, with its reason.
	var why := ActionSystem.new(session.kernel.data).validate(
			ActionRequest.make("SPY_SEND", {"x": pack_px.x, "y": pack_px.y}), session.kernel.state)
	if Words.refuses(why):
		set_item_disabled(row, true)
		set_item_tooltip(row, Words.text(session.kernel.data, session.kernel.state, why))
	_pop(at)


func __add_march_row() -> void:
	var march := _army.march_here_row(_target) if _army != null else {}
	if march.is_empty():
		return
	add_item(String(march["label"]), MARCH)
	set_item_disabled(0, march["why"] != "")
	set_item_tooltip(0, String(march["hint"] if march["why"] == "" else march["why"]))


## `at` in the map's own px — mirrors ArmyOrderMenu._pop's conversion.
func _pop(at: Vector2) -> void:
	var origin := Vector2.ZERO
	if _map != null:
		origin = _map.get_global_rect().position
	popup_on_parent(Rect2i(Vector2i((origin + at).round()), Vector2i(1, 1)))


func _on_id(id: int) -> void:
	if id == MARCH:
		_army.march_here(_target, __at)
		return
	if id != SEND or _target.x < 0.0:
		return
	var outcome: OrderOutcome = await session.ask(&"try_execute", [ActionRequest.make("SPY_SEND", {"x": _target.x, "y": _target.y})])
	if not outcome.ok:
		session.publish_news(outcome.error)
		_target = Vector2(-1, -1)
		return
	for reason: Variant in outcome.reasons_under("intel"):
		session.publish_news(reason)
	_target = Vector2(-1, -1)
