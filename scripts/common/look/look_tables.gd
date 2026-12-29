class_name LookTables
extends RefCounted
## The tables more than one screen or view draws by and no rule of the kernel reads: colours, letters,
## poses, figures, graphics tiers. They are the same for every campaign and never written in play, so
## they are read once, on first use, and asked for here (`LookTables.all()`), not handed about. What
## the 3D map alone draws by is Map3DTables; its numbers stand here with those of the other screens.
## A test may change a number of `numbers`: each test begins with the suite's (tests/pre_run.gd). One that
## changes another table calls `forget` after it.

## Where the event pictures are, each once and named after its id (event_art.csv `art_id`).
const EVENT_PICTURES := "res://assets/2D/events/illustrations/"

## data/screens/ui/political_palette.csv: key -> "#rrggbb". Realm slots, other_N for the
## unbound kingdoms, and the named line colours (MapPalette). The render is
## terrain only; the game paints every political colour from this table.
var palette: Dictionary[String, String] = {}
## data/screens/ui/music_cues.csv, in its order, each with its pieces (music_pieces.csv): the score.
var music_cues: Array[MusicCue] = []
## data/screens/ui/interface_sounds.csv: kind -> what is heard when the player touches it.
var interface_sounds: Dictionary[String, InterfaceSound] = {}
## data/screens/ui/chart_palette.csv: key -> "#rrggbb" for the dashboard's charts
## (cat_1.. in fixed order, sequential, track); validated CVD-safe.
var chart_palette: Dictionary[String, String] = {}
## data/screens/ui/ui_table_palette.csv: key -> "#rrggbb[aa]" for the WAR TABLE chrome
## (paper ink, brass, wax, the tally board, the table's light).
var ui_table_palette: Dictionary[String, String] = {}
## data/screens/ui/goods_palette.csv: a good's first tag -> the colour its province wears
## in the ECONOMY view.
var goods_palette: Dictionary[String, String] = {}
## data/screens/ui/terrain_palette.csv: key -> "#rrggbb" for the terrain the game draws
## itself (TerrainPaint): land tints per biome, sea, lake, and line colours.
var terrain_palette: Dictionary[String, String] = {}
## data/screens/war_room/war_palette.csv: key -> its colour in the WAR ROOM.
var war_palette: Dictionary[String, Color] = {}
## By role; the faces themselves are assets/fonts/roles/<role>.tres.
var ui_fonts: Dictionary[String, FontRole] = {}
## The title's entrance after the black of launch, in its table's order (MainMenu._enter).
var title_entrance: Array[EntranceStep] = []
## The talk sheet's poses by code (data/screens/ui/talk_poses.csv), the pose a beat's change
## of opinion shows (talk_pose_bands.csv, in order) and the traits that turn one pose into
## another (talk_pose_traits.csv, in order). TalkPose reads them.
var talk_poses: Dictionary[String, PoseRule] = {}
var talk_pose_bands: Array[PoseBand] = []
var talk_pose_traits: Array[PoseTrait] = []
## data/story/event_presenters.csv: an event id or an event category -> the council
## seat whose holder brings that event before the crown
## (every event waits on the table as a minister's matter); an id wins.
var event_presenters: Dictionary[String, String] = {}
## The same file's `person`: an event id -> the character who is there and brings it himself.
var event_tellers: Dictionary[String, String] = {}
## data/story/event_art.csv: an event -> the id of its picture, which several may share. The
## columns that only the drawing and installing of a picture read are not kept.
var event_art: Dictionary[String, String] = {}
## By tier: low, medium, high, ultra (Map3DQuality).
var graphics_quality: Dictionary[String, GraphicsTier] = {}
## An arm's piece, or a figure of its own (Map3DFormation.figure_of), -> its art (figure_art).
var army_art: Dictionary[String, FigureArt] = {}
## By the courier's kind (courier_figure); a kind with no row has no rider.
var courier_art: Dictionary[String, FigureArt] = {}
## tactic -> Array[BlockPlace], in the order of their slots (places_of).
var tactic_places: Dictionary[String, Array] = {}

static var __all: LookTables = null
## The balance.csv of every folder under data/screens/: key -> value, read with the tables. Ask by
## `number`. Beside the tables, not in them: the views ask for hundreds a frame, and by way of `all`
## each would cost half as much again.
static var numbers: Dictionary[String, float] = {}


