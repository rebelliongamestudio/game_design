class_name EconomyReason
extends HBoxContainer
## One thing that makes a price what it is, on the ECONOMY page: the gold a cart it adds, in red, or takes off, in
## green, and its words. The look is scenes/panels/economy_reason.tscn.


func show_line(gold: int, words: String) -> void:
	%Dear.visible = gold > 0
	%Cheap.visible = gold <= 0
	%Dear.text = LawWords.points(gold)
	%Cheap.text = LawWords.points(gold)
	%Words.text = words


## The figure that shows: the red one where it makes the price dearer, the green one where cheaper.
func figure_label() -> Label:
	return %Dear if %Dear.visible else %Cheap


func figure_text() -> String:
	return figure_label().text


func words_text() -> String:
	return %Words.text
