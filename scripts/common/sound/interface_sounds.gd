class_name InterfaceSounds
extends Node
## The one place that plays what the player hears when he touches the interface, on the
## Effects bus: what each kind sounds like is data (interface_sounds.csv). Every button, tab,
## list and link that enters the tree is heard without a line of its own; a screen says only
## what is more than a press (play, set_kind, watch). Of what one press asks for, the sound of
## the highest priority alone is heard. It reads nothing of the game.
##
## GameRoot makes one; where none stands (a test, a tool), play() and watch() are silent.

## A sound was begun: its kind and the take's path.
signal heard(kind: String, take: String)

const GROUP := &"interface_sounds"
const KIND := &"interface_sound"       ## a button's own kind, "" for a silent one
const SHOWN := &"interface_sound_shown"  ## whether a watched sheet was heard to open
const SHEETS: Array[String] = ["open", "close"]

var __hold_s := 0.0
var __quiet_s := 0.0
var __due: InterfaceSound  ## the highest asked for while the hold runs, null for none
var __wait_s := 0.0
var __wait_frames := 0
var __quiet_left := 0.0
var __last: InterfaceSound  ## what was heard last
var __turns: Dictionary[String, int] = {}  ## kind -> its next take
var __streams: Dictionary[String, AudioStream] = {}


func _init(balance: Dictionary) -> void:
	name = "InterfaceSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	__hold_s = float(balance.get("ui_sound_hold_s", 0.0))
	__quiet_s = float(balance.get("ui_sound_quiet_s", 0.0))


## Asks for `kind` on behalf of `from`, a node of the tree.
static func play(from: Node, kind: String) -> void:
	if not from.is_inside_tree():
		return
	var player := from.get_tree().get_first_node_in_group(GROUP) as InterfaceSounds
	if player != null:
		player.ask(kind)


## `button` sounds as `kind`, "" for not at all, in place of a button's own sound.
static func set_kind(button: BaseButton, kind: String) -> void:
	button.set_meta(KIND, kind)


## `sheet` is heard as `kind` when it comes to be seen, and as "close" when it goes again.
static func watch(sheet: CanvasItem, kind := "open") -> void:
	if not sheet.visibility_changed.is_connected(__seen_changed):
		sheet.visibility_changed.connect(__seen_changed.bind(sheet, kind))


static func __seen_changed(sheet: CanvasItem, kind: String) -> void:
	var now := sheet.is_visible_in_tree()
	if now == bool(sheet.get_meta(SHOWN, false)):
		return
	sheet.set_meta(SHOWN, now)
	play(sheet, kind if now else "close")


func _enter_tree() -> void:
	add_to_group(GROUP)
	get_tree().node_added.connect(__listen_to)
	for node: Node in get_tree().root.find_children("*", "", true, false):
		__listen_to(node)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(__listen_to)


## Asks for `kind`: heard after the hold, unless a higher one is asked for first.
func ask(kind: String) -> void:
	var sound: InterfaceSound = LookTables.all().interface_sounds.get(kind)
	if sound == null or (__quiet_left > 0.0 and __follows_too_close(sound)):
		return
	if __due == null:
		__wait_s = __hold_s
		__wait_frames = 2
	if __due == null or sound.priority > __due.priority:
		__due = sound


## Within the quiet after a sound: whatever is below it, and a second sheet of the same press
## (one Esc may put two away).
func __follows_too_close(sound: InterfaceSound) -> bool:
	return sound.priority < __last.priority or (sound == __last and sound.kind in SHEETS)


func _process(delta: float) -> void:
	__quiet_left -= delta
	if __due == null:
		return
	__wait_s -= delta
	__wait_frames -= 1
	if __wait_s <= 0.0 and __wait_frames <= 0:
		var due := __due
		__due = null
		__last = due
		__quiet_left = __quiet_s
		__sound(due)


func __sound(sound: InterfaceSound) -> void:
	var turn := int(__turns.get(sound.kind, 0)) % sound.takes.size()
	__turns[sound.kind] = turn + 1
	var take := sound.takes[turn]
	var stream := __stream(take)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = sound.volume_db
	player.bus = EffectsLoudness.BUS
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	heard.emit(sound.kind, take)


## A take by its import, or from the file itself where nothing is imported yet.
func __stream(path: String) -> AudioStream:
	if not __streams.has(path):
		if ResourceLoader.exists(path):
			__streams[path] = load(path) as AudioStream
		elif FileAccess.file_exists(path):
			__streams[path] = AudioStreamWAV.load_from_file(path)
		else:
			return null
	return __streams[path]


func __listen_to(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		__connect(button.pressed, __pressed.bind(button))
		__connect(button.gui_input, __touched.bind(button))
	elif node is TabBar:
		__connect((node as TabBar).tab_clicked, __chosen.bind("switch"))
	elif node is ItemList:
		__connect((node as ItemList).item_clicked, func(_i: int, _at: Vector2, _b: int) -> void: ask("button"))
	elif node is RichTextLabel:
		__connect((node as RichTextLabel).meta_clicked, __chosen.bind("button"))
	elif node is PopupMenu:
		__connect((node as PopupMenu).id_pressed, __chosen.bind("button"))


static func __connect(to: Signal, what: Callable) -> void:
	if not to.is_connected(what):
		to.connect(what)


func __chosen(_what: Variant, kind: String) -> void:
	ask(kind)


func __pressed(button: BaseButton) -> void:
	var toggles := button.toggle_mode or button is OptionButton
	ask(String(button.get_meta(KIND, "switch" if toggles else "button")))


## A press on a dead button says that it was refused.
func __touched(event: InputEvent, button: BaseButton) -> void:
	var click := event as InputEventMouseButton
	if button.disabled and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		ask("refused")
