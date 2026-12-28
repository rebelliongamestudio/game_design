extends SceneTree
## Look check of the INSTALLED spearman (scenes/models/units/spearman.tscn) in a real Godot window, under
## the map's own environment and sun, dressed in a realm's dye by Map3DUnitDress as a piece on the map is.
## Never --headless (no 3D is rendered there):
##
##   Godot --path . --resolution 1920x1080 -s tools/units3d/spearman/review.gd -- --out DIR [--only NAME[,NAME…]]
##
## Writes DIR/<NAME>.png for each row of SHOTS: a row of figures, each held at one share of one clip.
## `beside_*` stand him by the installed infantryman at the same scale in two realms' colours (wool, steel
## and mail against a figure already judged); `close_*` are the arms, the shoulders and the hem, and
## `close_dye_*` the realm's dye from the neck to the belt in two realms (collar, armholes, belt). The
## figures stand at the size the map draws them (DRAWN) and are pulled towards the camera as a piece is
## (Map3DFigureFront): the dye is an overlay pulled with its figure, and over a figure left where it stands
## the overlay of his far side and of the coat's lining would be drawn over the near side, as dark patches.

const Stage := preload("res://tools/units3d/helpers/review_stage.gd")

const DRAWN := 25.84  ## world metres to a model metre on the map (army_art.csv `size` 0.947); cameras and gaps are in model metres
const FRONT := 125.0  ## degrees: three-quarter on (the installed figures face -Z)
const BACK := -55.0
const SIDE := 90.0
## A camera: where it stands, what it looks at, its field of view.
const ROW := [Vector3(0, 2.0, 10.5), Vector3(0, 1.15, 0), 30.0]
const WIDE := [Vector3(0, 2.0, 14.0), Vector3(0, 1.0, 0), 30.0]
const TALL := [Vector3(0, 2.2, 12.5), Vector3(0, 1.5, 0), 30.0]
const CLOSE := [Vector3(0, 1.5, 5.6), Vector3(0, 1.2, 0), 30.0]
const HEM := [Vector3(0, 0.9, 4.4), Vector3(0, 0.6, 0), 30.0]
const DYE := [Vector3(0, 1.5, 3.3), Vector3(0, 1.25, 0), 30.0]

