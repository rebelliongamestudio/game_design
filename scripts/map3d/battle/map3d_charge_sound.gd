class_name Map3DChargeSound
extends RefCounted
## What horse sound like on their battle's ride (Map3DBattleRides): a horn before the first of them moves, a herd's hoofs that swell as they come at the
## foe and sink as they go home, heard from where the riders are, and the riders' roar as they close. The blow of a
## horse on a man is a duel contact's (Map3DDuelDriver, TRAMPLE). View-only.

const HORN := "HORN"
const GALLOP := "GALLOP"
const ROAR := "ROAR"

var __hoofs: Dictionary[String, AudioStreamPlayer3D] = {}  ## code -> its loop, a child of its piece's node
var __quiet_s := 0.0  ## real seconds until a horn may sound again: one call for all who ride out together
var __before: Dictionary[String, float] = {}  ## code -> the second of its ride a frame ago


func heard() -> bool: return not __hoofs.is_empty()


func silence() -> void:
	for code: String in __hoofs.keys():
		__stop(code)
	__before.clear()
	__quiet_s = 0.0


## The loudness of `ride`'s hoofs at its second, dB on a gallop's own: 0 as they strike, `far_db` as they set off and
## when they are home; SILENT_DB when nobody rides.
static func swell_db(ride: Map3DPiece.Ride, far_db: float) -> float:
	var off := sets_off(ride)
	var home := 0.0
	for rider in ride.riders:
		home = maxf(home, rider.home)
	if ride.t < off or ride.t >= home:
		return Map3DUnitSound.SILENT_DB
	if ride.t < ride.first_blow:
		return lerpf(far_db, 0.0, clampf(inverse_lerp(off, ride.first_blow, ride.t), 0.0, 1.0))
	return lerpf(0.0, far_db, clampf(inverse_lerp(ride.inside.y, home, ride.t), 0.0, 1.0))


## The second at which the first of `ride`'s riders leaves his place.
static func sets_off(ride: Map3DPiece.Ride) -> float:
	var off := INF
	for rider in ride.riders:
		off = minf(off, rider.sets_off)
	return off


## One frame: each riding piece's hoofs at their loudness, silent while the clock stands (`speed` 0), and its roar once.
func step(camera: Camera3D, pieces: Dictionary, speed: int, delta: float) -> void:
	var table := GameArt.table(GameArt.CHARGE_SOUNDS)
	var fade := LookTables.number("map3d_unit_sound_fade_db_s") * delta
	__quiet_s = maxf(__quiet_s - delta, 0.0)
	for code: String in pieces:
		var piece: Map3DPiece = pieces[code]
		var ride := piece.battle.ride if piece.in_battle() else null
		if ride == null or camera == null or table == null or not piece.build.node.is_visible_in_tree():
			__before.erase(code)
			continue
		if ride.foot != null:
			__foot_calls(camera, piece, ride, table, speed)
			continue
		var at := __middle(ride)
		var near := Map3DUnitSound.gain_db(camera.global_position.distance_to(at))
		var swell := swell_db(ride, LookTables.number("map3d_charge_far_db"))
		var calls: bool = __before.get(code, 0.0) < ride.horn_s and ride.t >= ride.horn_s if ride.clash else not __before.has(code)
		if calls and __quiet_s <= 0.0 and speed > 0 and ride.t < sets_off(ride):
			__quiet_s = LookTables.number("map3d_charge_horn_gap_s")
			Map3DUnitSound.play_once(camera, piece.build.node, table.of(HORN) as AudioStream, LookTables.number("map3d_charge_horn_db"), "HornSound", at)
		var roars := ride.first_blow - LookTables.number("map3d_charge_roar_lead_s") * maxi(speed, 1)
		if __before.get(code, INF) < roars and ride.t >= roars:
			Map3DUnitSound.play_once(camera, piece.build.node, table.of(ROAR) as AudioStream, LookTables.number("map3d_charge_roar_db"), "RoarSound", at)
		__before[code] = ride.t
		if speed == 0 or near <= Map3DUnitSound.SILENT_DB or swell <= Map3DUnitSound.SILENT_DB:
			continue
		var player := __player_for(code, piece, table.of(GALLOP) as AudioStream)
		if player == null:
			continue
		player.global_position = at
		player.volume_db = move_toward(player.volume_db, near + swell + LookTables.number("map3d_charge_gallop_db"), fade)
		player.set_meta("rides", true)
	for code: String in __hoofs.keys():
		if not is_instance_valid(__hoofs[code]):  # freed with its piece's node
			__hoofs.erase(code)
			continue
		var player := __hoofs[code]
		if player.get_meta("rides", false):
			player.set_meta("rides", false)
			continue
		player.volume_db -= fade
		if player.volume_db < LookTables.number("map3d_unit_sound_floor_db") - 20.0:
			__stop(code)


## Foot's clash has no hoofs: the horn as it begins, and the shout of those who charge.
func __foot_calls(camera: Camera3D, piece: Map3DPiece, ride: Map3DPiece.Ride, table: ArtTable, speed: int) -> void:
	var play := ride.foot
	var at := __middle(ride)
	if play.horn and speed > 0:
		play.horn = false
		if __quiet_s <= 0.0:
			__quiet_s = LookTables.number("map3d_charge_horn_gap_s")
			Map3DUnitSound.play_once(camera, piece.build.node, table.of(HORN) as AudioStream, LookTables.number("map3d_charge_horn_db"), "HornSound", at)
	if play.roar:
		play.roar = false
		if speed > 0:
			Map3DUnitSound.play_once(camera, piece.build.node, table.of(ROAR) as AudioStream, LookTables.number("map3d_charge_roar_db"), "RoarSound", at)


## The loop of `code`, begun when it has none, from under its floor so it eases in; null with no sound.
func __player_for(code: String, piece: Map3DPiece, stream: AudioStream) -> AudioStreamPlayer3D:
	if is_instance_valid(__hoofs.get(code)):
		return __hoofs[code]
	if stream == null:
		return null
	var player := Map3DUnitSound.player_of("ChargeSound", stream)
	player.volume_db = -40.0
	piece.build.node.add_child(player)  # no owner: never saved
	player.get_viewport().audio_listener_enable_3d = true
	player.play(Map3DMarchLag.unit(code + "|hoofs") * stream.get_length())
	__hoofs[code] = player
	return player


func __stop(code: String) -> void:
	if is_instance_valid(__hoofs[code]):
		__hoofs[code].queue_free()
	__hoofs.erase(code)


## The middle of the riders as they are drawn.
static func __middle(ride: Map3DPiece.Ride) -> Vector3:
	var sum := Vector3.ZERO
	for rider in ride.riders:
		sum += rider.man.build.node.global_position
	return sum / maxf(ride.riders.size(), 1.0)
