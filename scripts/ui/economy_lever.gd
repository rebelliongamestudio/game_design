class_name EconomyLever
extends HBoxContainer
## One thing the king can do about a price, on the ECONOMY page: the button that does it, or opens the page where
## it is done, and beside it what it brings. The look is scenes/panels/economy_lever.tscn.

signal pressed

var __lever: MarketLever


func _ready() -> void:
	%Do.pressed.connect(func() -> void: pressed.emit())


func show_lever(of_lever: MarketLever, does: String, brought: String, greyed: bool) -> void:
	__lever = of_lever
	%Do.text = does
	%Do.disabled = greyed
	%Note.text = brought


func lever() -> MarketLever:
	return __lever


func button() -> Button:
	return %Do


func note_text() -> String:
	return %Note.text
