extends Control
## Three scales, one map: overview at Tab, a rotating local strip in-game,
## and a small blueprint of the selected run on the cover.
signal pin_requested(index: int)

const AMBER := Color("ffbe71")
const MINT := Color("6ee4d4")
const MILK := Color("eef5ed")
const DARK := Color("081416")
const PITCH := 21.4
var kind := "cover"
var city: Node3D
var route := {}
var runner := Vector3.ZERO
var heading := 0.0
var stage := 0
var collected := {}
var free := false
var selected := -1
var pickups: Array = []
var bridges: Array = []
var highlines: Array = []
var tiles: Array[Vector3] = []
var _tile_tints := PackedColorArray()
var _found_count := -1
var _mid := Vector2.ZERO
var _scale := 1.0
var _angle := 0.0
var _hover := -1

func configure(source: Node3D, course: Dictionary) -> void:
	city = source
	route = course
	pickups = source.get("pickups") if source.get("pickups") is Array else []
	bridges = source.get("bridges") if source.get("bridges") is Array else []
	highlines = source.get("highlines") if source.get("highlines") is Array else []
	if tiles.is_empty() and city.has_method("roof_point") and kind != "cover":
		for z in range(-10, 11):
			for x in range(-10, 11):
				var point: Vector3=city.call("roof_point",x,z)
				tiles.append(point)
				_tile_tints.append(Color("21343d").lerp(Color("40565a"),clampf((point.y+3.4)/9.0,0.0,1.0)))
	queue_redraw()

func set_live(p: Vector3, yaw: float, gate: int, roaming: bool, found: Dictionary, pin: int) -> void:
	var moved := runner.distance_squared_to(p) > .0036 or absf(angle_difference(heading,yaw)) > .0015
	var dirty := moved or stage != gate or free != roaming or selected != pin or _found_count != found.size() or collected != found
	if not dirty: return
	runner = p
	heading = yaw
	_found_count = found.size()
	stage = gate
	free = roaming
	collected = found
	selected = pin
	queue_redraw()

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _pt(p: Vector3) -> Vector2:
	return size * 0.5 + (_flat(p) - _mid).rotated(_angle) * _scale

func _layout() -> void:
	_mid = Vector2.ZERO
	_angle = 0.0
	_scale = minf(size.x, size.y) / (22.0 * PITCH)
	if kind == "cover":
		var span := Rect2(_flat(route.spawn), Vector2.ZERO)
		for pt in route.path:
			span = span.expand(_flat(pt))
		_mid = span.get_center()
		_scale = minf((size.x - 14.0) / maxf(span.size.x, PITCH), (size.y - 14.0) / maxf(span.size.y, PITCH))
	elif kind == "radar":
		_mid = _flat(runner)
		_angle = heading
		_scale = size.x / (PITCH * 5.25)

func _gui_input(event: InputEvent) -> void:
	if kind != "atlas" or not free or route.is_empty(): return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_layout()
		_hover = -1
		var best := 16.0
		for i in range(pickups.size()):
			if collected.has(i): continue
			var d: float = event.position.distance_to(_pt(pickups[i]))
			if d < best:
				_hover = i
				best = d
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 else Control.CURSOR_ARROW
		queue_redraw()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _hover >= 0:
			pin_requested.emit(_hover)
			accept_event()

func _draw() -> void:
	if not city or route.is_empty(): return
	_layout()
	if kind != "cover":
		draw_rect(Rect2(Vector2.ZERO, size), Color("0d1f26"))
		_draw_roofs()
		if free:
			_draw_pickups()
		else:
			_draw_route()
		_draw_runner()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.54, 0.75, 0.74, 0.36), false, 1.0)
	else:
		for i in range(1, 5):
			var x := size.x * i / 5.0
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.52, 0.69, 0.68, 0.14))
		for j in range(1, 4):
			var y := size.y * j / 4.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.52, 0.69, 0.68, 0.14))
		_draw_route()

