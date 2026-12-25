extends Control
## A fixed eye over the ledge. Only rays turn; the camera's world origin and
## the player's physical pose are never moved by an observation.
signal leaving
const FONT = preload("res://assets/ui-font.otf")
const GUIDE_FULL := "鼠标 / 方向键转动　滚轮变焦　右键复位　H 隐藏　Esc 返回"
const GUIDE_SHORT := "转动 鼠标 / 方向键    变焦 滚轮 / +−\n复位 右键 / R    隐藏 H    返回 Esc"
var camera: Camera3D
var heading := Vector3.FORWARD
var title := ""
var note := ""
var home_fov := 58.
var still := false
var secrets := false
var closed := false
var _aim := Vector2.ZERO
var _look := Vector2.ZERO
var _fov := 58.
var _plate: StyleBoxFlat
var _keys := {}
var _plate_layout := {}
var _layout_extent := Vector2.INF
var _layout_scale := INF

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_plate = StyleBoxFlat.new()
	_plate.set_corner_radius_all(11)
	_plate.bg_color = Color("#081822cb")
	_plate.border_color = Color("#78a4967f")
	_plate.set_border_width_all(1)
	resized.connect(_resize_plate)
	get_viewport().size_changed.connect(_resize_plate)
	_resize_plate()
	_home()
	_look = _aim
	camera.fov = _fov
	_apply()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _home() -> void:
	var aim := heading.normalized()
	if aim.is_zero_approx(): aim = Vector3.FORWARD
	_aim = Vector2(atan2(-aim.x,-aim.z),asin(clampf(aim.y,-.93,.93)))
	_aim.x = _look.x + wrapf(_aim.x-_look.x,-PI,PI)
	_fov = clampf(home_fov,24.,78.)

func _apply() -> void:
	camera.global_basis = Basis.from_euler(Vector3(_look.y,_look.x,0.))

func _turn(delta: Vector2) -> void:
	_aim += delta
	_aim.y = clampf(_aim.y,-1.18,1.18)

func _process(dt: float) -> void:
	if closed or not is_instance_valid(camera): return
	var dx := int(_keys.has(KEY_LEFT))-int(_keys.has(KEY_RIGHT))
	var dy := int(_keys.has(KEY_UP))-int(_keys.has(KEY_DOWN))
	if dx or dy: _turn(Vector2(dx,dy)*minf(.08,dt)*1.25)
	var k := 1. if still else (1.-exp(-18.*dt))
	_look = _look.lerp(_aim,k)
	camera.fov = lerpf(camera.fov,_fov,k)
	_apply()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keys.clear()

func _input(event: InputEvent) -> void:
	if closed or not is_visible_in_tree(): return
	# These remain global while the scenic overlay holds keyboard focus.
	if event.is_action("mute") or event.is_action("fullscreen"): return
	if event is InputEventMouseMotion:
		_turn(-event.relative*.0027*(_fov/58.))
	elif event is InputEventMouseButton:
		if event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: _fov = maxf(24.,_fov-6.)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _fov = minf(78.,_fov+6.)
			elif event.button_index==MOUSE_BUTTON_RIGHT: _home()
	elif event is InputEventKey:
		var k: int = event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
		if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			if event.pressed: _keys[k] = true
			else: _keys.erase(k)
		elif not event.echo and event.pressed:
			if k in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB] or event.is_action_pressed("grab",false):
				get_viewport().set_input_as_handled()
				closed = true
				leaving.emit()
				return
			if k in [KEY_H,KEY_F2]:
				secrets = not secrets
				queue_redraw()
			if k==KEY_R: _home()
			if k in [KEY_MINUS,KEY_KP_SUBTRACT]: _fov = minf(78.,_fov+6.)
			if k in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]: _fov = maxf(24.,_fov-6.)
	else: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if secrets or _plate_layout.is_empty(): return
	var p: Dictionary = _plate_layout
	var feature: Rect2 = p.feature
	var tray: Rect2 = p.tray
	var inset: float = p.inset
	draw_style_box(_plate,feature)
	draw_string(FONT,feature.position+Vector2(inset,23.*p.u),"街景记忆",HORIZONTAL_ALIGNMENT_LEFT,-1.,p.caption_px,Color("#b8cdca"))
	var title_at := feature.position+Vector2(inset,30.*p.u)
	p.heading.draw(get_canvas_item(),title_at,Color("#ffda98"))
	p.body.draw(get_canvas_item(),title_at+Vector2(0.,p.heading.get_size().y+5.*p.u),Color("#e1ebeb"))
	draw_style_box(_plate,tray)
	p.help.draw(get_canvas_item(),tray.position+Vector2(inset,9.*p.u),Color("#e3eeeb"))

func _resize_plate() -> void:
	var scale_to_pixels := get_viewport().get_stretch_transform().get_scale().x
	if size==_layout_extent and is_equal_approx(scale_to_pixels,_layout_scale): return
	_layout_extent = size
	_layout_scale = scale_to_pixels
	_plate_layout = _layout_for(size,title,note,scale_to_pixels)
	queue_redraw()

static func _paragraph(words: String, width: float, px: int) -> TextParagraph:
	var block := TextParagraph.new()
	block.break_flags = TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	block.width = width
	block.add_string(words,FONT,px,"zh")
	return block

static func _layout_for(extent: Vector2, heading: String, body: String, scale_to_pixels := 1.) -> Dictionary:
	# Reserve the middle of the picture. Copy may wrap; it never truncates at
	# the edge of a small window. Measurements run only on a resize, not pan.
	if extent.x<100. or extent.y<135.: return {}
	var physical_width := extent.x*scale_to_pixels
	var narrow := physical_width<760.
	var u := clampf(1./maxf(.1,scale_to_pixels),.82,1.82)
	var gap := (14. if narrow else clampf(physical_width*.032,22.,43.))*u
	var inset := (15. if narrow else 20.)*u
	var inner := minf(extent.x-2.*gap,clampf(physical_width*.48,365.,510.)*u)-2.*inset
	var headline_px := roundi((21. if narrow else 23.)*u)
	var copy_px := roundi((15. if narrow else 17.)*u)
	var controls_px := roundi(14.*u)
	var headline := _paragraph(heading,inner,headline_px)
	var copy := _paragraph(body,inner,copy_px)
	var box_size := Vector2(inner+2.*inset,47.*u+headline.get_size().y+copy.get_size().y)
	var guide_words := GUIDE_SHORT if narrow else GUIDE_FULL
	var guide_width := 0.
	for row in guide_words.split("\n"):
		guide_width = maxf(guide_width,FONT.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1.,controls_px).x)
	guide_width = minf(ceilf(guide_width)+2.,extent.x-2.*gap-2.*inset)
	var guide := _paragraph(guide_words,guide_width,controls_px)
	var tray_size := Vector2(guide_width+2.*inset,guide.get_size().y+18.*u)
	return {
		"feature":Rect2(Vector2(gap,extent.y-gap-box_size.y),box_size),
		"tray":Rect2(Vector2(extent.x-gap-tray_size.x,minf(gap,24.*u)),tray_size),
		"inset":inset,"heading":headline,"body":copy,"help":guide,"u":u,
		"caption_px":roundi(13.*u),"body_px":copy_px,"controls_px":controls_px,
	}
