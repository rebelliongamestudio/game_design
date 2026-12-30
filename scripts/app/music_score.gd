class_name MusicScore
extends Node
## The game's music, from the launch to the exit: it stands above the screens, so a change of
## screen never starts a piece again. Each frame the first row of music_cues.csv that holds
## says which cue is heard; its pieces (music_pieces.csv) play by turns with silence between, or its one
## piece without an end.
## Another cue fades in over the one that goes, and a cue that comes back goes on from where it
## was left. It reads the game and changes nothing in it.

var __host: GameShell
var __cue: MusicCue            ## what is heard, null before the first
var __piece: MusicPiece        ## the piece that plays, or that played last
var __player: AudioStreamPlayer  ## null in the silence between two pieces
var __silence := 0.0           ## seconds left of it
var __over := 0.0              ## seconds the cue's row has not held
var __turns: Dictionary[String, int] = {}      ## cue -> its next piece
var __left_at: Dictionary[String, float] = {}  ## cue -> the second its piece was left at
var __played_out := false      ## whether a cue that plays one piece once has begun it
var __on := true


func _init(host: GameShell) -> void:
	__host = host
	name = "MusicScore"


func _process(delta: float) -> void:
	var due := __due()
	if due == __cue:
		__over = 0.0
	elif __gives_way_to(due, delta):
		__turn_to(due)
	if __player == null:
		if __on:
			__silence -= delta
		if __silence <= 0.0 and not __played_out:
			__play_next()


## The music switched on or off (the menus' Music row): off, every piece stops where it is.
func switch(on: bool) -> void:
	__on = on
	for one: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", false, false):
		one.stream_paused = not on


## The code of the cue that is heard, "" before the first.
func cue() -> String:
	return __cue.code if __cue != null else ""


## What plays the piece that is heard, null in the silence between two.
func player() -> AudioStreamPlayer:
	return __player


## The first cue whose row holds. The last row always does (test_music_score.gd).
func __due() -> MusicCue:
	for one: MusicCue in LookTables.all().music_cues:
		if __holds(one):
			return one
	return __cue


func __holds(one: MusicCue) -> bool:
	match one.when:
		MusicCue.ALWAYS:
			return true
		MusicCue.ON_TITLE:
			return __host.state == GameShell.State.MENU
	var game := __host.session.kernel.state
	if game == null or __host.state == GameShell.State.MENU:
		return false
	match one.when:
		MusicCue.ON_RESULT:
			return __host.battles.told_end() in one.of_which
		MusicCue.ON_DECISION:
			return __host.battles.asked_kind() in one.of_which
		MusicCue.ON_EVENT:
			return __event_told() in one.of_which
		MusicCue.ON_ANSWERED:
			var told := __event_told()
			return told in one.of_which and __host.session.kernel.court.has_heard(told)
		MusicCue.ON_CARD:
			return __host.cards.stands() and __host.cards.card().code() in one.of_which
		MusicCue.ON_TALK:
			return __beat() != null and not __beat() is OpeningNarration.Page
		MusicCue.ON_BATTLE:
			return __host.session.kernel.battles.crown_is_fighting()
		MusicCue.ON_HAZARD:
			return one.of_which.any(func(id: String) -> bool: return __host.session.kernel.realm.is_hazard_active(id))
		MusicCue.ON_SEASON:
			var time := __host.session.kernel.time
			var season := time.season().to_lower()
			return season in one.of_which or "%s_%d" % [season, time.year()] in one.of_which
		MusicCue.ON_YEAR:
			return str(__host.session.kernel.time.year()) in one.of_which
		MusicCue.ON_HEARD:
			return one.of_which.any(func(id: String) -> bool: return __host.session.kernel.court.has_heard(id))
	return false


## What is told on the conversation stage, null off it or between two beats.
func __beat() -> ConversationBeats.Beat:
	var stage := __host.current_screen as ConversationScene
	return stage.current_beat() if stage != null else null


## The event whose scene is on the stage, answered or not, "" for none.
func __event_told() -> String:
	var told := __beat() as ConversationBeats.OfEvent
	return told.event.event_id if told != null else ""


## Whether the cue that is heard makes way for `due`: at once for one before it in the table
## or one its row gives way to, else when it has been played out, with the silence after it, or has
## lingered.
func __gives_way_to(due: MusicCue, delta: float) -> bool:
	if __cue == null or due.rank < __cue.rank or due.code in __cue.gives_way_to:
		return true
	if __cue.plays_out:
		return __played_out and __player == null and __silence <= 0.0
	__over += delta
	return __over >= __cue.linger_s


func __turn_to(due: MusicCue) -> void:
	var gone := __cue
	__cue = due
	__over = 0.0
	__played_out = false
	if due.when == MusicCue.ON_TITLE:   # another reign hears it all from the start
		__turns.clear()
		__left_at.clear()
	__silence = 0.0
	if __player == null:
		return
	var next := due.pieces[__turn_of(due)] if not due.pieces.is_empty() else null
	if next != null and next.file == __piece.file:   # both play it: it goes on
		__piece = next
		return
	if not gone.plays_out and due.when != MusicCue.ON_TITLE:
		__left_at[gone.code] = __player.get_playback_position()
	__fade_away(__player, gone.fade_out_s if due.hush_s < 0.0 else due.hush_s)
	__player = null


func __turn_of(one: MusicCue) -> int:
	return int(__turns.get(one.code, 0)) % one.pieces.size()


func __play_next() -> void:
	if __cue.pieces.is_empty():
		return
	__piece = __cue.pieces[__turn_of(__cue)]
	var from: float = __left_at.get(__cue.code, 0.0)
	__left_at.erase(__cue.code)
	__played_out = __cue.plays_out
	var stream := __stream(__piece)
	if stream == null:   # a missing file is a silence as long as its gap, not an error each frame
		__silence = maxf(__piece.gap_s, 1.0)
		__turns[__cue.code] = __turn_of(__cue) + 1
		return
	__player = AudioStreamPlayer.new()
	__player.stream = stream
	__player.volume_linear = 0.0
	add_child(__player)
	__player.finished.connect(__on_finished.bind(__player))
	__player.play(from)
	__player.stream_paused = not __on
	__player.create_tween().tween_property(__player, "volume_linear", db_to_linear(__piece.volume_db), __cue.fade_in_s)


func __on_finished(which: AudioStreamPlayer) -> void:
	which.queue_free()
	if which != __player:
		return
	__player = null
	__silence = __piece.gap_s
	__turns[__cue.code] = __turn_of(__cue) + 1


func __fade_away(which: AudioStreamPlayer, seconds: float) -> void:
	var fade := which.create_tween()
	fade.tween_property(which, "volume_linear", 0.0, seconds)
	fade.tween_callback(which.queue_free)


## A piece by its import, or from the file itself where nothing is imported yet (a fresh checkout,
## a headless run), looped as its row says. Null for a file that is not there.
static func __stream(piece: MusicPiece) -> AudioStream:
	var stream: AudioStream = null
	if ResourceLoader.exists(piece.file):
		stream = load(piece.file) as AudioStream
	elif not FileAccess.file_exists(piece.file):
		return null
	elif piece.file.get_extension() == "ogg":
		stream = AudioStreamOggVorbis.load_from_file(piece.file)
	else:
		stream = AudioStreamMP3.load_from_file(piece.file)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = piece.loops
		(stream as AudioStreamOggVorbis).loop_offset = piece.loop_from_s
	return stream
