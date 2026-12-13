extends CanvasLayer
## 衣柜：用独立的 World3D 和与实机相同的 runner.gd 预览。
## 不移动世界里的玩家，不读写关卡存档，不改变玩家物理或相机。
const Runner := preload("res://game/runner.gd")
const FONT := preload("res://assets/ui-font.otf")
const PAPER := Color("f0ecde")
const FOG := Color("a0b7bd")
const AMBER := Color("ffbf71")
const BACK := Color("0b1823")
const FRAME := Color("354c57")
const TITLES := ["渡风", "炉边", "白岭", "棱镜"]
const DESIGN := ["林渡   /   22     ·     高空配送员", "林渡   /   22     ·     回湾旧城", "林渡   /   22     ·     白岭天文台", "KITE 07     ·     经典装备"]
const STORIES := [
	"一只海风吹旧的邮包，和姐姐留下的机械护腕。",
	"旧船厂的铜扣、机修工具，还有一副起雾的护目镜。",
	"从旧校园到山顶，带上防风兜帽、绳圈和睡袋。",
	"密封面罩、橙色防水背包。第一批越过潮线的人。"
]
const DYES := [
	["dfaa57","287377","d95f37"],
	["ac4b34","7b563c","dba453"],
	["dfdacb","649eab","365882"],
	["e26936","397883","bfc7b7"]
]
const VIEWS := ["全身", "背面", "面部", "护腕"]
const STAGE := Vector2(1280,720)
const VIEW_RECT := Rect2(505,80,733,498)
var active := false
var equipped := 0
var selection := 0
var view := 0
var running := false
var save_path := "user://roofline-v6-outfit.cfg"
var game
var canvas: Control
var blocker: ColorRect
var _hud_before := true
var _focus_before: Control
var _portrait: SubViewport
var _preview
var _cam: Camera3D
var _buttons: Array[Button] = []
var _button_numbers: Array[Label] = []
var _button_names: Array[Label] = []
var _button_states: Array[Label] = []
var _views: Array[Button] = []
var _wear: Button
var _run: Button
var _index: Label
var _title: Label
var _design: Label
var _story: Label
var _feedback: Label
var _drag := false
var _yaw := -.59
var _yaw_target := -.59
var _zoom := 1.0
var _zoom_target := 1.0
var _distance := 3.47
var _target := Vector3(0,.887,0)
var _tilt := .045
var _shadow: TextureRect
var _shoe_line: Control

func setup(host) -> void:
	name = "WindWardrobe"
	layer = 86
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = host
	hide()
	set_process(false)
	set_process_input(false)
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		var id := str(cfg.get_value("outfit","skin","ferry"))
		equipped = maxi(0,Runner.SUITS.find(id))
	if not game.player.visual.set_skin(Runner.SUITS[equipped]):
		equipped = 3
		game.player.visual.set_skin("kite")
	selection = equipped

func open() -> void:
	if active or game.phase != "menu": return
	active = true
	_hud_before = game.hud.visible
	_focus_before = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_focus_before): _focus_before.release_focus()
	game.hud.hide()
	if not canvas: _build()
	_resize()
	show()
	selection = equipped
	_drag = false
	_portrait.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_change_view(0,true)
	_select(selection)
	_preview.reset_motion()
	_preview.set_pose("idle",0.,Vector3.ZERO,.1)
	set_process(true)
	set_process_input(true)
	_process(0.)

func close() -> void:
	if not active: return
	active = false
	hide()
	set_process(false)
	set_process_input(false)
	_drag = false
	_portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_portrait.size = Vector2i(2,2)
	game.hud.visible = _hud_before
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()

func _commit() -> void:
	if not active: return
	if not game.player.visual.set_skin(Runner.SUITS[selection]):
		_feedback.text = "无法载入模型，已保留原装备。"
		return
	equipped = selection
	var cfg := ConfigFile.new()
	cfg.set_value("outfit","skin",Runner.SUITS[equipped])
	if cfg.save(save_path) != OK:
		_select(equipped)
		_feedback.text = "仅本次生效，无法保存。按 Esc 返回。"
		return
	close()

