class_name BattleMapView
extends RefCounted
## What the 3D map is told of the crown's battles (BattlePresentation._map_snapshot), made new for
## each call.

## Unit code -> its battle's action (GARRISON, ATTACK, DEFEND): a foe the crown sees in a fought
## battle reads ATTACK whatever its order.
var map_units: Dictionary[String, String] = {}
var battle_signals: Array[Flag] = []
var duel_shows: Array[DuelShow] = []
var envoy_shows: Array[EnvoyShow] = []
var rite_shows: Array[RiteShow] = []
var fields: Array[Site] = []
var sieges: Array[Ring] = []
## The towns whose walls stand breached though nobody besieges them -> where each is on the pack.
var breached: Dictionary[String, Vector2] = {}


## Whether two lists of sites say the same, battle for battle.
static func same_sites(a: Array[Site], b: Array[Site]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].id != b[i].id or a[i].place != b[i].place or a[i].at_pack != b[i].at_pack or a[i].units != b[i].units:
			return false
	return true


## Whether two lists of sieges say the same, town for town.
static func same_rings(a: Array[Ring], b: Array[Ring]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].town != b[i].town or a[i].ways != b[i].ways or a[i].closed != b[i].closed:
			return false
	return true


## A signal that stands by a unit: a red flag ("refusal") or a herald ("herald").
class Flag:
	extends RefCounted
	var key := ""
	var kind := ""
	var unit_code := ""


## A champions' duel fought on this day, to be played once; `winner` and `crown_side` are sides.
class DuelShow:
	extends RefCounted
	var key := ""
	var crown_code := ""
	var enemy_code := ""
	var crown_side := ""
	var winner := ""
	var fate := ""
	var passes := 0


## Envoys that ride out while the king has a choice to make, each from a unit of his side.
class EnvoyShow:
	extends RefCounted
	var key := ""
	var crown_code := ""
	var enemy_code := ""
	var crown_realm := ""
	var enemy_realm := ""


## The king's rite done on this day (BattleRite.KingsRite), to be played once.
class RiteShow:
	extends RefCounted
	var key := ""
	var kind := ""
	var lead_code := ""  ## the unit of the commander who performs it, before which he does
	var man_code := ""  ## the banneret's, "" for another rite
	var realm := ""  ## the crown's, whose flag is unfurled
	var line_codes: Array[String] = []  ## every unit of the crown's there


## One battle of the crown's: where it is, and the units in it the crown sees.
class Site:
	extends RefCounted
	var id := -1
	var place: Variant = ""
	var at_pack := Vector2.ZERO
	var units: Array[String] = []


## A siege of the crown's, its own or one of its towns': the town, the ways into it, how many are shut, the engines
## the besiegers have built, how far their ladders are, per cent (0 where none are wanted), whether they dig a mine,
## whether the walls are breached, whether the town is being stormed over the walls, on ladders, and those of the besieging units the crown sees.
class Ring:
	extends RefCounted
	var town := ""
	var at_pack := Vector2.ZERO
	var ways := 0
	var closed := 0
	var engines := 0
	var ladders := 0
	var mined := false
	var breached := false
	var scaled := false
	var besiegers: Array[String] = []
