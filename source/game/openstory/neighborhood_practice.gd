extends RefCounted
const Keys = preload("res://game/keybindings.gd")
const NAMES := {
	"market_launch":"双旗起飞台","market_line_0":"染布廊空杆","market_line_1":"靛作空杆","market_line_2":"东浣坊空杆",
	"market_flight_0":"纸坊燕徽","market_flight_1":"刻印所燕徽","market_flight_2":"北岸燕徽",
	"east_lift":"东口客梯","east_drop":"东站房屋顶","bell_pad":"北环报站铃"
}
const LINE := ["market_line_0","market_line_1","market_line_2"]
const SWALLOW := ["market_flight_0","market_flight_1","market_flight_2"]
var d := 0
var enabled := 0
var laundry := 0
var rooftop_ms := 0
# The optional western loom is rebuilt with the district. Share only its
# two completed personal times, never an in-progress run or ribbon count.
const LOOM_KEYS := ["loom_red_ms", "loom_blue_ms"]
var loom_times := [0, 0]
var ridden := false
var dispatch := false
var dispatch_ms := -1
var step := 0
var _start_ride := 0
var _watch := 0.
var _glided := false
var _boarded := false
var _ringing := false
var _too_soon := false
var _last_goal := ""
var _wet_now := 0

func build(s) -> void:
	d = s.current
	enabled = 0
	for i in 3:
		if s.stage.anchors.has("visitor_%d"%i): enabled += 1
	if d==0:
		s.stage.anchor("market_launch",Vector3(71.15,20,-108.83))
		_apply_cloth(s,laundry)
		if s.stage.has_meta("v64_loom"):
			s.stage.get_meta("v64_loom").best = loom_times
	if d==2 and s.stage.anchors.has("east_drop"):
		var here: Vector3 = s.stage.anchors.east_drop
		var mark: Label3D = s.stage.sign("东站房 · 试车签收",here+Vector3.UP*1.65,Color("#ffe09f"),26)
		mark.hide()
		s.stage.marks.east_drop = mark

func reset() -> void:
	_watch = 0.
	_glided = false
	_boarded = false
	_ringing = false
	_too_soon = false
	_last_goal = ""
	step = 0

func load_state(c: ConfigFile) -> void:
	loom_times = [0, 0]
	for i in 2:
		var v = c.get_value("market",LOOM_KEYS[i],0)
		if typeof(v)==TYPE_INT and v>=1000 and v<=60000:
			loom_times[i] = v
	var flags = c.get_value("market","cloth",0)
	var clock = c.get_value("market","crossing_ms",0)
	var error = c.get_value("station","bell_ms",-1)
	laundry = flags&7 if typeof(flags)==TYPE_INT else 0
	rooftop_ms = clampi(clock,0,86400000) if typeof(clock)==TYPE_INT else 0
	ridden = c.get_value("station","ride",false)==true
	dispatch = c.get_value("station","dispatch",false)==true
	dispatch_ms = clampi(error,-1,1600) if typeof(error)==TYPE_INT else -1

func save_state(c: ConfigFile) -> void:
	for i in 2:
		if loom_times[i]>0: c.set_value("market",LOOM_KEYS[i],loom_times[i])
	c.set_value("market","cloth",laundry)
	c.set_value("market","crossing_ms",rooftop_ms)
	c.set_value("station","ride",ridden)
	c.set_value("station","dispatch",dispatch)
	c.set_value("station","bell_ms",dispatch_ms)

func earned(i: int) -> bool:
	if d==0: return laundry==7 if i==0 else rooftop_ms>0
	if d==2: return ridden if i==0 else dispatch
	return false

func _cloth_count() -> int:
	return int(bool(laundry&1))+int(bool(laundry&2))+int(bool(laundry&4))

func result(i: int) -> String:
	if d==0:
		if i==0: return "已挂 %d/3 块  /  可任选先后"%_cloth_count()
		return "最快 %.2f 秒"%(rooftop_ms*.001) if rooftop_ms else "踩两枚燕徽，展翼落到第三枚"
	if i==0: return "客梯通过试乘" if ridden else "乘梯上行，到东站房签收"
	return "最小误差 %.2f 秒"%(dispatch_ms*.001) if dispatch_ms>=0 else "高架快车通过时再鸣铃"