func _resize() -> void:
	if not active: return
	var area := get_viewport().get_visible_rect().size
	var fit := minf(area.x/STAGE.x,area.y/STAGE.y)
	if fit <= 0: return
	canvas.scale = Vector2.ONE*fit
	canvas.position = (area-STAGE*fit)*.5
	_portrait.size = Vector2i((VIEW_RECT.size*clampf(fit*1.20,1.,2.25)).round())

func _place(parent: Node,n: Control,box: Rect2) -> void:
	parent.add_child(n)
	n.position = box.position
	n.size = box.size
	if not n is BaseButton:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _solid(parent: Node,box: Rect2,tone: Color) -> Control:
	var c := ColorRect.new()
	c.color = tone
	_place(parent,c,box)
	return c

func _type(parent: Node,box: Rect2,words: String,pt: int,tone := PAPER,align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var line := Label.new()
	line.text = words
	line.horizontal_alignment = align
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.clip_text = true
	line.add_theme_font_override("font",FONT)
	line.add_theme_font_size_override("font_size",pt)
	line.add_theme_color_override("font_color",tone)
	_place(parent,line,box)
	return line

func _shade(b: Button,selected: bool,filled := false) -> void:
	for style in ["normal","hover","pressed","focus"]:
		var hover: bool = style in ["hover","pressed"]
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("203846") if selected else Color("10222f")
		if hover: panel.bg_color = Color("294450")
		if filled: panel.bg_color = Color("ffd59a") if hover else AMBER
		panel.set_corner_radius_all(4)
		panel.set_border_width_all(1)
		panel.border_color = AMBER if selected or filled else (FOG if hover else FRAME)
		b.add_theme_stylebox_override(style,panel)
	for which in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(which,BACK if filled else (AMBER if selected else PAPER))

func _button(box: Rect2,words: String,pt: int,fn: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",pt)
	_place(canvas,button,box)
	_shade(button,false)
	button.pressed.connect(fn)
	return button

func _radial(box: Rect2,colors: PackedColorArray,stops: PackedFloat32Array) -> TextureRect:
	var gradient := Gradient.new()
	gradient.colors = colors
	gradient.offsets = stops
	var texture := GradientTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.,.5)
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(canvas,t,box)
	return t

func _build() -> void:
	blocker = ColorRect.new()
	add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.color = BACK
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas = Control.new()
	_place(self,canvas,Rect2(Vector2.ZERO,STAGE))
	canvas.clip_contents = true
	get_viewport().size_changed.connect(_resize)
	_radial(Rect2(366,-177,1038,1040),PackedColorArray([Color("466373"),Color("283f4d"),BACK]),PackedFloat32Array([0.,.5,1.]))
	# Measurement scale and cast footprint remain UI, behind the real model.
	_shoe_line = Control.new()
	_place(canvas,_shoe_line,Rect2(546,83,642,501))
	for i in 51:
		var major: bool = i%10 == 0
		var width := 14 if major else (9 if i%5 == 0 else 4)
		var tint := Color("8ca5a983") if major else Color("75939855")
		_solid(_shoe_line,Rect2(16-width,i*10,width,1),tint)
		_solid(_shoe_line,Rect2(634,i*10,width,1),tint)
	_solid(_shoe_line,Rect2(21,500,606,1),Color("48606a8f"))
	_shadow = _radial(Rect2(711,548,322,66),PackedColorArray([Color("03090df0"),Color("0610188c"),Color("05101a00")]),PackedFloat32Array([0.,.39,1.]))
	_studio()
	# Top navigation, left-hand details and materials.
	_solid(canvas,Rect2(57,71,1166,1),FRAME)
	_solid(canvas,Rect2(57,70,41,3),AMBER)
	_type(canvas,Rect2(57,19,95,41),"越  脊",24)
	_type(canvas,Rect2(142,25,310,30),"R O O F L I N E      /      风行者衣柜",14,FOG)
	_button(Rect2(1097,19,126,39),"返回     ESC",15,close)
	_design = _type(canvas,Rect2(58,101,410,27),"",14,AMBER)
	_title = _type(canvas,Rect2(55,124,317,81),"",53)
	_index = _type(canvas,Rect2(369,142,113,49),"",21,FOG,HORIZONTAL_ALIGNMENT_RIGHT)
	_story = _type(canvas,Rect2(59,198,435,38),"",15,PAPER)
	for i in 4:
		var b := _button(Rect2(58,257+68*i,424,57),"",16,_select.bind(i))
		b.name = "Skin%d" % i
		_buttons.append(b)
		_button_numbers.append(_type(b,Rect2(19,0,47,56),"%02d"%(i+1),15,FOG))
		_button_names.append(_type(b,Rect2(75,0,100,56),TITLES[i],21))
		_button_states.append(_type(b,Rect2(168,0,113,56),"",13,AMBER))
		for j in 3:
			_solid(b,Rect2(322+27*j,19,23,19),Color(DYES[i][j]))
	_feedback = _type(canvas,Rect2(58,519,425,42),"",14,FOG)
	_wear = _button(Rect2(58,575,230,53),"穿戴    ENTER",17,_commit)
	_shade(_wear,true,true)
	_run = _button(Rect2(300,575,182,53),"试跑    SPACE",16,_toggle_run)
	for i in 4:
		_views.append(_button(Rect2(674+102*i,589,92,39),VIEWS[i],15,_change_view.bind(i)))
	_solid(canvas,Rect2(57,650,1166,1),FRAME)
	_type(canvas,Rect2(57,663,520,33),"A / D   选择外观       1 / 2 / 3 / 4   切换视角",14,FOG)
	_type(canvas,Rect2(597,663,624,33),"拖动旋转        滚轮缩放        R   重置视角",14,FOG,HORIZONTAL_ALIGNMENT_RIGHT)

func _studio() -> void:
	_portrait = SubViewport.new()
	_portrait.name = "FittingRoom"
	_portrait.size = Vector2i(2,2)
	_portrait.own_world_3d = true
	_portrait.transparent_bg = true
	_portrait.msaa_3d = Viewport.MSAA_4X
	_portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_portrait.gui_disable_input = true
	add_child(_portrait)
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(canvas,image,VIEW_RECT)
	image.texture = _portrait.get_texture()
	var fade := ShaderMaterial.new()
	var soft_edge := Shader.new()
	soft_edge.code = """
shader_type canvas_item;
void fragment() {
	COLOR.a *= smoothstep(0.,.021,UV.y) * (1.-smoothstep(.991,1.,UV.y));
}
"""
	fade.shader = soft_edge
	image.material = fade
	_preview = Runner.new()
	_portrait.add_child(_preview)
	_cam = Camera3D.new()
	_cam.fov = 31.0
	_cam.near = .03
	_cam.far = 16.
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.,0.,0.,0.)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("c8d7dd")
	sky.ambient_light_energy = .62
	_cam.environment = sky
	_portrait.add_child(_cam)
	_cam.current = true
	_light(Vector3(-2.7,4.1,-3.4),Color("fff1da"),1.10)
	_light(Vector3(3.,.9,-1.4),Color("a5d2fc"),.46)
	_light(Vector3(1.,2.,3.),Color("ffdab1"),1.13)
	_light(Vector3(-3.,1.,1.),Color("beeeed"),.47)

