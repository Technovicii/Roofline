extends Control
signal completed
signal withdrawn
const F = preload("res://assets/ui-font.otf")
const PAPER := Color("#f7f4e8")
const BRASS := Color("#ffd085")
const TEAL := Color("#8eefd0")
const MILD := Color("#a2becb")
const PALE := Color("#517482")
const INK := Color("#0c1d2a")
const RAIL := Color("#182e3b")
const CORAL := Color("#ffae8f")
const CONFIRM := Rect2(513,408,201,49)
const CLOSE := Rect2(40,408,130,49)
const BASE := Vector2(754,489)
const TUNE_TARGET := 27
const BEARING := 40
const SLOTS := [1,2,0]
var area := 0
var pulse := 11
var heading := -64
var selector := 0
var values := [0,0,2]
var hint := ""
var errors := 0
var mouse := Vector2.INF
var sliding := false
var closing := false
var _held_arrow := 0
var _hold_beat := 0.
var _hold_elapsed := 0.
var _back: StyleBoxFlat
var _hot: StyleBoxFlat
var _button: StyleBoxFlat
var _hover: StyleBoxFlat
var _field: StyleBoxFlat

# A single still from the district prop replaces the generic face sheet.
# All needles, readouts, switches and confirmation states remain live.
const FACE_FILES := ["ReceiverFace","FresnelFace","SwitchFace"]
const KNOBS := [Vector2(214,433),Vector2(471,433)]
var still := false
var _plate: Texture2D
var _picked := 0
var _lamp := 0.
var _lever := [0.,0.,2.]

func _choose_plate() -> void:
	var token := str(FACE_FILES[area])
	if token.is_empty(): return
	var nameplate := "res://assets/v64/post/art/%s.png"%token
	if ResourceLoader.exists(nameplate): _plate = load(nameplate) as Texture2D
	if _plate and _plate.get_size()!=Vector2(854,640): _plate = null
	_lamp = 1. if ready_now() else 0.
	if area==2:
		for j in 3: _lever[j]=float(values[j])

func _knob(at: Vector2) -> int:
	if area==0 and _plate:
		if at.distance_squared_to(KNOBS[0])<34.*34.: return -1
		if at.distance_squared_to(KNOBS[1])<34.*34.: return 1
	return 0

func _draw_knobs() -> void:
	for index in 2:
		var center: Vector2 = KNOBS[index]
		var sign_value := -1 if index==0 else 1
		var tint := PAPER
		if _picked==sign_value: tint = TEAL
		elif _knob(mouse)==sign_value: tint = BRASS
		if _picked==sign_value or _knob(mouse)==sign_value:
			draw_circle(center,32.,tint,false,1.6,true)
		if _picked==sign_value and not still:
			draw_arc(center,19.,PI,TAU,24,Color("#09131c"),4.,true)
			draw_arc(center,18.,0.,PI,24,Color(TEAL,.4),1.2,true)
			center.y+=1.6
		draw_line(center-Vector2(9,0),center+Vector2(9,0),tint,2.3,true)
		if index==1: draw_line(center-Vector2(0,9),center+Vector2(0,9),tint,2.3,true)

func _contact() -> void:
	# A non-flashing contact lamp. Letters and the confirm key still show the state.
	var pin := Vector2(634,78)
	draw_circle(pin,8.,Color("#111f27"),true,-1.,true)
	draw_circle(pin,5.6,Color("#526269").lerp(TEAL,_lamp),true,-1.,true)
	if _lamp>0.: draw_circle(pin,11.,Color(TEAL,.14*_lamp),true,-1.,true)
	var state: String = ["接通","对准","就绪"][area] if ready_now() else ["调频","调向","核对"][area]
	_text(state,Vector2(655,83),15,TEAL if ready_now() else MILD)
	if area==1:
		# Seven pips repeat the ferry number; they only light after alignment.
		for j in 7:
			var lens := Vector2(342.+(j-3)*21.,434.)
			draw_circle(lens,4.,Color(TEAL,_lamp),true,-1.,true)

func _ready() -> void:
	_choose_plate()
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back = _skin(Color("#102330fa"),Color("#577789"))
	_field = _skin(Color("#081a26"),Color("#365463"))
	_button = _skin(RAIL,PALE)
	_hover = _skin(Color("#284958"),MILD)
	_hot = _skin(TEAL,TEAL)
	resized.connect(queue_redraw)

