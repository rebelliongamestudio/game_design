extends "res://tools/screens/snapshot_screen.gd"
## Films a real battle of infantry against infantry with the tactics named: the screen, the map and the sounds are the
## game's own; this only names both units' tactics, answers the decisions the day waits on as a reign with nobody giving
## orders would (BattleStage.answer_pending) and keeps the clock running. Run with --write-movie for the sound; the
## window must stay in sight while it runs, or frames are repeated.
##
##   Godot --path . --fixed-fps 30 --write-movie /tmp/clash.avi res://scenes/tools/map3d/foot_battle_film.tscn \
##     -- --screen root --battle-case field --battle-arm foot --battle-men 1200,1200 --speed 1 --zoom3d 350 \
##     --resolution 1920x1080 --weather clear --hour 10 --foot-tactics advance,turtle [--foot-seconds 60]
##
## --foot-tactics OURS,THEIRS: tactic codes (advance, guard_flanks, turtle). --foot-seconds: how long the film runs on
## from the morning the two go at each other. It prints the movie frame of that morning.
## --foot-hold: both sides' morale is held up, so that neither breaks before the film is over.

var __tactics := PackedStringArray()
var __seconds := 60.0
var __met := -1  ## the frame the two first go at each other
var __hold := false
var __over := false
const HELD_MORALE := 80


func _ready() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		match args[i]:
			"--foot-tactics": __tactics = args[i + 1].split(",")
			"--foot-seconds": __seconds = float(args[i + 1])
	__hold = args.has("--foot-hold")
	_shot_frame = 1 << 30  # the film ends the run


func _process(delta: float) -> void:
	super(delta)
	if _root == null or _battle_own == "" or __tactics.size() != 2:
		return
	var battle := Battle.of(session.kernel.state, _battle_own)
	if battle != null:
		__name_tactics(battle)
		if __hold:
			__hold_morale(battle)
	var pending: Dictionary = session.kernel.query(&"pending_decision")
	if not pending.is_empty():
		BattleStage.answer_pending(session)
		if session.kernel.query(&"pending_decision").is_empty():
			_root.battles.encounter.hide()  # the windows hide themselves only for an answer clicked in them
			_root.battles.panel.hide()
		return
	if session.clock.speed == 0 and _root.reports.pending.is_empty():
		_start_clock()
	if __met < 0 and battle != null and not session.kernel.battles.clashing_foot(battle.id).is_empty():
		__met = Engine.get_process_frames()
		print("foot film: they go at each other from movie frame %d, clock day %d" % [__met, session.kernel.state.absolute_day()])
	if __met >= 0 and battle == null and not __over:
		__over = true
		print("foot film: the battle is over at movie frame %d, clock day %d" % [Engine.get_process_frames(), session.kernel.state.absolute_day()])
	if __met >= 0 and Engine.get_process_frames() - __met > __seconds * 30.0:
		print("foot film: done at movie frame %d" % Engine.get_process_frames())
		Map3DWorldCache.clear()
		get_tree().quit()


func __name_tactics(battle: Battle) -> void:
	if battle.conduct.tactics == null:  # not asked yet: writing now would take the question away
		return
	var mine := _battle_own
	var side := Battle.side_of(battle, mine)
	var foes: Array = battle.side("def" if side == "att" else "att").units
	var named := {mine: __tactics[0]}
	for foe: String in foes:
		named[foe] = __tactics[1]
	if named.keys().all(func(code: String) -> bool: return battle.conduct.tactics.get(code, "") == named[code]):
		return
	var id := battle.id
	session.fixture(func(st: GameState) -> void:
		var to_write := Battle.edit_of(st, id)
		for code: String in named:
			to_write.conduct.tactics[code] = named[code])


func __hold_morale(battle: Battle) -> void:
	var units: Array = battle.att.units + battle.def.units
	if units.all(func(code: String) -> bool: return Units.record(session.kernel.state, code).morale >= HELD_MORALE):
		return
	session.fixture(func(st: GameState) -> void:
		for code: String in units:
			var unit := Regiment.edit_of(st, code)
			unit.morale = maxi(unit.morale, HELD_MORALE))