## Read whole before anybody is handed them. The first to ask reads and keeps them, with no lock, so that is
## the main thread: before it sends out a background thread (FrameLabour) that asks for them, it asks itself.
static func all() -> LookTables:
	if __all == null:
		assert(OS.get_thread_caller_id() == OS.get_main_thread_id(), "the tables are first asked for on another thread")
		var made := LookTables.new()
		var whole := made.__read()
		var read := DataCsv.load_balance("res://data", DataCsv.table_folders("res://data").filter(
			func(folder: String) -> bool: return folder.begins_with("screens/")))
		assert(whole and not read.is_empty(), DataRepository.last_error)
		numbers = Dictionary(read, TYPE_STRING, &"", null, TYPE_FLOAT, &"", null)
		__all = made
	return __all


## A number the screens draw by. The rules' are DataRepository.bal's.
static func number(key: String) -> float:
	if not numbers.has(key):
		all()   # nobody has asked for the tables yet
		assert(numbers.has(key), "no balance.csv under data/screens/ has the key: " + key)
	return numbers[key]


## Reads them again on the next use.
static func forget() -> void:
	__all = null
	numbers = {}


## How the figure of `model` is drawn, a blank one for a model the table lacks.
func figure_art(model: String) -> FigureArt:
	var art: FigureArt = army_art.get(model)
	return art if art != null else FigureArt.new()


## How a courier of `kind` is drawn, as figure_art.
func courier_figure(kind: String) -> FigureArt:
	var art: FigureArt = courier_art.get(kind)
	return art if art != null else FigureArt.new()


## The file of the picture `event_id` shows, "" while it has none or its picture is not drawn yet.
func event_picture(event_id: String) -> String:
	var path := EVENT_PICTURES + String(event_art.get(event_id, "")) + ".png"
	return path if ResourceLoader.exists(path) else ""


## The places of `tactic`'s block, none for one the table lacks.
func places_of(tactic: String) -> Array[BlockPlace]:
	var none: Array[BlockPlace] = []
	return tactic_places.get(tactic, none)


func __read() -> bool:
	return __colours("political_palette", palette) \
		and __colours("chart_palette", chart_palette) \
		and __colours("ui_table_palette", ui_table_palette) \
		and __colours("terrain_palette", terrain_palette) \
		and __lines("goods_palette", func(line: CsvLine) -> void:
			goods_palette[line.text("tag")] = line.text("color")) \
		and __lines("war_palette", func(line: CsvLine) -> void:
			war_palette[line.text("key")] = Color(line.text("color"))) \
		and __lines("ui_fonts", func(line: CsvLine) -> void:
			ui_fonts[line.text("role")] = FontRole.of(line)) \
		and __lines("title_entrance", func(line: CsvLine) -> void:
			title_entrance.append(EntranceStep.of(line))) \
		and __lines("music_cues", func(line: CsvLine) -> void:
			var cue := MusicCue.of(line)
			cue.rank = music_cues.size()
			music_cues.append(cue)) \
		and __lines("music_pieces", func(line: CsvLine) -> void:
			for cue: MusicCue in music_cues:
				if cue.code == line.text("cue"):
					cue.pieces.append(MusicPiece.of(line))) \
		and __lines("interface_sounds", func(line: CsvLine) -> void:
			var one := InterfaceSound.of(line)
			interface_sounds[one.kind] = one) \
		and __lines("talk_poses", func(line: CsvLine) -> void:
			var one := PoseRule.of(line)
			talk_poses[one.pose] = one) \
		and __lines("talk_pose_bands", func(line: CsvLine) -> void:
			talk_pose_bands.append(PoseBand.of(line))) \
		and __lines("talk_pose_traits", func(line: CsvLine) -> void:
			talk_pose_traits.append(PoseTrait.of(line))) \
		and __lines("event_presenters", func(line: CsvLine) -> void:
			event_presenters[line.text("key")] = line.text("seat")
			if line.text("person") != "":
				event_tellers[line.text("key")] = line.text("person")) \
		and __lines("event_art", func(line: CsvLine) -> void:
			event_art[line.text("event_id")] = line.text("art_id")) \
		and __lines("graphics_quality", func(line: CsvLine) -> void:
			graphics_quality[line.text("tier")] = GraphicsTier.of(line)) \
		and __lines("army_art", func(line: CsvLine) -> void:
			var art := FigureArt.of(line)
			army_art[art.piece] = art) \
		and __lines("courier_art", func(line: CsvLine) -> void:
			var art := FigureArt.of_rider(line)
			courier_art[art.piece] = art) \
		and __lines("tactic_places", func(line: CsvLine) -> void:
			var places := places_of(line.text("tactic"))
			places.append(BlockPlace.of(line))
			tactic_places[line.text("tactic")] = places)


static func __lines(table: String, build: Callable) -> bool:
	return DataCsv.read_lines(DataCsv.table_path("res://data", table), build)


static func __colours(table: String, into: Dictionary[String, String]) -> bool:
	return __lines(table, func(line: CsvLine) -> void: into[line.text("key")] = line.text("color"))
