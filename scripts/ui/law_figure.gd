class_name LawFigure
extends HBoxContainer
## A figure of a law's on its sheet (LawSheet): what it is, what it comes to now, and what it would come to at
## the value in the king's hand, in red or green ink where that is worse or better for the crown. The look is
## scenes/panels/law_figure.tscn.

@export var ink := Color("2b1f15")
@export var better := Color("3f5b22")
@export var worse := Color("9b2c1f")


## `beside`: both sides are written, now and then; else only `then`. A side that is not told yet (LawAhead.step) has
## a mark in its place.
func show_figure(names: NameAnswers, figure: LawAhead.Figure, beside: bool) -> void:
	%What.text = LawWords.named(figure.what)
	%Now.text = __side(names, figure.what, figure.now, figure.now_known) if beside else ""
	%Then.text = __side(names, figure.what, figure.then, figure.then_known)
	var way := signf(figure.then - figure.now) * figure.good if figure.moves() else 0.0
	%Then.add_theme_color_override(&"font_color", better if way > 0.0 else worse if way < 0.0 else ink)


static func __side(names: NameAnswers, what: String, worth: float, known: bool) -> String:
	return LawWords.amount(names, what, worth) if known else Words.word("law", "pending")


## Test seam.
func written() -> String:
	return "%s %s %s" % [%What.text, %Now.text, %Then.text]
