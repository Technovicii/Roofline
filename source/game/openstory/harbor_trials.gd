extends RefCounted
## Voluntary practice. Persistent records use actual stable landings and real
## district mechanics; no hidden measurement while nobody has opted in.
const Cast = preload("res://game/v6_cast.gd")
const Keys = preload("res://game/keybindings.gd")
const Street = preload("res://game/openstory/neighborhood_practice.gd")
const IDS := ["visitor_0","visitor_1","visitor_2"]
const NAMES := [["蓝布迎风","纸坊赶钟"],["风筝试飞","黄帆寻铃","三环过船"],["陪乘试车","鸣铃过站"]]
const HOUSES := [["蓝染坊","纸坊南街"],["西岸风筝铺","北堤船票茶馆","东岸修船坞"],["东梯广场","北环天桥"]]
const TALES := [
	["三块布迎风抖开。沈青说，黑白燕子要分两次印，挂高才能看清翅膀有没有对齐。","小满把你的落脚点画进跑信员的手册。下回水涨到桥头，还有人能把信送到对岸。"],
	["阮姨收起卷尺，在你停下的位置扎了朵红花。明天，孩子们就能沿着那一排花放风筝。","风铃一响，北堤的茶馆就知道晚船靠岸了。热茶正等着最后一个下船的人。","你踩过的三个铜环，正是工人们抬着工具箱过船时最怕打滑的地方。船匠决定在这儿铺麻绳。"],
	["客梯开放了。第一位上车的旅客没带行李，只牵着一个走不稳的孩子。","对面的值班员听到铃声，摇了两下绿旗。列车没有停，但窗里也有人冲你挥手。"]]
const ACTIVITY := [[&"workbench",&"watch"],[&"workbench",&"ledger",&"workbench"],[&"watch",&"relay"]]
const ART := [["Qing","Man"],["Ruan","Lu","Jiang"],["Qin","Xie"]]
const STATURE := [[1.722,1.625],[1.578,1.670,1.820],[1.720,1.785]]
static func model_path(d: int, i: int) -> String:
	return "res://assets/v64/workers/%s.glb"%ART[d][i]

const PLACES := {"kite_west":"西崖观风台","ring_0":"东端铜环","ring_1":"船舱铜环","ring_2":"西端铜环"}
const BELL := Vector3(-75,10.8,-109)
const RINGS := [Vector3(150,5.88,2),Vector3(130,6.87,2),Vector3(111,5.7,2)]
var street := Street.new()
var active := -1
var page := 0
var record_cm := 0
var found_bell := false
var deck_ms := 0
var _landing := 0
var _origin := -1
var _step := 0
var _time := 0.
var _approach := INF
var _trend := ""
var _bell: Node3D

func build(s) -> void:
	stop()
	page = 0
	street.build(s)
	var st = s.stage
	for i in enabled():
		var id: String = IDS[i]
		if not st.anchors.has(id): continue
		var npc: Dictionary = s.data().npcs[id]
		var actor := Cast.make(str(npc.model),model_path(s.current,i),STATURE[s.current][i])
		actor.call("set_district_role",ACTIVITY[s.current][i])
		actor.position = st.anchors[id]
		actor.rotation.y = [[2.72,2.48],[-1.2,PI,.97],[2.77,2.54]][s.current][i]
		st.add_child(actor)
		st.residents[id] = actor
		var mark: Label3D = st.sign(npc.name,actor.position+Vector3.UP*(float(actor.get("height_m"))+.22),Color("#f9f5e9"),31)
		st.marks[id] = mark
		mark.hide()
	if s.current!=1: return
	st.anchor("kite_west",Vector3(-162,11.4,4))
	for i in 3: st.anchor("ring_%d"%i,RINGS[i])
	_bell = st.prop("res://assets/v64/post/TeaBell.glb",BELL)

