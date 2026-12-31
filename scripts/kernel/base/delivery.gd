class_name Delivery
extends RefCounted
## What came of an order that reached its unit: what a receipt says of it, and the supply news it made.

const DELIVERED := "delivered"
## A newer order had come first.
const STALE := "stale"
## It could no longer be obeyed.
const LAPSED := "lapsed"
var type := ""
var said: Variant = ""  ## a message; "" or Msg.ok() for nothing
## What the Marshal's letter on supplies tells of it (SupplyLines.take_set: set_out, order_void); null for nothing.
var supply: RegimentNews.Supply = null

func _init(p_type := DELIVERED, p_said: Variant = "") -> void:
	type = p_type
	said = p_said
