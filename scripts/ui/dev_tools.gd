class_name DevTools
extends PanelContainer
## The tool panel on the right of the pause menu (DevNumbersPanel is on its left), only while DEV MODE is on: run on to a month, give the treasury
## gold, open a story event. Each is an order of the kernel's (DevOrders); the panel only sends it.

## A story's event was opened: whoever shows the menu puts it away and lets the event be heard.
signal event_opened
## The reign was run on: what stands before the king is of a month that is over.
signal ran_on

var session: Session
var __running := false

@onready var __month: OptionButton = %Month
@onready var __run: Button = %Run
@onready var __gold: SpinBox = %Gold
@onready var __give: Button = %Give
@onready var __event: OptionButton = %Event
@onready var __open: Button = %Open
@onready var __said: Label = %Said


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	__run.pressed.connect(__run_on)
	__give.pressed.connect(__give_gold)
	__open.pressed.connect(__open_event)


## Shown or not, and its lists as the reign stands: asked as the menu opens and as DEV MODE turns.
func refresh() -> void:
	visible = DevMode.on and session.kernel.state != null
	if not visible:
		__running = false
		return
	var chosen := __month.get_selected_id()
	__month.clear()
	for tick in range(session.kernel.time.tick() + 1, session.kernel.time.tick() + DevOrders.MONTHS_AHEAD + 1):
		__month.add_item(__words(Calendar.month(tick)), tick)
	__month.select(maxi(__month.get_item_index(chosen), 0))
	if __event.item_count == 0:
		var codes := session.kernel.data.events_by_id.keys()
		codes.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for code: String in codes:
			__event.add_item("%s  %s" % [code, Words.story_title(session.kernel.names, code)])
			__event.set_item_metadata(-1, code)


func is_running() -> bool:
	return __running


## A month a frame, so the panel says how far it has come; pressed again, it stops at the month's end.
func __run_on() -> void:
	if __running:
		__running = false
		return
	var to := __month.get_selected_id()
	__running = true
	__turn(false)
	var answer := Answer.new()
	while __running and is_visible_in_tree() and answer.is_ok() and session.kernel.time.tick() < to:
		answer = await session.ask(&"dev_run_on", [to])
		__said.text = __words(session.kernel.time.month())
	__running = false
	__turn(true)
	refresh()
	ran_on.emit()
	if not answer.is_ok():
		__said.text = __words(answer.error)


## The other orders wait while it runs.
func __turn(free: bool) -> void:
	for control: BaseButton in [__month, __give, __event, __open]:
		control.disabled = not free


func __give_gold() -> void:
	var answer: Answer = await session.ask(&"dev_gold", [int(__gold.value)])
	__said.text = Words.say(null, "dev.panel.treasury", {"gold": Msg.grouped(int(session.kernel.realm.figure("treasury")))}) \
		if answer.is_ok() else __words(answer.error)


func __open_event() -> void:
	var answer: Answer = await session.ask(&"dev_event", [String(__event.get_selected_metadata())])
	__said.text = __words(answer.error)
	if answer.is_ok():
		event_opened.emit()


func __words(said: Dictionary) -> String:
	return Words.text(session.kernel.names, said)
