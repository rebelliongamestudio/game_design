class_name SupplyToday
extends RefCounted
## What the day's supply (SupplyLines.day_step) found, for the parts of the same day that come after
## it. TickEngine hands it on; it is never saved, and on another day it says nothing.

var day := -1
## What each open line loses on its road, per mille.
var losses: Dictionary[String, int] = {}
## The regiments that were brought their whole ration, by their line or the town they camp by.
var fed: Dictionary[String, bool] = {}
## What each regiment uses a month, worked out once while its men and its place stand: from the day's supply
## until men leave or join (`men_moved`).
var __uses: Dictionary[String, int] = {}


func brought_ration(state: GameState, code: String) -> bool:
	return day == state.absolute_day() and fed.has(code)


## The month's use kept for `code`; -1 for none, and on another day than its own.
func use_kept(state: GameState, code: String) -> int:
	return __uses.get(code, -1) if day == state.absolute_day() else -1


func keep_use(code: String, use: int) -> void:
	__uses[code] = use


## Men have left or joined, or may have: what they use is worked out anew.
func men_moved() -> void:
	__uses.clear()
