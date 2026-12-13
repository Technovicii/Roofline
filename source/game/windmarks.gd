extends Node3D
## Collectible survey markers. In free exploration the player picks a
## destination from the map, or gets the nearest unvisited mark by default.
var points: Array = []
var selected := -1
var chips: Array[Node3D] = []
var _time := 0.0

func build(positions: Array) -> void:
	points = positions
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("6ee7d1")
	glow.emission_enabled = true
	glow.emission = Color("76fae0")
	glow.emission_energy_multiplier = 1.4
	var ring := TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 0.91
	ring.rings = 32
	ring.ring_segments = 6
	ring.material = glow
	var token := BoxMesh.new()
	token.size = Vector3(0.41, 0.41, 0.12)
	token.material = glow
	var trim := TorusMesh.new()
	trim.inner_radius = 0.39
	trim.outer_radius = 0.42
	trim.rings = 4
	trim.ring_segments = 6
	trim.material = glow
	for pos in points:
		var node := Node3D.new()
		node.position = pos
		add_child(node)
		_piece(node, ring, Vector3(0, 0.06, 0))
		var spin := Node3D.new()
		spin.position.y = 1.45
		node.add_child(spin)
		_piece(spin, token, Vector3.ZERO).rotation.z = PI * 0.25
		_piece(spin, trim, Vector3.ZERO).rotation.x = PI * 0.5
		chips.append(spin)

func _piece(parent: Node3D, resource: Mesh, at: Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = resource
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = at
	parent.add_child(mesh)
	return mesh

func reset(found: Dictionary, origin: Vector3) -> void:
	for i in range(chips.size()):
		chips[i].get_parent().visible = not found.has(i)
	_nearest(origin, found)

func animate(dt: float) -> void:
	_time += dt
	for i in range(chips.size()):
		var chip := chips[i]
		if not chip.get_parent().visible: continue
		chip.position.y = 1.42 + 0.14 * sin(_time * 2.4 + i)
		chip.rotation.y = _time * 1.53 + i
		chip.scale = Vector3.ONE * (1.34 if i == selected else 1.0)

func _nearest(pos: Vector3, found: Dictionary) -> void:
	var best := INF
	selected = -1
	for i in range(points.size()):
		if found.has(i): continue
		var d := pos.distance_squared_to(points[i])
		if d < best:
			selected = i
			best = d

func collect(pos: Vector3, found: Dictionary) -> int:
	for i in range(points.size()):
		if found.has(i): continue
		var diff: Vector3 = pos - points[i]
		if absf(diff.y) < 2.3 and Vector2(diff.x, diff.z).length() < 1.9:
			chips[i].get_parent().hide()
			found[i] = true
			if selected == i: _nearest(pos, found)
			return i
	return -1
