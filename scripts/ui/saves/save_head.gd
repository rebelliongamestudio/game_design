class_name SaveHead
extends RefCounted
## What the list of saves shows of one, without the save being read (SavedReigns).

var path := ""
var given_name := ""     ## what the player calls it; "" for none
var house := ""          ## the king's family; "" where nothing tells
var tick := -1           ## the month and its day the reign stands at; -1 where nothing tells
var day := 1
var saved_at := 0        ## when it was written, seconds since 1970
var picture: Texture2D = null   ## what the map showed; null for none
## Why it cannot be read, a message; Msg.ok() for one that can.
var refused := Msg.ok()


func is_readable() -> bool:
	return Msg.is_ok(refused)


## When it was written, by the clock of this computer: "2026-12-30 14:32".
func written() -> String:
	var bias := int(Time.get_time_zone_from_system()["bias"]) * 60
	return Time.get_datetime_string_from_unix_time(saved_at + bias, true).left(16)
