class_name UnitLeftService
extends News
## A regiment with its men in it takes the king's orders no longer (HouseMen.is_kings): its house has called it home, it
## has passed to a house and is not in the field, or it has gone over to rebels.

var code := ""


static func of(p_code: String) -> UnitLeftService:
	var out := UnitLeftService.new()
	out.code = p_code
	return out