func _skin(fill: Color, edge: Color) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = fill
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(12)
	panel.border_color = edge
	return panel

func origin() -> Vector2: return (size-BASE)*.5

func _text(txt: String, at: Vector2, px: int, col: Color=PAPER, w: float=-1., align:=0) -> void:
	draw_string(F,at,txt,align as HorizontalAlignment,w,px,col)

func _button_draw(rect: Rect2, label: String, emph:=false) -> void:
	var hot := rect.has_point(mouse)
	if _plate and area==0:
		# Keep the original generous hit region, but let the copper bezels breathe.
		if rect==CONFIRM: rect.position.x+=8.
		rect.size.x-=8.
	draw_style_box(_hot if emph else (_hover if hot else _button),rect)
	_text(label,rect.position+Vector2(0,rect.size.y*.5+6.),17,INK if emph else PAPER,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	if hot: draw_line(rect.position+Vector2(12,rect.size.y-5),rect.end-Vector2(12,5),INK if emph else TEAL,1.8)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#04131e9c"))
	draw_set_transform(origin())
	if _plate: draw_texture(_plate,Vector2(-50,-108))
	else: draw_style_box(_back,Rect2(Vector2.ZERO,BASE))
	var cap: String = ["铃市   /   金钟塔电台","旧港   /   红白灯塔","云台   /   升降机配电台"][area]
	var title: String = ["接通救援站，报出 37 人","对准航道，引七号船入港","恢复双路供电，把药送上楼"][area]
	_text(cap,Vector2(40,41),15,BRASS)
	_text(title,Vector2(40,83),29)
	_text("现场  /  0%d" % (area+1),Vector2(555,42),15,MILD,156,HORIZONTAL_ALIGNMENT_RIGHT)
	if not _plate: draw_style_box(_field,Rect2(40,110,674,233))
	else: _contact()
	match area:
		0: _draw_radio()
		1: _draw_lamp()
		2: _draw_bus()
	_text(feedback(),Vector2(42,378),17,TEAL if ready_now() else (CORAL if hint!="" else MILD))
	_button_draw(CLOSE,"暂离  Esc")
	var action: String = ["通话","点灯","送电"][area]
	_button_draw(CONFIRM,action+"    Enter",ready_now())

func _draw_radio() -> void:
	_text("指针",Vector2(68,139),15,MILD)
	_text("%.1f" % (93.+pulse*.1),Vector2(68,181),38,TEAL if ready_now() else PAPER)
	_text("MHz",Vector2(156,180),16,MILD)
	_text("救援站  95.7 MHz",Vector2(443,181),23,BRASS,242,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(75+12.0*(TUNE_TARGET-1)-5.,204,34,73),Color("#d1a85138"))
	for i in 51:
		var x := 75.+12.*i
		draw_line(Vector2(x,215),Vector2(x,244. if i%5==0 else 229.),BRASS if abs(i-TUNE_TARGET)<=1 else PALE,2.)
		if i%10==0: _text(str(93+floori(i*.1)),Vector2(x-15,268),15,MILD,30,HORIZONTAL_ALIGNMENT_CENTER)
	var needle := 75.+12.*pulse
	draw_line(Vector2(needle,200),Vector2(needle,276),PAPER,2.8,true)
	draw_colored_polygon(PackedVector2Array([Vector2(needle-7,201),Vector2(needle+7,201),Vector2(needle,210)]),PAPER)
	if _plate:
		_draw_knobs()
		_text("将白针移到金色区域。可按左右键、拖动刻度或点铜钮微调。",Vector2(69,316),17)
	else:
		_text("按住左右键，或在刻度上拖动。白针落入金色区域即可通话。",Vector2(69,315),17)

func _draw_lamp() -> void:
	var c := Vector2(184,226)
	draw_circle(c,93.,Color("#0a283bec") if _plate else Color("#132f41"),true,-1.,true)
	for i in 3: draw_circle(c,31.*(i+1),Color("#386179"),false,1.,true)
	for angle in range(0,360,15):
		var tick := Vector2.UP.rotated(deg_to_rad(angle))
		draw_line(c+tick*91.,c+tick*(80. if angle%45==0 else 86.),MILD if angle%45==0 else PALE,1.)
	var n := Vector2.UP.rotated(deg_to_rad(float(BEARING)))
	draw_dashed_line(c+n*34.,c+n*102.,BRASS,1.2,4.)
	for sign_value in [-1.,1.]:
		var at := c+n.rotated(sign_value*.20)*84.
		draw_circle(at,6.5,BRASS,true,-1.,true)
		draw_circle(at,10.,Color(BRASS,.36),false,1.,true)
	var axis := Vector2.UP.rotated(deg_to_rad(float(heading)))
	var beam := TEAL if ready_now() else PAPER
	draw_colored_polygon(PackedVector2Array([c,c+axis.rotated(.14)*91.,c+axis.rotated(-.14)*91.]),Color(beam,.50))
	draw_line(c,c+axis*93.,beam,2.)
	draw_circle(c,6.,PAPER)
	if _plate and _lamp>0.: draw_circle(c,93.,Color(TEAL,_lamp*.8),false,2.,true)
	_text("07    进港航道",Vector2(326,160),23,BRASS)
	_text("把光束转到两枚金色浮标之间。",Vector2(326,204),19)
	_text("按住左右键，或拖动圆盘上的光束。",Vector2(326,240),16,MILD)
	_text("偏角  %d°" % abs(_angle_gap()),Vector2(326,294),23,TEAL if ready_now() else PAPER)

func _switch(i: int, x: float, matched: bool) -> void:
	var slot := Rect2(x,161,156,70)
	var selected := i==selector
	var active_ink := TEAL if matched else MILD
	if selected: draw_rect(slot.grow(4.),BRASS,false,2.,true)
	elif slot.has_point(mouse): draw_rect(slot.grow(3.),PAPER,false,1.4,true)
	var led := Vector2(x+135.,138.)
	draw_circle(led,8.3,Color("#263949"),true,-1.,true)
	draw_circle(led,5.6,TEAL if matched else Color("#84949e"),true,-1.,true)
	draw_circle(Vector2(317.+25*i,432.),5.,TEAL if matched else Color("#54808d"),true,-1.,true)
	var y := 215.-19.*float(_lever[i])
	var center := Vector2(x+143.,y)
	draw_line(center-Vector2(12.,0.),center,active_ink,4.,true)
	draw_colored_polygon(PackedVector2Array([center+Vector2(3.,0.),center+Vector2(9.,-4.),center+Vector2(9.,4.)]),BRASS)
	_text(["I","II","III"][values[i]],Vector2(x,206),27,TEAL if matched else PAPER,138,HORIZONTAL_ALIGNMENT_CENTER)
	var note: String = ("已对准   " if matched else "要求   ")+["I","II","III"][SLOTS[i]]
	_text(note,Vector2(x,267),17,active_ink,138,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_bus() -> void:
	for i in 3:
		var x := 74.+i*205.
		var online: bool = values[i]==SLOTS[i]
		var col := TEAL if online else MILD
		_text(["01   电机","02   开关","03   轿厢"][i],Vector2(x,145),17,col)
		if _plate:
			_switch(i,x,online)
			continue
		var block := Rect2(x,161,156,70)
		draw_style_box(_hover if i==selector else _button,block)
		if i==selector: draw_rect(block.grow(3.),BRASS,false,1.5,true)
		_text(["I","II","III"][values[i]],Vector2(x,206),27,col,156,HORIZONTAL_ALIGNMENT_CENTER)
		draw_line(Vector2(x+78,233),Vector2(x+78,246),col,2.)
		_text("要求   "+["I","II","III"][SLOTS[i]],Vector2(x,267),17,col,156,HORIZONTAL_ALIGNMENT_CENTER)
	_text("左右选中，上下换挡，或点击开关。让三组读数与下方要求一致。",Vector2(69,313),17)

func _angle_gap() -> int: return wrapi(BEARING-heading,-180,180)

func ready_now() -> bool:
	match area:
		0: return abs(pulse-TUNE_TARGET)<=1
		1: return abs(_angle_gap())<=7
		_: return values==SLOTS

func feedback() -> String:
	if ready_now(): return ["信号稳定。现在可以向救援站报数。","航道已对正。现在可以点亮引航灯。","三组均已对准。现在可以恢复供电。"][area]
	if hint!="": return hint
	match area:
		0: return "向右调高频率。" if pulse<TUNE_TARGET else "向左调低频率。"
		1: return "向右转动灯头。" if _angle_gap()>0 else "向左转动灯头。"
		_:
			var online := 0
			for i in 3:
				if values[i]==SLOTS[i]: online += 1
			return "已对准 %d / 3 组。先检查没有变绿的开关。"%online

func submit() -> void:
	if closing: return
	if ready_now():
		closing = true
		completed.emit()
		return
	errors += 1
	hint = ["还没接通。把白针移动到金色刻度 95.7 附近。","光束偏离航道。点两颗金色浮标的正中间。","还有读数不匹配。逐个点开关，直到三组都变绿。"][area]
	queue_redraw()

func _action(key: int) -> void:
	match key:
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			submit()
			return
		KEY_ESCAPE:
			closing = true
			withdrawn.emit()
			return
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			var n := 1 if key in [KEY_UP,KEY_RIGHT] else -1
			if area==0: pulse = clampi(pulse+n,0,50)
			elif area==1: heading = wrapi(heading+n*8,-180,180)
			elif key in [KEY_LEFT,KEY_RIGHT]: selector = posmod(selector+n,3)
			else: values[selector] = posmod(int(values[selector])+n,3)
			hint = ""
			queue_redraw()

func _process(dt: float) -> void:
	if closing or not is_visible_in_tree(): return
	if _plate:
		var target := 1. if ready_now() else 0.
		if target!=_lamp:
			_lamp = target if still else move_toward(_lamp,target,dt*6.7)
			queue_redraw()
		if area==2:
			for i in 3:
				if _lever[i]==float(values[i]):continue
				_lever[i]=float(values[i]) if still else move_toward(_lever[i],values[i],dt*15.)
				queue_redraw()
	if _held_arrow==0: return
	_hold_beat -= minf(.10,dt)
	_hold_elapsed += minf(.10,dt)
	if _hold_beat<=0.:
		_action(_held_arrow)
		_hold_beat = .087 if _hold_elapsed<.62 else .049
		if ready_now(): _held_arrow = 0

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_picked = 0
		_held_arrow = 0
		sliding = false

func _input(event: InputEvent) -> void:
	if closing or not is_visible_in_tree() or not event is InputEventKey: return
	var code: int = event.keycode if event.keycode!=0 else event.physical_keycode
	if code not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: return
	get_viewport().set_input_as_handled()
	if event.echo: return
	if not event.pressed:
		if code==_held_arrow: _held_arrow = 0
		return
	_picked = 0
	_action(code)
	if area!=2 and code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and not ready_now():
		_held_arrow = code
		_hold_beat = .22
		_hold_elapsed = .0
	else: _held_arrow = 0

func _adjust_at(point: Vector2) -> void:
	if area==0: pulse = clampi(roundi((point.x-75.)/12.),0,50)
	elif area==1:
		var v := point-Vector2(184,226)
		if v.length()>6.: heading = roundi(rad_to_deg(atan2(v.x,-v.y)))
	else:
		for i in 3:
			if Rect2(74.+i*205.,155,156,90).has_point(point):
				selector = i
				values[i] = posmod(int(values[i])+1,3)
	hint = ""
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if closing or not event is InputEventMouse: return
	mouse = event.position-origin()
	var direction := _knob(mouse)
	var button_hover := direction!=0 or CLOSE.has_point(mouse) or CONFIRM.has_point(mouse)
	if area==1 and mouse.distance_squared_to(Vector2(184,226))<=105.*105.: button_hover=true
	if area==2:
		for j in 3:
			if Rect2(74.+j*205.,155,156,90).has_point(mouse): button_hover=true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if button_hover else CURSOR_ARROW
	queue_redraw()
	if event is InputEventMouseMotion:
		if _picked!=0 and (_picked!=direction or not (event.button_mask&MOUSE_BUTTON_MASK_LEFT)):
			_picked=0
			_held_arrow=0
		if sliding and event.button_mask&MOUSE_BUTTON_MASK_LEFT: _adjust_at(mouse)
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	sliding = false
	if _picked!=0:
		_held_arrow = 0
		_picked = 0
	if not event.pressed: return
	_held_arrow = 0
	if CONFIRM.has_point(mouse): submit()
	elif CLOSE.has_point(mouse): _action(KEY_ESCAPE)
	elif direction!=0:
		_picked = direction
		var key := KEY_LEFT if direction<0 else KEY_RIGHT
		_action(key)
		if not ready_now():
			_held_arrow=key
			_hold_beat=.22
			_hold_elapsed=0.
	elif Rect2(40,110,674,233).has_point(mouse):
		sliding = area==0 or (area==1 and mouse.distance_to(Vector2(184,226))<=105.)
		if sliding or area==2: _adjust_at(mouse)