func load_state(c: ConfigFile) -> void:
	stop()
	street.load_state(c)
	var cm = c.get_value("harbor","flight_cm",0)
	var ms = c.get_value("harbor","deck_ms",0)
	record_cm = clampi(cm,0,5000000) if typeof(cm)==TYPE_INT else 0
	deck_ms = clampi(ms,0,86400000) if typeof(ms)==TYPE_INT else 0
	found_bell = c.get_value("harbor","bell",false)==true

func save_state(c: ConfigFile) -> void:
	street.save_state(c)
	c.set_value("harbor","flight_cm",record_cm)
	c.set_value("harbor","deck_ms",deck_ms)
	c.set_value("harbor","bell",found_bell)

func title(i: int) -> String: return NAMES[street.d][i]
func house(i: int) -> String: return HOUSES[street.d][i]
func tale(i: int) -> String: return TALES[street.d][i]
func enabled() -> int: return street.enabled

func earned(i: int) -> bool:
	if street.d!=1: return street.earned(i)
	return [record_cm>=2400,found_bell,deck_ms>0][i]

func count() -> int:
	var n := 0
	for i in enabled(): n += int(earned(i))
	return n

func result(i: int) -> String:
	if street.d!=1: return street.result(i)
	if i==0:
		var rank := "金" if record_cm>=6000 else ("银" if record_cm>=4500 else ("铜" if record_cm>=2400 else "未达标"))
		return "最远跨度 %.2f m  /  %s"%[record_cm*.01,rank] if record_cm>0 else "铜 24 m  /  银 45 m  /  金 60 m"
	if i==1: return "风铃已响" if found_bell else "登顶后操作实物风铃"
	return "最快 %.2f 秒"%(deck_ms*.001) if deck_ms else "任一端起步，过舱顶，到对岸"

func suggestion(i: int) -> String:
	if street.d!=1: return street.suggestion(i)
	if i==0: return "算第一次开翼到落稳的水平直线距离，绕圈不累加。西崖往东偏南试飞；冲金牌可从 02 号吊机往南飞，过 60 米按 %s 减速。"%Keys.caption("back")
	if i==1: return "北堤茶馆以西，屋顶挂着黄三角帆。西侧木坡上去两跳一攀，也可从南侧登高。站稳后按交互键操作铜铃，照谱发出长短信号。"
	return "从东岸木坡登高，找三个铜环。先踩任一端，再踩船舱顶，最后到对岸。中间垫脚台可以踩，掉下街面就从任一端再来。"

# No forced line for free flight or bell finding. The ship can be
# traversed from either end, so a next landing exists only after takeoff.
func bearing(s) -> String:
	if active<0: return ""
	if s.current==1:
		if active!=2 or _step==0: return ""
		return "ring_1" if _step==1 else "ring_%d"%(2-_origin)
	var goals: Array = street.targets(s,active)
	return "" if goals.is_empty() else str(goals[0])

func chart_points(s) -> Array:
	if active!=page: return []
	if s.current!=1: return street.targets(s,active)
	if active==0: return ["kite_west","harbor_winch"]
	if active==2:
		if _step==0: return ["ring_0","ring_2","ring_1"]
		return ["ring_1","ring_%d"%(2-_origin)] if _step==1 else ["ring_%d"%(2-_origin)]
	return []

func stop_label() -> String:
	return "结束试飞" if active==0 and earned(0) and street.d==1 else "停止挑战"

func show(s, i: int) -> void:
	if enabled()==0: return
	s.nav.reset()
	page = clampi(i,0,enabled()-1)
	s.nav.panel = 2
	s.open_journal(true)

func follow(s) -> void:
	if not s.stage.anchors.has(IDS[page]): return
	s.nav.focus(IDS[page],s.stage.anchors[IDS[page]])
	s.resume()

func flight_mark(s, id: String) -> void:
	if active!=0 or s.current!=1 or not id in ["kite_west","harbor_winch"]: return
	if not s.stage.anchors.has(id): return
	s.nav.focus(id,s.stage.anchors[id])
	s.resume()

