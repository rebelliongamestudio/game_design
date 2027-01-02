class_name LinePair
extends StateRecord
## One fight of a battle's day (BattlePairs): the two blocks on a file, who falls on their
## flanks and who shoots into them, and, once it is resolved, what came of it (`outcome`).
## `kind` is "line" for blocks hand to hand, else the blow that reaches them
## (BattlePairs._struck). A StateRecord.


var kind := "line"
var file := 0
var att := ""
var def := ""
var att_flank: Array[String] = []
var def_flank: Array[String] = []
var att_shots: Array[String] = []
var def_shots: Array[String] = []
@export_group(_FLAT_PARTS)
var outcome: Outcome = null   ## null until it is resolved


## What a resolved fight came to: the powers, the draw, its tier and what each unit in it takes.
class Outcome:
	extends StateRecord
	var att_power := 0
	var def_power := 0
	var odds := 0
	var roll := 0
	var eff := 0
	var tier := ""
	var loss_permille: Dictionary = {}   ## {unit: permille of its men}
	var morale: Dictionary = {}          ## {unit: morale points}
	var wounded_share_permille := 0


func _new_part(_field: String) -> StateRecord:
	return Outcome.new()


static func _make(of_file: int, attacker: String, defender: String) -> LinePair:
	var p := LinePair.new()
	p.file = of_file
	p.att = attacker
	p.def = defender
	return p


static func from_dict(d: Dictionary) -> LinePair:
	var p := LinePair.new()
	p.read(d)
	return p


## `side`'s block, "att" or "def".
func main(side: String) -> String:
	return att if side == "att" else def


## The block that `side` strikes.
func _faced(side: String) -> String:
	return def if side == "att" else att


## `side`'s units on the other block's flank.
func _flank(side: String) -> Array[String]:
	return att_flank if side == "att" else def_flank


## `side`'s shooters into the fight.
func shots(side: String) -> Array[String]:
	return att_shots if side == "att" else def_shots


## `side`'s units hand to hand, who bear its losses.
func fighters(side: String) -> Array[String]:
	var out: Array[String] = [main(side)]
	out.append_array(_flank(side))
	return out


## Every unit in the fight: both blocks, those on the flanks, and the shooters.
func members() -> Array[String]:
	var out := fighters("att")
	out.append_array(fighters("def"))
	out.append_array(att_shots)
	out.append_array(def_shots)
	return out
