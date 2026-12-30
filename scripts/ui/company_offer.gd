class_name CompanyOffer
extends VBoxContainer
## One company for hire in the recruitment window (ArmyRecruitmentPanel): what it is, what it costs now
## and each month, and the order that hires it, or why it cannot be given.

signal chosen(request: ActionRequest)
var __request: ActionRequest


func _ready() -> void:
	%Hire.pressed.connect(func() -> void: chosen.emit(__request))


func show_offer(offer: OrderOffer, names: NameAnswers) -> void:
	__request = offer.request
	%Terms.text = Words.text(names, offer.label)
	%Hire.text = Words.text(names, offer.short)
	%Hire.disabled = not offer.allowed()
	%Refusal.visible = not offer.allowed()
	%Refusal.text = "" if offer.allowed() else Words.text(names, offer.error)
