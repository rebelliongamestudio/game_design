class_name DevelopmentTierMoved
extends News
## A realm's score on an axis of its development has come to another tier. DevelopmentSystem.move, through which every
## score moves, posts it once score, tier and log are written.

var realm := ""
var axis := ""   ## one of DevelopmentTier.AXES
var from_tier := 0
var to_tier := 0


static func _of(p_realm: String, p_axis: String, p_from_tier: int, p_to_tier: int) -> DevelopmentTierMoved:
	var out := DevelopmentTierMoved.new()
	out.realm = p_realm
	out.axis = p_axis
	out.from_tier = p_from_tier
	out.to_tier = p_to_tier
	return out
