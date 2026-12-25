extends Control
const BRASS := Color("#ffd487")
const GREEN := Color("#8de3bd")
const HAZE := Color("#b3c6ca")
const FACE := Color("#071620de")
const F = preload("res://assets/ui-font.otf")
var point := Vector3.ZERO
var caption := ""
var detail := ""
var handle := ""
var active := false
var runner: CharacterBody3D
var _last_yaw := INF
var _near := false
var _range := 0
var _dy := 0
var _vertical := ""
var _bearing := 0.
var _accent := BRASS
var _entrance := Vector3.INF
var _at_entrance := false
var _at_wall := false
var _frame: StyleBoxFlat
var _text_cache := [{},{}]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(303.,76.)
	_frame = StyleBoxFlat.new()
	_frame.set_corner_radius_all(12)
	_frame.set_border_width_all(1)
	_frame.bg_color = FACE
	_frame.border_color = Color("#9dbbc649")
	process_mode = Node.PROCESS_MODE_PAUSABLE

func follow(who: CharacterBody3D, key: String, title: String, goal: Vector3, sub: String, action: bool, accent: Color, entrance := Vector3.INF) -> void:
	runner = who
	if handle!=key or point!=goal or _entrance!=entrance:
		_at_wall = false
		_last_yaw = INF
		_at_entrance = false
		_entrance = entrance
	if handle!=key or point!=goal or _near!=action or caption!=title or detail!=sub or _accent!=accent: _last_yaw = INF
	handle = key
	point = goal
	caption = title
	detail = sub
	_near = action
	active = key!=""
	_accent = accent
	_sample()

func _process(_dt: float) -> void:
	if active and is_visible_in_tree(): _sample()

func _sample() -> void:
	if not is_instance_valid(runner): return
	var v := point-runner.global_position
	var yaw := float(runner.get("yaw"))
	var dy := roundi(v.y)
	var distance := Vector2(v.x,v.z).length()
	var r := roundi(distance)
	# A floor can separate the runner from the actual target in either
	# direction. At an authored entrance don't send them back to its map pin.
	# Separate enter/release bands avoid flicker on stairs and ramp edges.
	var blocked := _entrance.is_finite() and not _near and absf(v.y)>=(2.6 if _at_wall else 3.2) and distance<=(13. if _at_wall else 11.8)
	var arrival := false
	if blocked:
		var access := _entrance-runner.global_position
		arrival = absf(access.y)<=(2.2 if _at_entrance else 1.75) and Vector2(access.x,access.z).length()<=(4.1 if _at_entrance else 3.15)
	if blocked!=_at_wall or arrival!=_at_entrance:
		_last_yaw = INF
		_at_wall = blocked
		_at_entrance = arrival
	var a := wrapf(atan2(v.x,-v.z)+yaw,-PI,PI)
	if _last_yaw!=INF and dy==_dy and r==_range and absf(a-_bearing)<.004: return
	_bearing = a
	_range = r
	_dy = dy
	_last_yaw = yaw
	_vertical = ("上方 %d m"%dy if dy>0 else "下方 %d m"%-dy) if abs(dy)>1 else "同层"
	queue_redraw()

func _draw() -> void:
	if not active: return
	draw_style_box(_frame,Rect2(Vector2.ZERO,size))
	var c := Vector2(38.,size.y*.5)
	draw_circle(c,23.,Color("#8daebc66"),false,1.25,true)
	for step in 12:
		var v := Vector2.UP.rotated(step*PI/6.)
		draw_line(c+v*22.,c+v*(17.5 if step%3==0 else 20.),Color("#b6c7d094"),1.2,true)
	if _near or _range<2: draw_circle(c,7.,GREEN if _near else _accent,true,-1.,true)
	else:
		var f := Vector2.UP.rotated(_bearing)
		var side := f.orthogonal()
		draw_colored_polygon(PackedVector2Array([c+f*16.,c-f*9.+side*8.3,c-f*5.,c-f*9.-side*8.3]),_accent)
	_label(0,caption,Vector2(76,33),18,_accent,size.x-87.)
	_label(1,_secondary_line(),Vector2(76,56),15,HAZE,size.x-87.)

func _secondary_line() -> String:
	if handle=="@pin": return "%d m  /  仅标方向"%_range
	if _near: return "已到达  /  "+detail
	if _at_wall: return _vertical+("  /  入口附近" if _at_entrance else "  /  Tab 看入口")
	if _range<=1: return _vertical+"  /  "+detail
	return "%d m    %s  /  %s"%[_range,_vertical,detail]

func _label(slot: int, words: String, where: Vector2, px: int, color: Color, wide: float) -> void:
	# The arrow follows camera yaw every frame. Shaping measurements only
	# depend on a new line of text or a changed width, not on that rotation.
	var entry: Dictionary = _text_cache[slot]
	if entry.get("words")!=words or entry.get("wide")!=wide:
		var width := F.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		entry["words"] = words
		entry["wide"] = wide
		entry["font_size"] = px if width<=wide else maxi(12,floori(px*wide/width))
	draw_string(F,where,words,HORIZONTAL_ALIGNMENT_LEFT,wide,int(entry.font_size),color)
