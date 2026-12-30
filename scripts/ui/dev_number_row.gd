class_name DevNumberRow
extends HBoxContainer
## One number of DEV MODE's panel (DevNumbersPanel): its name, what it is to be, and the button that sets it.

signal asked(path: String, value: Variant)

var __path := ""

@onready var __label: Label = %Label
@onready var __value: SpinBox = %Value
@onready var __choice: OptionButton = %Choice
@onready var __set: Button = %Set


func _ready() -> void:
	__set.pressed.connect(__ask)


## Shows the number as it stands; what was written and not set is gone.
func show_figure(names: NameAnswers, figure: DevNumbers.Figure) -> void:
	__path = figure.path
	__label.text = Words.text(names, figure.label)
	__label.tooltip_text = __label.text
	__value.visible = figure.law == ""
	__choice.visible = figure.law != ""
	if __choice.visible:
		__choice.clear()
		for value in figure.choices:
			__choice.add_item(Words.value_word(value))
			__choice.set_item_metadata(-1, value)
		__choice.select(figure.choices.find(figure.chosen))
		return
	__value.step = 1.0 if figure.is_whole else 0.1
	__value.min_value = figure.least
	__value.max_value = figure.most
	__value.set_value_no_signal(figure.now)


func __ask() -> void:
	if __choice.visible:
		asked.emit(__path, __choice.get_selected_metadata())
		return
	__value.apply()   # what is still being typed counts
	asked.emit(__path, __value.value)
