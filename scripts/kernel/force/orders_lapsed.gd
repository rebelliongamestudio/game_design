class_name OrdersLapsed
extends News
## Nothing the king told a regiment to do holds any longer, whoever it serves from now on: it is sent home or to its
## quarters, its company's contract is over, nobody is left in it, or it is about to go over to rebels. Posted before the
## regiment is told what it does next (NewsBus): a march set down earlier would end with the rest.

var code := ""
## Why, a message.
var why := {}


static func of(p_code: String, p_why: Dictionary) -> OrdersLapsed:
	var out := OrdersLapsed.new()
	out.code = p_code
	out.why = p_why
	return out
