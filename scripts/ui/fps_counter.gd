class_name FpsCounter
extends CanvasLayer
## The frame counter: the
## engine's own frames per second at the screen's top-right, in the top bar's
## free stretch left of MENU, over every screen and popup. GameRoot shows it
## while the menus' FPS row is on (GameSettings.set_show_fps), whatever DEV MODE
## says; it reads, never writes. In DEV MODE it says under it what a frame costs, a mean of
## the frames since it last read: the whole frame, all scripts' `_process` of it, and what the
## last picture was drawn with. Without DEV MODE none of that is measured.
## screens/ui/balance.csv ui_fps_right_px (its right edge's inset from the window's),
## ui_fps_bar_px (the band it is centred in: the top bar's height),
## ui_fps_refresh_s (how often it rereads), ui_fps_good / ui_fps_poor (the
## rates it turns from good to gold to bad at).

@onready var _label: Label = %FpsLabel
@onready var __cost: Label = %FrameCost
var _since := 0.0
var __session: Session
var __from := 0  ## the end (usec) of the frame the cost is counted from; 0 while nothing is measured
var __frames := 0  ## the frames counted since, and what their scripts took
var __scripts_ms := 0.0


func _enter_tree() -> void:
	__session = Session.of(self)


func _ready() -> void:
	UiPalette.style_header(_label, 14)
	_label.offset_right = -LookTables.number("ui_fps_right_px")
	_label.offset_left = _label.offset_right - 120.0
	_label.offset_bottom = LookTables.number("ui_fps_bar_px")
	__cost.offset_right = _label.offset_right
	process_priority = FrameShare.LAST + 1   # after every script, so that it sees what they all took
	visibility_changed.connect(_reread)
	_reread()

func _process(delta: float) -> void:
	if not visible:
		return
	_since += delta
	if DevMode.on:
		__measure()
	if _since >= LookTables.number("ui_fps_refresh_s"):
		_reread()

## This frame's scripts, which FrameShare has the start of.
func __measure() -> void:
	if __session == null or __session.frame_share == null:
		return
	if __from == 0:
		__from = Time.get_ticks_usec()
		return
	__frames += 1
	__scripts_ms += __session.frame_share.scripts_ms()


func _reread() -> void:
	_since = 0.0
	__say_cost()
	var fps := Engine.get_frames_per_second()
	_label.text = "%d FPS" % roundi(fps)
	var color := UiPalette.GOLD
	if fps >= LookTables.number("ui_fps_good"):
		color = UiPalette.good_color()
	elif fps < LookTables.number("ui_fps_poor"):
		color = UiPalette.bad_color()
	_label.add_theme_color_override("font_color", color)

## What a frame costs, in DEV MODE, and the count begins anew.
@warning_ignore("integer_division")  # whole thousands
func __say_cost() -> void:
	__cost.visible = visible and DevMode.on
	if not __cost.visible:
		__from = 0
		__frames = 0
		__scripts_ms = 0.0
	if __frames == 0:
		return
	var now := Time.get_ticks_usec()
	__cost.text = Words.say(null, "ui.fps.cost", {
		"frame": "%.1f" % (float(now - __from) / 1000.0 / __frames), "scripts": "%.1f" % (__scripts_ms / __frames),
		"calls": Msg.grouped(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"thousands": Msg.grouped(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)})
	__from = now
	__frames = 0
	__scripts_ms = 0.0


## Test seam.
func cost() -> String:
	return __cost.text if __cost.visible else ""

## Test seam.
func text() -> String:
	return _label.text

func _bal(key: String, fallback: float) -> float:
	return UiPalette.bal_or(key, fallback)
