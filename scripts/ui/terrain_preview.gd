class_name TerrainPreview
extends Control
## The card's map window: the terrain mesh and the shores, scaled so
## `span` native px cover the rect (cover fit) and
## centred on the place. Reads session.kernel.data only.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

var mesh: ArrayMesh
var span: Vector2 = MapDetailPanel.PREVIEW_SPAN
var _center := Vector2.ZERO
## The ground on its way, begun with the screen, so that the first card opened need not wait for it; null for none.
var __ahead: FrameJob

func _enter_tree() -> void:
	session = Session.of(self)
	if __ahead == null and session != null and FrameShare.shares(session.frame_share):
		__ahead = TerrainPaint.made_ahead(session.kernel.data)
		if __ahead != null:
			FrameShare.soon(session.frame_share, __ahead)


func _init() -> void:
	# a scene's properties are set before its script: fill only defaults
	if not clip_contents:
		clip_contents = true
	if mouse_filter == Control.MOUSE_FILTER_STOP:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_place(center: Vector2) -> void:
	if __ahead != null:
		__ahead.finish()   # nothing to do once it stands
		__ahead = null
	mesh = TerrainPaint.shared_mesh(session.kernel.data)
	_center = center
	visible = mesh != null
	queue_redraw()

func _draw() -> void:
	if mesh == null:
		return
	var k := maxf(size.x / span.x, size.y / span.y)
	var origin := size / 2.0 - _center * k
	draw_rect(Rect2(Vector2.ZERO, size),
		TerrainPaint.palette_color("sea_deep", TerrainPaint.FALLBACK))
	draw_mesh(mesh, null, Transform2D(0.0, Vector2(k, k), 0.0, origin))
	var coast := TerrainPaint.palette_color("coast_line", TerrainPaint.FALLBACK)
	var coast_width: float = LookTables.number("map_coast_width")
	var frame := Rect2(Vector2.ZERO, size).grow(4.0)
	for row: Dictionary in session.kernel.data.coasts:
		var b: Rect2 = row["bbox"]
		if not frame.intersects(Rect2(origin + b.position * k, b.size * k)):
			continue
		var loop: PackedVector2Array = row["polyline"]
		var pts := PackedVector2Array()
		pts.resize(loop.size() + 1)
		for i in loop.size():
			pts[i] = origin + loop[i] * k
		pts[loop.size()] = pts[0]
		draw_polyline(pts, coast, coast_width, true)
