extends Node3D
## Camera-facing signal pylons use two shared meshes and no point lights.
## Only the next target and one far beacon are active; clues pulse in cyan.
const Supplies = preload("res://game/campaign/supplies.gd")
const FontFace = preload("res://assets/ui-font.otf")
var goal := Node3D.new()
var next_goal := Node3D.new()
var clues: Array[Node3D] = []
var radio: Label3D
var _chip := BoxMesh.new()
var _white: StandardMaterial3D
var _ink: StandardMaterial3D
var _teal: StandardMaterial3D
var _light: StandardMaterial3D
var _muted: StandardMaterial3D
var _time := 0.0
var _anchor_marker: Node3D

func _material(hex: String, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = glow
	m.roughness = 0.58
	return m

func _bar(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	s.mesh = _chip
	s.material_override = mat
	s.position = at
	s.scale = size
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	return s

func _diamond(parent: Node3D, size: float, mat: Material) -> void:
	for k in range(4):
		var angle := PI * (k * 0.5 + 0.25)
		var rel := Vector3(cos(angle), sin(angle), 0.0)
		var s := _bar(parent, rel * (size * 0.5), Vector3(size * 0.12, size + 0.018, size * 0.12), mat)
		s.rotation.z = angle

func _label(parent: Node3D, y: float, text: String, color: Color) -> Label3D:
	var l := Label3D.new()
	l.font = FontFace
	l.font_size = 36
	l.pixel_size = 0.0055
	l.position.y = y
	l.text = text
	l.modulate = color
	l.outline_size = 8
	l.outline_modulate = Color("0b151bee")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.visibility_range_end = 48
	l.double_sided = true
	parent.add_child(l)
	return l

func setup(points: Array, mask: int) -> void:
	_white = _material("fff5d0",1.6)
	_teal = _material("68f1ef",2.2)
	_light = _material("ffb454",2.35)
	_muted = _material("8acbd5",0.65)
	_ink = _material("172935",0.05)
	add_child(goal)
	add_child(next_goal)
	for side in [-1.0,1.0]:
		var dx: float = 1.41 * side
		_bar(goal, Vector3(dx,0.39,0), Vector3(.091,.89,.12), _ink)
		_bar(goal, Vector3(dx,0.75,0), Vector3(.096,.39,.133), _light)
		_bar(goal, Vector3(dx,1.02,0), Vector3(.11,.032,.13), _white)
		_bar(goal, Vector3(dx,0.28,0), Vector3(.096,.035,.133), _white)
		_bar(goal, Vector3(dx*.79,-.065,0), Vector3(.64,.036,.14), _light)
		_bar(goal, Vector3(dx,-.065,0), Vector3(.14,.036,.7), _light)
	radio = _label(goal,2.22,"",Color("fff5cf"))
	var ring := Node3D.new()
	ring.name = "Receiver"
	ring.position.y = 1.38
	goal.add_child(ring)
	_diamond(ring,.255,_light)
	_bar(ring,Vector3.ZERO,Vector3(.085,.085,.085),_white)
	var future := Node3D.new()
	future.position.y = 1.38
	next_goal.add_child(future)
	_diamond(future,.22,_muted)
	for i in range(points.size()):
		var node := Node3D.new()
		add_child(node)
		node.position = points[i]
		clues.append(node)
		node.visible = (mask & (1 << i)) == 0
		if not node.visible: continue
		var motif := Node3D.new()
		node.add_child(motif)
		motif.position.y = .87
		_diamond(motif,.42,_teal)
		_bar(motif, Vector3.ZERO, Vector3(.10,.10,.10), _white)
		for s in [-1.0,1.0]:
			_bar(motif,Vector3(.12*s,0,0),Vector3(.04,.21,.04),_teal)
		_label(node,1.53,"回声  /  %02d" % (i+1), Color("9cfff0"))

func aim(pos: Vector3, previous: Vector3, following: Vector3, name_text: String, index: int) -> void:
	goal.position = pos
	var d := pos - previous
	goal.rotation.y = atan2(-d.x,-d.z)
	radio.text = "%02d    %s" % [index+1, name_text]
	next_goal.visible = following != pos
	next_goal.position = following
	next_goal.rotation.y = atan2(pos.x-following.x,pos.z-following.z)

func _process(dt: float) -> void:
	_time += dt
	if _small_motion: return
	for i in supplies.size():
		if not supplies[i].visible: continue
		var badge: Node3D = supplies[i].get_child(0)
		badge.rotation.y = _time * .94 + i
		badge.position.y = .9 + .075*sin(2.48*_time+i)
	goal.get_node("Receiver").position.y = 1.38 + .075 * sin(_time * 3.3)
	_light.emission_energy_multiplier = 2.0 + .49 * sin(_time * 3.3)
	for i in range(clues.size()):
		if not clues[i].visible: continue
		var motif: Node3D = clues[i].get_child(0)
		motif.rotation.y = _time * 1.84 + float(i)
		motif.position.y = .87 + .1 * sin(_time * 2.59 + float(i))

## A raised double chevron reads as "jump"; forward chevrons read as
## "speed". One shared cube mesh, no colliders, screen effects or lights.
var supplies: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _small_motion := false

func setup_supplies(items: Array, taken: int, reduced: bool) -> void:
	_small_motion = reduced
	var palette := {}
	for kind in Supplies.ALL:
		palette[kind] = _material(Supplies.tint(kind).to_html(false), 1.05)
	for i in items.size():
		var item:Dictionary = items[i]
		var color: StandardMaterial3D = palette[item.kind]
		var anchor := Node3D.new()
		add_child(anchor)
		anchor.position = item.point
		supplies.append(anchor)
		var badge := Node3D.new()
		anchor.add_child(badge)
		badge.position.y = 0.9
		_bar(badge,Vector3.ZERO,Vector3(.47,.50,.18),_ink)
		for signum in [-1,1]:
			_bar(badge,Vector3(.23*signum,0,0),Vector3(.04,.47,.21),color)
			_bar(badge,Vector3(0,.25*signum,0),Vector3(.40,.046,.21),_white)
			var symbol := Node3D.new()
			badge.add_child(symbol)
			if signum == -1: symbol.rotation.y = PI
			symbol.position.z = .113*signum
			match item.kind:
				"pin":
					_diamond(symbol,.124,color)
					symbol.position.y = .046
					_bar(symbol,Vector3(0,-.147,0),Vector3(.04,.128,.041),color)
				"lens":
					_diamond(symbol,.179,color)
					_bar(symbol,Vector3.ZERO,Vector3(.063,.063,.035),_white)
				_:
					symbol.rotation.z = -PI*.5 if item.kind=="speed" else 0.
					for row in [-.075,.075]:
						for side in [-1,1]:
							var wing := _bar(symbol,Vector3(.072*side,row,0),Vector3(.2,.048,.044),color)
							if item.kind == "step" and row < 0.0:
								wing.rotation.z = 0.
							else: wing.rotation.z = -.60*side
		_labels.append(_label(anchor,1.48,Supplies.name_of(item.kind),color.albedo_color))
		anchor.visible = not (taken & (1 << i))

func sync_stock(taken: int) -> void:
	for i in supplies.size(): supplies[i].visible = not (taken & (1 << i))

func set_captions(show_text: bool) -> void:
	radio.visible = show_text
	for label in _labels: label.visible = show_text
	for clue in clues:
		for child in clue.get_children():
			if child is Label3D: child.visible = show_text


func set_anchor(on:bool, place:=Vector3.ZERO) -> void:
	if not on:
		if is_instance_valid(_anchor_marker): _anchor_marker.hide()
		return
	if not is_instance_valid(_anchor_marker):
		_anchor_marker = Node3D.new()
		add_child(_anchor_marker)
		var ink := _material(Supplies.tint("pin").to_html(false),1.6)
		for k in 8:
			var a:=TAU*k/8.
			var part:=_bar(_anchor_marker,Vector3(.34*sin(a),.045,.34*cos(a)),Vector3(.205,.033,.047),ink)
			part.rotation.y = a
	_anchor_marker.position = place
	_anchor_marker.show()
