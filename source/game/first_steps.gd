extends RefCounted
const Bindings = preload("res://game/keybindings.gd")
## Six measured stations in the same city used by the time trials.
## The instructor watches real body states and ground contact, not key presses.
const TITLES := ["跨过连桥", "跃过楼间空隙", "撑跃矮栏", "抓边翻上高台", "从横梁下穿过", "沿墙奔跑"]
const TIPS := [
	"鼠标转向，按 W 前进。沿桥穿过发光圆环。",
	"加速助跑，踩到黄箭头时按空格。",
	"正对矮栏，按住 W 和 E，跑近后自动撑跃。",
	"按住 W 和 E 靠近高台，抓稳后按空格。",
	"按住 W 助跑，靠近横梁前按住 C 滑过。",
	"沿左墙加速，贴近墙面后按空格。"
]
const NOTES := [
	"连桥不需要跳。计时路线中，圆环就是检查点。",
	"落地前按翻滚键；够不到屋顶就尝试抓边。",
	"矮栏可以直接翻过，不必停下再起跳。",
	"抓住屋檐时，可以向两侧横移或主动松手。",
	"速度不足时，可以蹲着通过。",
	"蹬墙跑时再跳一次，可以借力蹬离墙面。"
]
var active := false
var step := 0
var mastered := 0
var return_course := 0
var stations: Array[Vector3] = []
var aims: Array[Vector3] = []
var retry_count := 0
var next_pending := false
var _yard := Vector3.ZERO
var _vaulted := false
var _climbed := false
var _wall_time := 0.0
var _jumped := false
var _went_low := false
var _age := 0.0

func setup(city: Node3D, selected_course: int) -> void:
	active = true
	step = 0
	mastered = 0
	retry_count = 0
	return_course = selected_course
	_yard = city.call("roof_point", 0, 1)
	var bridge: Vector3 = city.call("roof_point", 0, 0)
	var gap: Vector3 = city.call("roof_point", 0, -1)
	stations = [
		city.get("spawn_point"), bridge + Vector3.BACK * 2.6,
		_yard + Vector3(4,0,5.5), _yard + Vector3(-3.74,0,3.5),
		_yard + Vector3(4.4,0,0.0), _yard + Vector3(-5.96,0,5.8)
	]
	aims = [
		bridge, gap, _yard + Vector3(4,0.82,1), _yard + Vector3(-3.74,1.60,-1.5),
		_yard + Vector3(4.4,1.65,-4), _yard + Vector3(-5.96,1.1,-3)
	]
	reset_attempt()

func reset_attempt() -> void:
	next_pending = false
	_vaulted = false
	_climbed = false
	_wall_time = 0.0
	_jumped = false
	_went_low = false
	_age = 0.0

func current_hint(actor: CharacterBody3D) -> String:
	var tip := _default_hint(actor)
	var markers := {"空格":"jump","Shift":"sprint","Ctrl":"crouch","W":"forward","A":"left","D":"right","E":"grab","C":"crouch","R":"restart"}
	var values := {}
	for key in markers:
		var dummy := "{%s}" % markers[key]
		tip = tip.replace(key,dummy)
		values[markers[key]] = Bindings.caption(markers[key])
	var sprint: String = Bindings.caption("sprint")
	var lead := ("点按 %s 切换疾跑" if bool(actor.call("get_comfort").get("toggle_sprint", true)) else "按住 %s 疾跑") % sprint
	if tip.begins_with("加速助跑") or tip.begins_with("沿左墙加速"):
		tip = lead + "，" + tip
	return tip.format(values)

func _default_hint(actor: CharacterBody3D) -> String:
	var state: String = actor.get("state")
	var offset := actor.global_position - stations[step]
	if state == "hang":
		return "已抓稳。按空格攀上去，或用 A / D 横移。"
	if state == "climb": return "正在翻上高台，等双脚站稳。"
	if state == "vault": return "做得好！顺势往前跑，直到落地。"
	if state == "wallrun": return "保持向前；再按一次空格可以蹬墙跳。"
	if step == 1 and -offset.z > 8.0 and -offset.z < 12.6 and actor.is_on_floor():
		return "现在按空格！保持向前，不要松开 W。"
	if step == 4 and -offset.z >= 1.5 and -offset.z <= 4.3:
		return "现在按住 C，保持向前，穿过横梁再松开。"
	if step == 5 and -offset.z >= 2.2 and -offset.z < 8.3 and actor.is_on_floor():
		return "现在起跳！保持疾跑并沿墙前进。"
	if _age > 4.0 and (absf(offset.x) > 1.7 or offset.z > 1.0):
		return "走偏了？按 R 回到练习起点，镜头会自动对准。"
	if retry_count >= 2 and step == 1:
		return "跑过第一排黄箭头再按空格，空中也要按住 W。"
	if retry_count >= 2 and step == 4:
		return "试试同时按住 W 和 C，直接蹲着穿过横梁。"
	if _age > 5.0 and step == 0 and -offset.z > 8.0:
		return "按住 W，一直跑到前方圆环内。"
	return TIPS[step]

func update(actor: CharacterBody3D, dt: float) -> String:
	_age += dt
	var state: String = actor.get("state")
	var pos := actor.global_position
	var local := pos - _yard
	var progress := stations[step].z - pos.z
	if pos.y < stations[step].y - 3.2: return "retry"
	if step >= 2 and (absf(pos.x - stations[step].x) > 3.5 or progress < -3.25): return "retry"
	match step:
		0:
			var d := pos - aims[0]
			if absf(d.y) < 2.4 and Vector2(d.x,d.z).length() < 2.5 and actor.is_on_floor(): return "pass"
			if progress > 30.0 or absf(pos.x) > 8.5: return "retry"
		1:
			if state in ["jump","hang","climb"]: _jumped = true
			if _jumped and pos.z <= -12.0 and absf(pos.x) < 8.3 and actor.is_on_floor(): return "pass"
			if progress > 29.0 or absf(pos.x) > 8.5: return "retry"
		2:
			if state == "vault": _vaulted = true
			if _vaulted and local.z < 0.65 and actor.is_on_floor() and state not in ["vault","fall","jump"] and absf(local.y) < 0.25: return "pass"
			if local.z < -2.3 or absf(local.x - 4.0) > 2.0: return "retry"
		3:
			if state == "climb": _climbed = true
			if _climbed and state != "climb" and local.y > 1.18 and local.z < -1.25: return "pass"
			if local.z < -3.0: return "retry"
		4:
			if state in ["slide","crouch"] and absf(local.x - 4.4) < 0.88 and absf(local.z + 4.0) < 0.50: _went_low = true
			if _went_low and local.z < -4.72: return "pass"
			if local.z < -5.45: return "retry"
		5:
			if state == "wallrun": _wall_time += dt
			if _wall_time > 0.13 or state == "wallkick": return "pass"
			if local.z < -5.80 or progress > 10.7: return "retry"
	return ""
