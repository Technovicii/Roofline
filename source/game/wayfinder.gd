extends CanvasLayer
var marker: EdgeMarker

class Glyph extends Node2D:
	var pointer := false
	func _draw() -> void:
		if pointer:
			var poly := PackedVector2Array([Vector2(10,0),Vector2(-6,8),Vector2(-6,-8)])
			draw_colored_polygon(poly,Color.WHITE)
			draw_polyline(PackedVector2Array([poly[0],poly[1],poly[2],poly[0]]),Color("415065"),1.8,true)
		else:
			var poly := PackedVector2Array([Vector2(0,-6),Vector2(6,0),Vector2(0,6),Vector2(-6,0),Vector2(0,-6)])
			draw_polyline(poly,Color("415065"),3.0,true)
			draw_polyline(poly,Color.WHITE,1.3,true)

class EdgeMarker extends Control:
	var world_target := Vector3.ZERO
	var engaged := false
	var accent := Color("ffbf77")
	var _arrow: Glyph
	var _diamond: Glyph

	func _ready() -> void:
		_arrow = Glyph.new()
		_arrow.pointer = true
		_diamond = Glyph.new()
		add_child(_arrow)
		add_child(_diamond)
		_arrow.hide()
		_diamond.hide()
		_refresh_processing()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
			_refresh_processing()

	func _refresh_processing() -> void:
		set_process(engaged and is_visible_in_tree())
		if not engaged and _arrow:
			_arrow.hide()
			_diamond.hide()

	func aim(enabled: bool, point: Vector3, color: Color) -> void:
		if accent != color:
			accent = color
			_diamond.modulate = color
			_arrow.modulate = color
		if enabled != engaged:
			engaged = enabled
			_refresh_processing()
		world_target = point

	func _process(_dt: float) -> void:
		# Keep the marker at render cadence without rebuilding its CanvasItem
		# draw commands or allocating new polygons every rendered frame.
		var camera := get_viewport().get_camera_3d()
		var bounds := get_viewport_rect().size
		var safe := Rect2(Vector2(58,122),bounds - Vector2(116,224))
		if camera == null or safe.size.y<=30.0 or safe.size.x<110.0:
			_arrow.hide()
			_diamond.hide()
			return
		var reading := camera.unproject_position(world_target)
		if camera.is_position_behind(world_target) or not safe.has_point(reading):
			var local := camera.get_camera_transform().affine_inverse() * world_target
			var dir := Vector2(local.x,-local.y)
			if dir.length_squared() < 0.0009: dir=Vector2(.8,.3)
			dir=dir.normalized()
			var half := safe.size*.5
			var k := minf(half.x/maxf(.001,absf(dir.x)),half.y/maxf(.001,absf(dir.y)))
			_arrow.position=safe.get_center()+dir*k
			_arrow.rotation=dir.angle()
			_arrow.show()
			_diamond.hide()
			return
		_diamond.position=reading-Vector2(0,14)
		_diamond.show()
		_arrow.hide()

func _ready() -> void:
	layer=3
	marker=EdgeMarker.new()
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(marker)
	marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_target(enabled: bool, point: Vector3, free: bool=false) -> void:
	if is_instance_valid(marker):
		marker.aim(enabled,point,Color("7cf7df") if free else Color("ffd292"))
