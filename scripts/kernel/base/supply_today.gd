class_name SupplyToday
extends RefCounted
## What the day's supply (SupplyLines.day_step) found, for the parts of the same day that come after
## it. TickEngine hands it on; it is never saved, and on another day it says nothing.

var day := -1
## What each open line loses on its road, per mille.
var losses: Dictionary[String, int] = {}
## The regiments that were brought their whole ration, by their line or the town they camp by.
var fed: Dictionary[String, bool] = {}


func brought_ration(state: GameState, code: String) -> bool:
	return day == state.absolute_day() and fed.has(code)