func hint(s) -> void:
	if active!=1 or s.current!=1: return
	s.nav.focus("@pin",BELL)
	s.resume()

func talk(s, id: String) -> void:
	var i := IDS.find(id)
	var who: Dictionary = s.data().npcs[id]
	page = i
	s.nav.reached(id)
	s._face = id
	s.stage.face_resident(id,s.p.global_position)
	s._modal("dialog")
	s._portrait(id)
	var lines := str(who.done if earned(i) else who.first)
	if active==i: lines = str(who.active)
	elif street.d==1 and i==0 and record_cm>=6000:
		var vane: Node = s.stage.get_node_or_null("TwinLeaf")
		if vane:
			match int(vane.get("lifted")):
				0: lines = "北堤双叶台有两片铜叶。从灯塔和 02 号吊机各飞到台上一次，看看能不能让它们一起展开。"
				1: lines = "从灯塔飞来的那片展开了！再从 02 号吊机朝西飞，按住前进，离台心十米左右收翼。"
				2: lines = "吊机那片展开了。再从红白灯塔朝西偏南飞，过半程松开前进，先别收翼。"
				3: lines = "你把两片铜叶都打开了。今天不用卷尺了，孩子们一抬头就知道风从哪边来。"
	lines += "\n"+result(i)
	var actions := []
	if street.d==2 and i==0 and not (int(s.marks[2][0])&s.DONE):
		lines = "客梯还没电。帮顾伯接通红炉厂和青钟厅的两路电，我再请你试乘。"
		actions.append({"label":"查看供电委托","action":func():s.track(0),"strong":true})
		actions.append({"label":"继续探索","action":s.resume})
	elif street.d==0 and i==0 and earned(0):
		actions.append({"label":"继续探索","action":s.resume,"strong":true})
	elif active==i:
		actions.append({"label":"继续挑战","action":s.resume,"strong":true})
		actions.append({"label":stop_label(),"action":func():finish(s)})
	elif s._replay_job>=0:
		lines += "\n先结束重送练习，再来挑战吧。"
		actions.append({"label":"继续运送","action":s.resume,"strong":true})
	else:
		var start_label := "再试一次" if earned(i) else "开始挑战"
		if active>=0: start_label = "改做这个挑战"
		actions.append({"label":start_label,"action":func():start(s,i),"strong":true})
		actions.append({"label":"先不参加","action":s.resume})
	s.ui.dialog(str(who.name),str(who.role)+"  /  "+title(i),lines,actions)

func start(s, i: int) -> void:
	if i<0 or i>=enabled() or s._replay_job>=0: return
	if street.d==2 and i==0 and not (int(s.marks[2][0])&s.DONE): return
	stop()
	page = i
	active = i
	street.start(s,i)
	_landing = int(s.p.glide.last_landing.get("count",0))
	s.nav.reset()
	s.nav.panel = 2
	s.resume()
	s.ui.toast("已开始 · "+title(i)+"   Tab 查看提示")

func finish(s) -> void:
	_clear_pin(s)
	stop()
	s.resume()
	s.ui.toast("挑战已停止 · 最佳成绩保留")

func reset_deck() -> void:
	_origin = -1
	_step = 0
	_time = 0.

func stop() -> void:
	street.reset()
	active = -1
	_approach = INF
	_trend = ""
	reset_deck()

func _clear_pin(s) -> void:
	var id: String = s.nav.marked_id()
	if id in street.NAMES or id in PLACES or (id=="@pin" and s.nav.custom==BELL):
		s.nav.clear_mark()
	elif active==0 and s.current==1 and s.nav.panel==2 and id=="harbor_winch":
		s.nav.clear_mark()

func _win(s, headline: String) -> void:
	_clear_pin(s)
	stop()
	s._persist()
	s.game.get("sound").play_event("collectible")
	s.ui.toast(headline)

