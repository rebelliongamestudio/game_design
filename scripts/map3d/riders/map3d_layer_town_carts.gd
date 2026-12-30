class_name Map3DLayerTownCarts
extends Node3D
## The carts a town sends to a column that marches past it, the day after the kernel has fed that column
## (TownsOnTheWay.FED): loaded out of the town, beside the column as it goes by, home empty (Map3DTownTrip).
## The kernel only says who was fed, by which town and how much; this derives the rest and saves nothing.
## A town sends one party a day, to the column that got most, however many it fed. They are drawn while the
## regiments are figures. The model: GameArt.COURIER_MODELS and courier_art.csv, `cart`. Never the session.

const KIND := "cart"

## A cart more for each so many units sent, up to so many a party and so many on the map.
@export var units_a_cart := 40
@export var party_max := 3
@export var carts_max := 9
## In the model's metres: from one cart to the next, from the road's middle, and how far before the column
## they stop.
@export var gap_m := 6.5
@export var aside_m := 1.5
@export var short_m := 6.0
## They come into sight where the road is this far, in world metres, from the town's last house or wall.
@export var clear_m := 30.0


## A cart as it is drawn.
class Cart extends Map3DCourierRide.Fading:
	var load: Node3D
	var wheels: Node3D
	var action := ""
	var clip_s := 1.0
	var at := Vector2.ZERO


var ctx: Map3DContext
var cam: Map3DCameraView
var game: Map3DGameView
var units: Map3DLayerUnits
var _trips: Array[Map3DTownTrip] = []
var _carts: Array[Cart] = []  ## made when first needed, then kept
var _drawn := 0  ## how many of them are in use
var _extent := Vector2.ZERO
var _height_m := 0.0  ## the rider's, as the couriers' is taken
var __find := FrameWork.new(FrameWork.For.NOW, __find_step)
var __first := FrameWork.new(FrameWork.For.AHEAD, __first_step)  ## the first cart, dear to make, before one is sent


func bind(p_ctx: Map3DContext, p_cam: Map3DCameraView, p_game: Map3DGameView, p_units: Map3DLayerUnits) -> void:
	ctx = p_ctx
	cam = p_cam
	game = p_game
	units = p_units
	_trips.clear()
	if _carts.is_empty() and FrameShare.shares(ctx.share):
		FrameShare.soon(ctx.share, __first)


## A day has ended: `events` are what it brought, of which the towns that fed a column are drawn through the day
## that begins.
func show_day(events: Array[KernelEvent]) -> void:
	_trips.clear()
	if ctx == null or game.state() == null:
		return
	var sent: Dictionary[String, int] = {}
	var most: Dictionary[String, KernelEvent.ColumnFed] = {}
	for event in events:
		var fed := event as KernelEvent.ColumnFed
		if fed == null:
			continue
		sent[fed.town] = sent.get(fed.town, 0) + fed.units
		if not most.has(fed.town) or fed.units > most[fed.town].units:
			most[fed.town] = fed
	var towns: Array[String] = sent.keys()
	var from := cam.target
	towns.sort_custom(func(a: String, b: String) -> bool: return __town_xz(a).distance_squared_to(from) < __town_xz(b).distance_squared_to(from))
	var left := carts_max
	for town in towns:
		var carts := mini(clampi(ceili(float(sent[town]) / units_a_cart), 1, party_max), left)
		if carts <= 0:
			break
		left -= carts
		_trips.append(Map3DTownTrip.new(town, most[town].regiment, game.time.today(), carts))


## The parties under way, for a tool or a test.
func trips() -> Array[Map3DTownTrip]:
	return _trips


## Per frame: every cart where the day's share has it.
func step() -> void:
	if ctx == null or (_trips.is_empty() and _drawn == 0):
		return
	var used := 0
	if units.shown:
		for trip in _trips:
			var share := game.share_of(trip.day)
			if share >= 1.0:
				continue
			if trip.way.is_empty():
				if units.owes_day(trip.column):
					units.hurry_day(trip.column)
				elif not __find.pending:
					FrameShare.soon(ctx.share, __find)
				continue
			if not trip.goes():
				continue
			for nth in trip.carts:
				__draw(__cart(used), trip, trip.stand(nth, share))
				used += 1
	for i in range(used, _drawn):
		__hide(_carts[i])
	_drawn = used


func __first_step() -> bool:
	__cart(0)
	return true