## name: [figures, yaw, metres between the figures, camera]; a figure is [model, realm slot, clip, share].
const SHOTS := {
	"beside_front": [[["infantry", "player_realm", "GARRISON", 0.0], ["spearman", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["spearman", "raider_realm", "STANDBY", 0.0]],
		FRONT, 2.6, ROW],
	"beside_back": [[["infantry", "player_realm", "GARRISON", 0.0], ["spearman", "player_realm", "GARRISON", 0.0], ["infantry", "raider_realm", "STANDBY", 0.0], ["spearman", "raider_realm", "STANDBY", 0.0]],
		BACK, 2.6, ROW],
	"stands_front": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "player_realm", "STANDBY", 0.0], ["spearman", "player_realm", "DEFEND", 0.0], ["spearman", "player_realm", "TURTLE", 0.0]],
		FRONT, 2.6, ROW],
	"stands_back": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "player_realm", "STANDBY", 0.0], ["spearman", "player_realm", "DEFEND", 0.0], ["spearman", "player_realm", "TURTLE", 0.0]],
		BACK, 2.6, ROW],
	"march_front": [[["spearman", "player_realm", "MARCH", 0.0], ["spearman", "player_realm", "MARCH", 0.25], ["spearman", "player_realm", "MARCH", 0.5], ["spearman", "player_realm", "MARCH", 0.75]],
		FRONT, 2.4, ROW],
	"march_side": [[["spearman", "player_realm", "MARCH", 0.0], ["spearman", "player_realm", "MARCH", 0.25], ["spearman", "player_realm", "MARCH", 0.5], ["spearman", "player_realm", "MARCH", 0.75]],
		SIDE, 2.4, ROW],
	"attack": [[["spearman", "player_realm", "ATTACK", 0.15], ["spearman", "player_realm", "ATTACK", 0.3], ["spearman", "player_realm", "ATTACK", 0.4242], ["spearman", "player_realm", "ATTACK", 0.7]],
		SIDE, 3.4, WIDE],
	"attack_2": [[["spearman", "player_realm", "ATTACK_2", 0.15], ["spearman", "player_realm", "ATTACK_2", 0.3], ["spearman", "player_realm", "ATTACK_2", 0.4242], ["spearman", "player_realm", "ATTACK_2", 0.7]],
		SIDE, 3.4, WIDE],
	"duel": [[["spearman", "player_realm", "BLOCK", 0.5135], ["spearman", "player_realm", "BLOCK_2", 0.3774], ["spearman", "player_realm", "HIT", 0.1379], ["spearman", "player_realm", "HIT_2", 0.0952]],
		FRONT, 2.6, ROW],
	"falls": [[["spearman", "player_realm", "DEATH", 0.35], ["spearman", "player_realm", "DEATH", 1.0], ["spearman", "player_realm", "DEATH_2", 0.35], ["spearman", "player_realm", "DEATH_2", 1.0]],
		FRONT, 3.4, WIDE],
	"cheer": [[["spearman", "player_realm", "CHEER", 0.2], ["spearman", "player_realm", "CHEER", 0.4], ["spearman", "player_realm", "CHEER", 0.6], ["spearman", "player_realm", "CHEER", 0.8]],
		FRONT, 2.6, TALL],
	"waiting": [[["spearman", "player_realm", "WALK", 0.25], ["spearman", "player_realm", "BRACE", 0.0], ["spearman", "player_realm", "WALL_HIT", 0.2], ["spearman", "player_realm", "KNEEL", 0.6]],
		FRONT, 2.6, ROW],
	"turn": [[["spearman", "player_realm", "PIVOT_LEFT", 0.0], ["spearman", "player_realm", "PIVOT_LEFT", 0.35], ["spearman", "player_realm", "PIVOT_RIGHT", 0.65], ["spearman", "player_realm", "PIVOT_RIGHT", 1.0]],
		FRONT, 2.6, ROW],
	"close_rest_front": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "raider_realm", "STANDBY", 0.0]],
		FRONT, 2.2, CLOSE],
	"close_rest_back": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "raider_realm", "STANDBY", 0.0]],
		BACK, 2.2, CLOSE],
	"close_wall_front": [[["spearman", "player_realm", "DEFEND", 0.0], ["spearman", "raider_realm", "MARCH", 0.25]],
		FRONT, 2.2, CLOSE],
	"close_wall_back": [[["spearman", "player_realm", "DEFEND", 0.0], ["spearman", "raider_realm", "MARCH", 0.25]],
		BACK, 2.2, CLOSE],
	"close_thrust_side": [[["spearman", "player_realm", "ATTACK", 0.4242], ["spearman", "raider_realm", "ATTACK_2", 0.4242]],
		SIDE, 2.6, CLOSE],
	"close_hem_front": [[["spearman", "player_realm", "MARCH", 0.0], ["spearman", "player_realm", "MARCH", 0.5], ["spearman", "raider_realm", "DEFEND", 0.0]],
		FRONT, 1.6, HEM],
	"close_dye_front": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "neighbor_realm", "CHEER", 0.5]],
		FRONT, 1.3, DYE],
	"close_dye_back": [[["spearman", "player_realm", "GARRISON", 0.0], ["spearman", "neighbor_realm", "CHEER", 0.5]],
		BACK, 1.3, DYE],
	"close_dye_side": [[["spearman", "player_realm", "CHEER", 0.5], ["spearman", "neighbor_realm", "GARRISON", 0.0]],
		SIDE, 1.3, DYE],
	"close_hem_back": [[["spearman", "player_realm", "MARCH", 0.0], ["spearman", "player_realm", "MARCH", 0.5], ["spearman", "raider_realm", "DEFEND", 0.0]],
		BACK, 1.6, HEM],
}


func _initialize() -> void:
	_run.call_deferred()


## The rows this check draws; another figure's check (tools/units3d/axemen/review.gd) extends this script and
## names its own.
func shots() -> Dictionary:
	return SHOTS


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[args.find("--out") + 1]
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var cam := Stage.stage(world, 30.0 * DRAWN, 80.0 * DRAWN)
	var repo := DataRepository.load_all("res://data")
	var tints := GameArt.table(GameArt.UNIT_REALM_TINT)
	var models := GameArt.table(GameArt.ARMY_MODELS)
	var rows := shots()
	for name: String in rows:
		if not only.is_empty() and not only.has(name):
			continue
		var shot: Array = rows[name]
		var row := Node3D.new()
		row.scale = Vector3.ONE * DRAWN
		world.add_child(row)
		var figures: Array = shot[0]
		for i in figures.size():
			var fig := (models.of(String(figures[i][0])) as PackedScene).instantiate() as Node3D
			fig.position.x = (i - 0.5 * (figures.size() - 1)) * float(shot[2])
			fig.rotation.y = deg_to_rad(float(shot[1]))
			row.add_child(fig)
			var b := Map3DPieceBuild.new()
			b.figs = [fig]
			b.model = String(figures[i][0])
			Map3DUnitDress.dress(repo, Map3DPiece.new(b), repo.resolve_realm(String(figures[i][1])), tints)
			Map3DFigureFront.apply(fig)
		await process_frame  # an AnimationPlayer resolves its root only once in the tree
		for i in figures.size():
			Stage.pose(row.get_child(i) as Node3D, String(figures[i][2]), float(figures[i][3]))
		var view: Array = shot[3]
		cam.fov = float(view[2])
		cam.position = (view[0] as Vector3) * DRAWN
		cam.look_at((view[1] as Vector3) * DRAWN)
		await Stage.shoot(self, "%s/%s.png" % [out, name])
		row.queue_free()
		await process_frame
	quit()