func _flight(s) -> void:
	var item: Dictionary = s.p.glide.last_landing
	var n := int(item.get("count",0))
	if n<=_landing: return
	_landing = n
	# A kite's line must reach the landing, not trace every turn.
	# Measure horizontal displacement from the first opening, not air time
	# or total distance. A failed or interrupted flight creates no landing.
	var measured := floori(float(item.get("span",0.))*100.)
	var previous := record_cm
	record_cm = maxi(previous,measured)
	if measured>=6000:
		_win(s,"试飞金牌 · %.2f m"%(measured*.01))
		return
	if previous!=record_cm: s._persist()
	if measured>=2400:
		var label := "试飞银牌" if measured>=4500 else "试飞铜牌"
		s.ui.toast("%s · %.2f m   Tab 可结束"%[label,.01*measured])
		s.game.get("sound").play_event("checkpoint")
	elif measured>50:
		s.ui.toast("跨度 %.2f m · 再试一次"%(.01*measured))

func _ring_at(pos: Vector3) -> int:
	for i in 3:
		var delta: Vector3 = pos-RINGS[i]
		if absf(delta.y)<=.38 and delta.x*delta.x+delta.z*delta.z<=3.0625: return i
	return -1

func _deck(s, dt: float, pos: Vector3) -> void:
	if _origin>=0:
		_time += dt
		if pos.y<.82:
			reset_deck()
			s.ui.toast("脚下落空 · 从任一端重试")
			return
	if not s.feet_planted(): return
	var ring := _ring_at(pos)
	if ring<0: return
	s.nav.reached("ring_%d"%ring)
	if _origin<0:
		if ring==1: return
		_origin = ring
		_step = 1
		s.game.get("sound").play_event("checkpoint")
	elif _step==1 and ring==_origin:
		_time = 0.
	elif _step==1 and ring==1:
		_step = 2
		s.game.get("sound").play_event("checkpoint")
	elif ring==2-_origin:
		if _step==2:
			var ms := maxi(1,roundi(_time*1000.))
			if deck_ms==0 or ms<deck_ms: deck_ms = ms
			_win(s,"三环过船 · %.2f 秒"%(.001*ms))
		else:
			_origin = ring
			_time = 0.
			s.ui.toast("没踩中舱顶 · 就在这端重来")
	elif _step==2 and ring==_origin:
		_step = 1
		_time = 0.
		s.ui.toast("回到起点 · 重新计时")

func tick(s, dt: float, pos: Vector3) -> void:
	if s.current!=1:
		street.tick(s,self,dt,pos)
	elif active==0: _flight(s)
	elif active==1:
		var gap := BELL-pos
		var metres := Vector2(gap.x,gap.z).length()
		if absf(_approach-metres)>.8:
			if is_finite(_approach): _trend = "近了" if metres<_approach else "远了"
			_approach = metres
	elif active==2: _deck(s,dt,pos)

func signal_bell(s) -> void:
	if active!=1 or s.current!=1 or not is_instance_valid(_bell):return
	found_bell = true
	_win(s,"黄帆楼 · 铜铃发出了回令")

func caption(s) -> String:
	if s.current!=1: return street.caption(s,active)
	if active==0:
		var air := bool(s.p.glide.measuring)
		var current := floori(float(s.p.glide.span)) if air else floori(.01*record_cm)
		if not air and record_cm>=2400: return "已达标 %.2f m   /   Tab 停止"%(.01*record_cm)
		return "%s %d m   /   铜 24  银 45  金 60"%["跨度" if air else "最远",current]
	if active==1:
		var shift: Vector3 = BELL-s.p.global_position
		return "寻铃 %s   %.0f m   高差 %+.0f m"%[_trend,Vector2(shift.x,shift.z).length(),shift.y]
	if _step==0: return "三环过船  /  站上东西任一端铜环"
	var next := "踩船舱顶" if _step==1 else ("到西端" if _origin==0 else "到东端")
	return "铜环 %d/3   %s   %.1f 秒"%[_step,next,_time]