## The road of the first party that has none yet, to where its column will be; true when all have theirs.
func __find_step() -> bool:
	for trip in _trips:
		if not trip.way.is_empty() or units.owes_day(trip.column):
			continue
		var begins := game.share_of(trip.day)
		var meet := units.place_on_day(trip.column, Map3DTownTrip.meets_at(begins))
		var route := SupplyLines.road_between_px(ctx.repo, trip.town, ctx.to_pack(meet))
		var way := Map3DSupplyLines.world(ctx, route, units.qual.line_step())
		var k := __scale()
		trip.lay(__out_of_town(trip.town, way, meet), begins, short_m * k, gap_m * k, aside_m * k)
		return false
	return true


## `way` from where it leaves the town's houses and walls; two points on `meet` when there is none.
func __out_of_town(town: String, way: PackedVector2Array, meet: Vector2) -> PackedVector2Array:
	var houses: Array = ctx.houses().get(town, [])
	var from := way.size()
	while from > 0 and not __by_a_house(houses, way[from - 1]):
		from -= 1
	var out := way.slice(from)
	return out if out.size() >= 2 else PackedVector2Array([meet, meet])


func __by_a_house(houses: Array, at: Vector2) -> bool:
	for h: Map3DHouse in houses:
		if h.at.distance_squared_to(at) < clear_m * clear_m:
			return true
	return false


func __town_xz(town: String) -> Vector2:
	return ctx.to_world(Burg.px_of(ctx.repo, town))


func __cart(i: int) -> Cart:
	while _carts.size() <= i:
		_carts.append(__made())
	return _carts[i]


func __made() -> Cart:
	var node := Map3DAssetCache.scene(GameArt.path(GameArt.COURIER_MODELS, KIND)).instantiate() as Node3D
	node.visible = false
	add_child(node)  # no owner: never saved into the authored scene
	Map3DFigureFront.apply(node, LookTables.number("map3d_figure_nearest_m"))  # over houses and woods, as its column
	_height_m = maxf(Map3DUnits.model_size(node.get_node("Horse")).y, 0.01)
	_extent = Map3DUnits.stand_extent(node)
	var cart := Cart.new(node, Map3DUnits.find_anim(node))
	cart.load = node.get_node("Load")
	cart.wheels = node.get_node("Wheels")
	return cart


## World metres to the model's metre: a cart stands as high beside the men as a courier does.
func __scale() -> float:
	if _carts.is_empty():
		_carts.append(__made())
	var repo := ctx.repo
	var ref_m := Map3DGeometry.distance_for_bar(repo, ctx.meta, LookTables.number("map3d_zoom_start_scale"), cam.view_size.y)
	return Map3DUnits.scale_for(repo, LookTables.number("map3d_fov_deg"), cam.view_size.y, ref_m, _height_m,
		LookTables.all().courier_figure(KIND).size * LookTables.number("map3d_piece_size"))


func __hide(cart: Cart) -> void:
	cart.node.visible = false
	if cart.anim != null:
		cart.anim.active = false
	cart.action = ""


func __draw(cart: Cart, trip: Map3DTownTrip, stand: Map3DTownTrip.Stand) -> void:
	if stand.alpha <= 0.0:
		__hide(cart)
		return
	var k := __scale()
	var yaw := Map3DUnits.yaw_for(stand.heading, Vector2.ZERO, stand.at)
	var sit := Map3DUnits.seat_at(ctx.repo, ctx.height_at, stand.at, _extent, yaw, k)
	var fresh := not cart.node.visible
	cart.node.visible = true
	cart.node.transform = Transform3D((Basis(Quaternion(Vector3.UP, sit.up)) * Basis(Vector3.UP, yaw)).scaled(Vector3(k, k, k)),
		Vector3(stand.at.x, sit.y - LookTables.number("map3d_unit_sink_m"), stand.at.y))
	Map3DCourierRide.apply(cart, stand.alpha)
	cart.load.visible = stand.loaded
	if not fresh:   # the wheels turn by the ground it covers
		cart.wheels.rotate_object_local(Vector3.RIGHT, -stand.at.distance_to(cart.at) / (k * maxf(cart.wheels.position.y, 0.01)))
	cart.at = stand.at
	__move(cart, stand.goes and game.clock_speed() > 0, trip.speed(LookTables.number("time_day_seconds"), game.clock_speed()), k)


func __move(cart: Cart, goes: bool, speed: float, k: float) -> void:
	if cart.anim == null:
		return
	cart.anim.active = true
	var row := Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.town_cart(goes))
	if cart.action != row.action:
		var clip := Map3DAnimator.clip_named(cart.anim, row.action)
		Map3DAnimator.play(cart.anim, clip, row.blend_s)
		cart.action = row.action
		cart.clip_s = cart.anim.get_animation(clip).length
	cart.anim.speed_scale = Map3DUnitRig.march_rate(ctx.repo, speed, k, cart.clip_s,
		LookTables.all().courier_figure(KIND).stride_m) if goes else 1.0