func suggestion(i: int) -> String:
	var e := Keys.caption("grab")
	if d==0:
		if i==0: return "从挂蓝布的斜坡上房，找染布廊、靛作和东浣坊屋顶的空杆。站稳按 %s 挂布，顺序不限，已挂的布不会掉。"%e
		return "踩纸坊燕徽起跑，向北攀上刻印所，踩第二枚后斜跳上双旗台。落地向右前方转，朝钟楼展翼。到北岸屋顶，再踩最后一枚燕徽。落到街面或复位，回首枚重新起步。"
	if i==0: return "两处机房通电后，站到东口四柱中间 1.5 秒。到顶向东出梯，向南过斜桥，左转跳上站房按 %s。若台面在头顶，先走出四柱等它下来。"%e
	return "过北环灯闸，从灯闸后下桥右转，跨巷攀上铜台。按 %s 通知高架快车发车。灯由琥珀色转青时再按 %s 送行。看高架车头过金色倒三角，前后 1.5 秒都算，错过可重试。"%[e,e]

func _apply_cloth(s, bits: int) -> void:
	if s.stage.has_meta("market_laundry"): s.stage.get_meta("market_laundry").call(bits)

func _rides(s) -> int:
	return int(s.stage.get_meta("east_lift_ready").call()) if s.stage.has_meta("east_lift_ready") else 0

func _train(s) -> Dictionary:
	if s.stage.has_meta("station_train"): return s.stage.get_meta("station_train").call()
	return {}

func start(s, i: int) -> void:
	reset()
	if d==0 and i==0:
		_wet_now = laundry
		_apply_cloth(s,laundry)
	if d==2 and i==0: _start_ride = _rides(s)

func targets(s, i: int) -> Array:
	if i<0: return []
	if d==0:
		if i==1:
			if step==2 and not _boarded: return ["market_launch",SWALLOW[2]]
			return [SWALLOW[step]]
		var open := []
		for j in 3:
			if not _wet_now&(1<<j): open.append(LINE[j])
		if _last_goal=="" or _last_goal not in open:
			var best := INF
			for id in open:
				var span: float = s.p.global_position.distance_squared_to(s.stage.anchors[id])
				if span<best:
					best = span
					_last_goal = id
		if _last_goal in open:
			open.erase(_last_goal)
			open.push_front(_last_goal)
		return open
	if d==2: return ["east_lift" if step==0 else "east_drop"] if i==0 else ["bell_pad"]
	return []

func may_use(i: int, id: String) -> bool:
	if d==0 and i==0 and id in LINE: return not _wet_now&(1<<LINE.find(id))
	if d==2 and i==0 and id=="east_drop": return true
	return d==2 and i==1 and id=="bell_pad"

func prompt(i: int, id: String) -> String:
	if not may_use(i,id): return ""
	var key := Keys.caption("grab")
	if d==0: return key+"  挂蓝布  ·  "+str(NAMES[id]).trim_suffix("空杆")
	if i==0: return key+"  签收试车单" if step==1 else key+"  查看试车要求"
	return key+"  鸣铃送行" if _ringing else key+"  通知高架快车发车"

