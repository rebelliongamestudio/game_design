class_name TalkPage
extends Container
## The words on the talk sheet, in the room the sheet leaves them. No line is ever cut: words that do not
## fit show as many whole lines as do, and under them stands `more`, for as long as any of them lies below;
## a press on it reads on by what was shown. A scroll that stops between two lines settles on one. The sheet
## itself is the scene's to size (ConversationScene._fit_sheet).

## Seconds a press on `more` takes to turn the words, and a scroll to settle.
const TURN_TIME := 0.25
const SETTLE_TIME := 0.1

@export var scroll: ScrollContainer
@export var words: RichTextLabel
@export var more: Button
## Runs from the last move of the scroll until it settles.
@export var still: Timer

var __turning: Tween


func _ready() -> void:
	words.resized.connect(queue_sort)
	scroll.get_v_scroll_bar().value_changed.connect(__on_scrolled)
	more.pressed.connect(read_on)
	still.timeout.connect(__settle)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		__lay()


## New words stand on the sheet: they are laid out afresh.
func written() -> void:
	if __turning != null:
		__turning.kill()
	words.custom_minimum_size.y = 0.0
	queue_sort()


## Whether some of the words lie below what is shown.
func goes_on() -> bool:
	return scroll.scroll_vertical + scroll.size.y < words.get_content_height() - 1.0


## Turns to the first line that is not shown yet, or as far down as there are words.
func read_on() -> void:
	__turn_to(__line_top(scroll.scroll_vertical + scroll.size.y), TURN_TIME)


func __lay() -> void:
	var whole := float(words.get_content_height())
	var tall := size.y
	var mark := more.get_combined_minimum_size()
	if whole > size.y:
		tall = __line_top(size.y - mark.y)
		# the last turn, too, begins with a whole line
		words.custom_minimum_size.y = __line_top(whole - tall, true) + tall
	else:
		words.custom_minimum_size.y = 0.0
	fit_child_in_rect(scroll, Rect2(0.0, 0.0, size.x, tall))
	fit_child_in_rect(more, Rect2(size.x - mark.x, tall, mark.x, mark.y))
	more.visible = goes_on()


## The top of the line that begins at `at` or is the last to begin before it; with `after`, the first to begin
## from there on.
func __line_top(at: float, after := false) -> float:
	var best := 0.0
	for line: int in words.get_line_count():
		var top := words.get_line_offset(line)
		if top > at + 0.5:
			return top if after else best
		best = top
	return best


func __on_scrolled(_value: float) -> void:
	more.visible = goes_on()
	still.start()


func __settle() -> void:
	var at := float(scroll.scroll_vertical)
	var above := __line_top(at)
	var below := __line_top(at, true)
	var top := above if at - above < below - at else below
	if absf(top - at) >= 1.0:
		__turn_to(top, SETTLE_TIME)


func __turn_to(top: float, seconds: float) -> void:
	if __turning != null:
		__turning.kill()
	__turning = create_tween()
	__turning.tween_property(scroll, "scroll_vertical", roundi(top), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
