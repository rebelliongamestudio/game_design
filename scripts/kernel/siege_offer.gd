class_name SiegeOffer
extends StateRecord
## Terms put to a besieged town, and what came of them: a Siege's `terms`, the last its besiegers
## offered. A courier carries one that has not been answered (CourierOrder.Terms). What it says is
## SiegeTerms' to weigh.

## How the garrison leaves the town.
const ARMED := "armed"
const UNARMED := "unarmed"
const CAPTIVE := "captive"
const GARRISON: Array[String] = [ARMED, UNARMED, CAPTIVE]

## The town's answer; "" while it waits. AGREED stands until the gates open; VOID was agreed and is off.
const AGREED := "agreed"
const REFUSED := "refused"
const VOID := "void"

const ALWAYS: Array[String] = ["garrison", "spared", "respite", "gold"]
const SOMETIMES: Array[String] = ["day", "answer", "reason", "falls_on", "hungry", "inside"]

var garrison := ARMED
var spared := false       ## the town is not sacked
var respite := 0          ## the days it waits for a relief before it opens; 0: at once
var gold := 0             ## what the besieger pays when the gates open
var day := -1             ## the day it reached the town, -1 while it rides
var answer := ""
var reason: Variant = ""  ## why it was refused, or is off: a message
var falls_on := -1        ## the day the gates open, once agreed
var hungry := false       ## the town had nothing left to eat when it was asked
var inside: Array[String] = []   ## the regiments of its realm that were there when it agreed (SiegeTerms.there): any other that comes is help


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


static func make(p_garrison: String, p_spared: bool, p_respite := 0, p_gold := 0) -> SiegeOffer:
	var out := SiegeOffer.new()
	out.garrison = p_garrison
	out.spared = p_spared
	out.respite = p_respite
	out.gold = p_gold
	return out


static func from_dict(d: Dictionary) -> SiegeOffer:
	var out := SiegeOffer.new()
	out.read(d)
	return out


func clone() -> SiegeOffer:
	return super() as SiegeOffer


## Whether the two ask and promise the same.
func same_as(other: SiegeOffer) -> bool:
	return garrison == other.garrison and spared == other.spared and respite == other.respite and gold == other.gold


func waits() -> bool:
	return day >= 0 and answer == ""


func stands() -> bool:
	return answer == AGREED


# --- Writing ---------------------------------------------------------------------

## It reaches the town on `today`.
func reach(today: int, starving: bool) -> void:
	touch()
	day = today
	hungry = starving


## The town agrees on `today`, held by `garrison_codes`.
func agree(today: int, garrison_codes: Array) -> void:
	touch()
	inside.assign(garrison_codes)
	answer = AGREED
	falls_on = today + respite


func refuse(why: Variant) -> void:
	touch()
	answer = REFUSED
	reason = why


## What was agreed is off.
func fall_through(why: Variant) -> void:
	touch()
	answer = VOID
	reason = why