func use(s, hub, id: String) -> void:
	if d==0:
		_wet_now |= 1<<LINE.find(id)
		laundry |= _wet_now
		_apply_cloth(s,laundry)
		_last_goal = ""
		s.nav.reached(id)
		if _wet_now==7: hub._win(s,"蓝布迎风 · 三块都晾好了")
		else:
			s._persist()
			s.ui.toast("挂好了 · 再找下一处空杆")
			s.game.get("sound").play_event("checkpoint")
		return
	if id=="east_drop":
		if step==0:
			s.ui.toast("先从东口四柱中间搭客梯上来")
			return
		ridden = true
		hub._win(s,"站房签收 · 客梯可开放")
		return
	if not _ringing:
		if not s.stage.has_meta("call_train"):
			s.ui.toast("列车尚未就绪")
			return
		s.stage.get_meta("call_train").call()
		_ringing = true
		_too_soon = false
		s.game.get("sound").play_event("checkpoint")
		return
	var train := _train(s)
	if not train.get("running",false): return
	var left := float(train.get("remaining",100.))
	if absf(left)<=1.5:
		dispatch = true
		var ms := roundi(absf(left)*1000.)
		if dispatch_ms<0 or dispatch_ms>ms: dispatch_ms = ms
		hub._win(s,"铃响了 · 相差 %.2f 秒"%(ms*.001))
	elif left>1.5 and not _too_soon:
		_too_soon = true
		s.ui.toast("早了 · 还有机会")

func fall(s, i: int) -> void:
	if d==0 and i==1 and step>0:
		reset()
		if s.nav.marked_id() in SWALLOW or s.nav.marked_id()=="market_launch": s.nav.clear_mark()

func _run_roofs(s, hub, dt: float, pos: Vector3) -> void:
	if step>0:
		_watch += dt
		if pos.y<3.8:
			fall(s,1)
			s.ui.toast("落到街面 · 从纸坊燕徽再来")
			return
	if step==2:
		if s.feet_planted() and pos.x>=65.6 and pos.x<=76.6 and pos.z>=-111.6 and pos.z<=-102.8 and absf(pos.y-20.)<.52:
			_boarded = true
			s.nav.reached("market_launch")
		if _boarded and s.p.glide.active and pos.z< -114.: _glided = true
		if not _glided: return
	if not s.feet_planted(): return
	var target: Vector3 = s.stage.anchors[SWALLOW[step]]
	var gap := pos-target
	var rad := 3. if step==2 else 2.5
	if gap.y<-.25 or gap.y>1.6 or gap.x*gap.x+gap.z*gap.z>rad*rad: return
	s.nav.reached(SWALLOW[step])
	if step<2:
		step += 1
		s.game.get("sound").play_event("checkpoint")
	else:
		var ms := maxi(1,roundi(_watch*1000.))
		rooftop_ms = ms if rooftop_ms==0 else mini(ms,rooftop_ms)
		hub._win(s,"纸坊赶钟 · %.2f 秒"%(ms*.001))

func tick(s, hub, dt: float, at: Vector3) -> void:
	var i: int = hub.active
	if d==0:
		if i==1: _run_roofs(s,hub,dt,at)
		return
	if i==0 and step==0:
		if _rides(s)>_start_ride:
			step = 1
			s.nav.reached("east_lift")
			s.ui.toast("到顶 · 向东出梯，过南边斜桥")
			s.game.get("sound").play_event("checkpoint")
	elif i==1 and _ringing:
		var train := _train(s)
		if not train.get("running",false):
			_ringing = false
			s.ui.toast("错过了 · 在原地再发一趟")

func caption(s, i: int) -> String:
	if d==0:
		if i==0: return "蓝布迎风  /  还剩 %d 块"%targets(s,i).size()
		if step==0: return "纸坊赶钟  /  从第一枚燕徽出发"
		if step==1: return "燕徽 1/3  ·  不落街面  %.1f 秒"%_watch
		if not _glided: return "燕徽 2/3  ·  双旗台展翼  %.1f 秒"%_watch
		return "燕徽 2/3  ·  落到北岸  %.1f 秒"%_watch
	if i==0: return "试车  /  到四柱正中乘客梯" if step==0 else "试车  /  到东站房签收"
	if not _ringing: return "鸣铃过站  /  去北环报站铃台"
	var t := _train(s)
	var seconds := float(t.get("remaining",100.))
	var direction := str(t.get("direction",""))
	if absf(seconds)<=1.5: return "%s  ·  现在鸣铃！  %s"%[direction,Keys.caption("grab")]
	return "%s  ·  %.1f 秒后到站"%[direction,seconds] if seconds>0. else "快车已过，等下一趟"
