class_name OrdersLapsed
extends News
## Nothing the king told a regiment to do holds any longer, whoever it serves from now on: it is sent home or to its
## quarters, its company's contract is over, or it is about to go over to rebels. Whoever posts this tells it
## afterwards what it does next.

var code := ""
## Why, a message.
var why := {}


static func of(p_code: String, p_why: Dictionary) -> OrdersLapsed:
	var out := OrdersLapsed.new()
	out.code = p_code
	out.why = p_why
	return out
