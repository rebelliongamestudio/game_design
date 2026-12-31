class_name LetterErrand
extends Errand
## PRISONER_LETTER: a prisoner proposal's letter. Its courier rides by PrisonerCommunications, which also takes what he
## brings.


func carried() -> Dictionary:
	return Msg.make("courier.order.hand_over" if (order as CourierOrder.Letter).phase == "fulfill" else "courier.order.prisoner_letter")