func _draw_roofs() -> void:
	# Bridges are narrow connections below the footprints, rather than a
	# fictitious walkable street grid. Color and height correspond to the 3D city.
	var radar := kind == "radar"
	var cull := Rect2(Vector2.ZERO, size).grow(PITCH * _scale * 1.2)
	for edge in bridges:
		var a := _pt(edge.a)
		if cull.has_point(a):
			draw_line(a, _pt(edge.b), Color("588584"), 2.9 if radar else 2.1, true)
	var half := PITCH * _scale * 0.408
	var u := Vector2(half, 0).rotated(_angle)
	var v := Vector2(0, half).rotated(_angle)
	if radar and tiles.size()==441:
		# The roof grid is always row-major. Pre-cull using the square that
		# encloses the rotated view, then apply the exact existing screen cull.
		var extent := (size*.5 + Vector2.ONE*(PITCH*_scale*1.2)).length() / maxf(.01,_scale)
		var lo := Vector2i(clampi(ceili((_mid.x-extent)/PITCH),-10,11),clampi(ceili((_mid.y-extent)/PITCH),-10,11))
		var hi := Vector2i(clampi(floori((_mid.x+extent)/PITCH),-11,10),clampi(floori((_mid.y+extent)/PITCH),-11,10))
		for z in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var i := (z+10)*21+x+10
				var p := _pt(tiles[i])
				if cull.has_point(p):
					draw_colored_polygon(PackedVector2Array([p-u-v,p+u-v,p+u+v,p-u+v]),_tile_tints[i])
	else:
		for i in tiles.size():
			var p := _pt(tiles[i])
			if cull.has_point(p):
				draw_rect(Rect2(p-Vector2.ONE*half,Vector2.ONE*half*2.0),_tile_tints[i])

	# Elevated skyways run offset from the center line. Two have an actual
	# jump gap, so don't draw an uninterrupted path across their middles.
	for rail in highlines:
		var a := _pt(rail.entry)
		var b := _pt(rail.exit)
		var tint := Color("52acb9")
		var width := 3.2 if radar else 2.4
		if rail.gap:
			var gap := (b - a).normalized() * maxf(3.0, _scale * 1.52)
			draw_line(a, (a + b) * 0.5 - gap, tint, width, true)
			draw_line((a + b) * 0.5 + gap, b, tint, width, true)
		else:
			draw_line(a, b, tint, width, true)
		draw_circle(a, width, tint, true, -1, true)
		draw_circle(b, width, tint, true, -1, true)

func _draw_route() -> void:
	var line: Array = route.gates
	var preview := kind == "cover"
	var p := _pt(route.spawn)
	for i in range(line.size()):
		var q := _pt(line[i])
		var done := not preview and i < stage
		var c := Color("75a7ac") if done else AMBER
		if not preview: draw_line(p, q, DARK, 5.2, true)
		draw_line(p, q, c, 1.7 if preview else 2.45, true)
		p = q
	for i in range(line.size()):
		var q := _pt(line[i])
		var active := not preview and i == stage
		var r := 1.7 if preview else (6.7 if active else 3.9)
		draw_circle(q, r + 1.1, DARK, true, -1, true)
		draw_circle(q, r, AMBER if preview or i >= stage else Color("75a7ac"), true, -1, true)
		if active: draw_circle(q, r - 2.2, DARK, true, -1, true)
	draw_circle(_pt(route.spawn), 3.2 if preview else 5.0, MINT, true, -1, true)
	draw_rect(Rect2(p - Vector2.ONE * 3.2, Vector2.ONE * 6.4), MILK)

func _draw_pickups() -> void:
	if selected >= 0 and selected < pickups.size() and not collected.has(selected):
		draw_dashed_line(_pt(runner), _pt(pickups[selected]), Color(0.43, 0.89, 0.83, 0.77), 1.9, 5.0)
	for i in range(pickups.size()):
		var p := _pt(pickups[i])
		if collected.has(i):
			draw_circle(p, 2.8, Color("567c80"))
			continue
		var r := 5.2 if kind == "atlas" else 4.0
		var v := Vector2(r, 0)
		var w := Vector2(0, r)
		draw_colored_polygon(PackedVector2Array([p-v, p-w, p+v, p+w]), MINT)
		if selected == i or (kind == "atlas" and i == _hover):
			draw_circle(p, r + 5.0, MILK if i == _hover else MINT, false, 1.4, true)

func _draw_runner() -> void:
	var p := _pt(runner)
	var dir := Vector2.UP.rotated(_angle - heading)
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([p+dir*10, p-dir*6+side*6, p-dir*3, p-dir*6-side*6])
	draw_circle(p, 10.5, Color(0.04,0.09,0.10,0.86), true, -1, true)
	draw_colored_polygon(pts, MILK)