func _light(position_3d: Vector3,color: Color,energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.shadow_enabled = false
	_portrait.add_child(l)
	l.position = position_3d
	l.look_at(Vector3.ZERO)

func _select(i: int) -> void:
	var target := posmod(i,4)
	if not _preview.set_skin(Runner.SUITS[target]):
		_feedback.text = "模型暂时不可用。"
		return
	selection = target
	_index.text = "%02d    /    04"%(selection+1)
	_title.text = TITLES[selection]
	_design.text = DESIGN[selection]
	_story.text = STORIES[selection]
	_feedback.text = "只改变外观，不影响速度、动作和碰撞。"
	for j in 4:
		_shade(_buttons[j],j == selection)
		_button_states[j].text = "已穿戴" if j == equipped else ""
		_button_numbers[j].add_theme_color_override("font_color",AMBER if j == selection else FOG)
		_button_names[j].add_theme_color_override("font_color",AMBER if j == selection else PAPER)
	_wear.text = "确认    ENTER" if selection == equipped else "穿戴    ENTER"

func _toggle_run() -> void:
	running = not running
	if running and view > 1: _change_view(0,false)
	_run.text = "站立    SPACE" if running else "试跑    SPACE"
	_shade(_run,running)

func _change_view(which: int,snap := false) -> void:
	view = which
	_zoom_target = 1.
	_yaw_target = [-.59,2.76,-.45,-1.39][view]
	if (view > 1 or snap) and running:
		_toggle_run()
	if snap:
		_zoom = 1.
		_yaw = _yaw_target
		_distance = 3.47
		_target = Vector3(0,.887,0)
		_tilt = .045
	for j in 4:
		_shade(_views[j],j == view)

func _input(event: InputEvent) -> void:
	if not active: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var code: int = event.keycode if event.keycode else event.physical_keycode
		match code:
			KEY_ESCAPE, KEY_F7: close()
			KEY_A, KEY_Q, KEY_LEFT, KEY_UP: _select(selection-1)
			KEY_D, KEY_E, KEY_RIGHT, KEY_DOWN: _select(selection+1)
			KEY_ENTER, KEY_KP_ENTER: _commit()
			KEY_SPACE: _toggle_run()
			KEY_R: _change_view(0,true)
			KEY_1,KEY_2,KEY_3,KEY_4: _change_view(code-KEY_1)
		return
	if event is InputEventMouseButton:
		var point: Vector2 = canvas.get_global_transform_with_canvas().affine_inverse() * event.position
		var inside := Rect2(526,77,690,500).has_point(point)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed and _drag:
				_drag = false
				get_viewport().set_input_as_handled()
			elif inside and event.pressed:
				_drag = true
				get_viewport().set_input_as_handled()
		elif event.pressed and inside and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_target = clampf(_zoom_target * (.89 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.13), .55,1.36)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag:
		_yaw_target += event.relative.x * .009/canvas.scale.x
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not active: return
	var dt := minf(delta,.07)
	if running:
		_preview.set_pose("sprint",8.8,Vector3(0,0,-8.8),dt)
	else:
		if view == 3:
			_preview.state_time = .5
		_preview.set_pose("idle",0.,Vector3.ZERO,dt)
	var alpha := 1.-exp(-15.*dt)
	_yaw = lerp_angle(_yaw,_yaw_target,1.-exp(-20.*dt))
	_zoom = lerpf(_zoom,_zoom_target,alpha)
	var focus := Vector3(0,.847 if running else .887,0)
	var extent := 3.47 if not running else 3.59
	var elevation := .069
	if view == 2:
		focus = _preview.head.global_position + Vector3(0,.08,-.015)
		extent = .976
		elevation = .07
	elif view == 3:
		focus = _preview.elbows[0].global_transform * Vector3(-.047,-.146,0)
		extent = .803
		elevation = .16
	_target = _target.lerp(focus,alpha)
	_distance = lerpf(_distance,extent,alpha)
	_tilt = lerpf(_tilt,elevation,alpha)
	var eye := Vector3(sin(_yaw)*cos(_tilt),sin(_tilt),-cos(_yaw)*cos(_tilt))
	_cam.position = _target + eye*_distance*_zoom
	_cam.look_at(_target)
	_shadow.visible = view < 2 and absf(_zoom-1.)<.05
	if _shadow.visible:
		var floor_line := _cam.unproject_position(Vector3.ZERO)
		_shadow.position.y = VIEW_RECT.position.y + VIEW_RECT.size.y*floor_line.y/_portrait.size.y-31.
		_shadow.modulate.a = .64 if running else .93
