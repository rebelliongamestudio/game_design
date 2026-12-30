class_name Map3DHudEnemyCamps
extends Map3DHudPiece
## The plates of the enemy's supply on the 3D map's HUD, while it shows the armies: one on each camp over the border that
## the crown knows of, and a label on each known road with the age of the news (Map3DEnemyRoads tells it of both). A click
## on a camp's plate opens the camp's card. How they look: EnemySupplyPlate.

const PLATE: EnemySupplyPlate = preload("res://scenes/hud/enemy_supply_plate.tres")

## The host each camp feeds -> its place, world XZ.
var __camps: Dictionary[String, Vector2] = {}
## Where each stands on its road, world XZ.
var __roads: Array[EnemySupplyPlate.RoadLabel] = []


func set_known(camps: Dictionary[String, Vector2], roads: Array[EnemySupplyPlate.RoadLabel]) -> void:
	__camps = camps
	__roads = roads
	queue_redraw()


## The camps' plates on the screen now (EnemySupplyPlate.boxes).
func plates() -> Dictionary[String, Rect2]:
	var on_screen: Dictionary[String, Vector2] = {}
	if not bound() or not src.mode.military:
		return {}
	for host in __camps:
		var place: Variant = on_ground(__camps[host])
		if place != null:
			on_screen[host] = place
	return PLATE.boxes(on_screen, Rect2(Vector2.ZERO, cam.view_size))


## The host whose camp's plate is at `pos`, "" for none.
func host_at(pos: Vector2) -> String:
	var shown := plates()
	for host in shown:
		if shown[host].has_point(pos):
			return host
	return ""


## Whether a road's label is at `pos`.
func is_on_road_label(pos: Vector2) -> bool:
	return PLATE.is_on_label(pos, plates(), __labels())


func _draw() -> void:
	if bound() and src.mode.military:
		PLATE.draw(self, plates(), __labels())


## The roads' labels on the screen now.
func __labels() -> Array[EnemySupplyPlate.RoadLabel]:
	var labels: Array[EnemySupplyPlate.RoadLabel] = []
	if not bound() or not src.mode.military:
		return labels
	for road in __roads:
		var at: Variant = on_ground(road.at)
		if at != null:
			labels.append(EnemySupplyPlate.RoadLabel.new(at, road.age))
	return labels
