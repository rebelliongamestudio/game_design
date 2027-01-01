class_name TownFell
extends News
## A town has been taken by arms: its manors, its stores and its garrison are the taker's to deal with already, and what
## the loss costs is not reckoned yet. SiegeSystem posts it. The crown has lost a town where `from` is the crown's realm.

var town := ""
var by := ""     ## the realm that took it
var from := ""   ## the realm that lost it
var host := ""   ## the enemy host that led the taking, "" for the crown's own men
var won_back := false   ## taken back from who had occupied it; no new occupation


static func _of(p_town: String, p_by: String, p_from: String, p_host: String, p_won_back: bool) -> TownFell:
	var out := TownFell.new()
	out.town = p_town
	out.by = p_by
	out.from = p_from
	out.host = p_host
	out.won_back = p_won_back
	return out
