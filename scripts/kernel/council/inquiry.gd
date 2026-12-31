class_name Inquiry
extends StateRecord
## The one person the Spymaster is looking into, and the day his letter comes (CourtData.inquiry,
## null when he looks into nobody). InquiryOrder opens it and Inquiries takes it off; between the two it is not
## written. Nothing of the answer is in it: the dice are thrown when the letter is written.


var who := ""      ## a character id
var due_day := 0   ## counted from the reign's first


## The inquiry under way, null when the Spymaster looks into nobody.
static func under_way(state: GameState) -> Inquiry:
	return state.court.inquiry


static func _of(p_who: String, p_due_day: int) -> Inquiry:
	var inquiry := Inquiry.new()
	inquiry.who = p_who
	inquiry.due_day = p_due_day
	return inquiry
