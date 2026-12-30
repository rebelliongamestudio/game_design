extends GutTest
## What horse on their battle's ride sound like (Map3DChargeSound).


func _ride() -> Map3DPiece.Ride:
	var ride := Map3DPiece.Ride.new()
	for i in 2:
		var rider := Map3DPiece.Rider.new()
		rider.sets_off = 1.0 + i
		rider.home = 9.0 + i
		ride.riders.append(rider)
	ride.first_blow = 4.0
	ride.inside = Vector2(4.0, 6.0)
	return ride


func test_the_hoofs_swell_to_the_blow_and_sink_on_the_way_home() -> void:
	var ride := _ride()
	var heard: Array[float] = []
	for t: float in [0.5, 1.0, 2.5, 4.0, 5.0, 8.0, 10.0]:
		ride.t = t
		heard.append(Map3DChargeSound.swell_db(ride, -12.0))
	assert_eq(heard, [Map3DUnitSound.SILENT_DB, -12.0, -6.0, 0.0, 0.0, -6.0, Map3DUnitSound.SILENT_DB] as Array[float])


func test_the_herd_loops_and_the_others_sound_once() -> void:
	var table := GameArt.table(GameArt.CHARGE_SOUNDS)
	assert_eq((table.of(Map3DChargeSound.GALLOP) as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_not_null(table.of(Map3DChargeSound.ROAR) as AudioStreamRandomizer)
	assert_eq((Map3DUnitSound.impact_sound_of("TRAMPLE") as AudioStreamRandomizer).streams_count, 4)
