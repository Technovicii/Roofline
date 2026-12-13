extends CanvasLayer
## Local manifest, pause / navigation chart, courier HUD and itemised pay slip.
## Canvas coordinates scale at a fixed aspect, keeping click targets aligned.
const Navigator = preload("res://game/dispatch/navigator.gd")
const Keys = preload("res://game/keybindings.gd")
const Book = preload("res://game/dispatch/catalog.gd")
const Rules = preload("res://game/dispatch/session.gd")
const FONT = preload("res://assets/ui-font.otf")
const SIZE := Vector2(1220,684)
const INK := Color("08171f")
const BACK := Color("102631")
const HIGH := Color("1b3845")
const EDGE := Color("335462")
const TEXT := Color("faf5e8")
const SUB := Color("afcad1")
const MUTE := Color("8baab3")
const CYAN := Color("77ecd9")
const GOLD := Color("ffbe73")
const WARN := Color("ff907c")
const NIGHT := Color("071923e8")
const WAIT := Rules.WAIT
const LOAD := Rules.LOAD
const SENT := Rules.SENT
const ACTIONS := {"go":"开始接单","menu":"主界面","resume":"继续跑","bank":"现在收班","retry":"重跑本班","next":"下一班","board":"换班次"}
var d
var mode := ""
var nav := Navigator.new()
var s := Control.new()
var veil := ColorRect.new()
var hover := ""
var hit := {}
var _age := 0.0
var _redraw_time := 0.0
var _selected_order := 0
var _last_index := -1

func setup(director: Node) -> void:
	d = director
	nav.setup(d.game.city)
	name = "Waybill"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 14
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	s.size = SIZE
	s.name = "Manifest"
	add_child(s)
	s.draw.connect(_draw)
	s.gui_input.connect(_mouse)
	s.mouse_exited.connect(_unhover)
	get_viewport().size_changed.connect(_resize)
	close()

func _resize() -> void:
	var vs := get_viewport().get_visible_rect().size
	var zoom := minf(vs.x/SIZE.x,vs.y/SIZE.y)
	s.scale = Vector2.ONE * zoom
	s.position = (vs-SIZE*zoom)*.5
	veil.size = vs
	s.queue_redraw()

func swap(section: String) -> void:
	mode = section
	_age = 0.0
	hover = ""
	hit.clear()
	_selected_order = 0
	_last_index = d.index
	s.mouse_default_cursor_shape = Control.CURSOR_ARROW
	veil.color = Color("06151bf5") if mode=="select" else Color("05141eea")
	veil.visible = mode!="play"
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE if mode=="play" else Control.MOUSE_FILTER_STOP
	show()
	_resize()

func close() -> void:
	mode = ""
	hit.clear()
	hide()

func refresh() -> void:
	if _last_index!=d.index:
		_last_index=d.index
		_selected_order=0
	s.queue_redraw()

func _process(dt: float) -> void:
	if not visible or d.game.settings_open(): return
	if d.reduced():
		_age = .8
		return
	_age += dt
	_redraw_time -= dt
	if _redraw_time<=0 and mode!="play":
		_redraw_time = .05
		s.queue_redraw()

func _unhover() -> void:
	if hover.is_empty(): return
	hover = ""
	s.mouse_default_cursor_shape = Control.CURSOR_ARROW
	refresh()

func _mouse(event: InputEvent) -> void:
	if mode=="play" or d.game.settings_open() or d.game.phase=="guide": return
	if event is InputEventMouseMotion:
		hover = _pick(event.position)
		if mode=="select" and hover.begins_with("inspect:"):
			_selected_order = int(hover.get_slice(":",1))
		s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not hover.is_empty() else Control.CURSOR_ARROW
		refresh()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var id := _pick(event.position)
		if id.is_empty(): return
		s.accept_event()
		if id.begins_with("inspect:"):
			_selected_order = int(id.get_slice(":",1))
			refresh()
		else: d.command(id)

func _pick(point: Vector2) -> String:
	for id in hit:
		if hit[id].has_point(point): return id
	return ""

func _rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	s.draw_rect(Rect2(x,y,w,h),c)

func _line(a: Vector2,b: Vector2,c: Color,w: float=1.0) -> void:
	s.draw_line(a,b,c,w,true)

func _text(st: String,x: float,y: float,px: int,c: Color=TEXT,maxw: float=0.0,align: int=0) -> void:
	# y is the baseline. Scale long rebound key captions before clipping.
	var size := px
	if maxw>0:
		var width := FONT.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if width>maxw: size = maxi(11,floori(px*maxw/width))
	s.draw_string(FONT,Vector2(x,y),st,align as HorizontalAlignment,maxw if maxw>0 else -1.0,size,c)

func _center(st: String,x: float,y: float,px: int,c: Color=TEXT,w: float=120.0) -> void:
	_text(st,x-w*.5,y,px,c,w,HORIZONTAL_ALIGNMENT_CENTER)

func _right(st: String,x: float,y: float,px: int,c: Color=TEXT,w: float=170.0) -> void:
	_text(st,x-w,y,px,c,w,HORIZONTAL_ALIGNMENT_RIGHT)

func _box(r: Rect2,col: Color=EDGE) -> void:
	s.draw_rect(r,col,false,1.0)

func _seal(p: Vector2,large: bool,c: Color) -> void:
	var k := 1.0 if large else .65
	for i in 3:
		var v := p + Vector2(i*9.6*k,0)
		s.draw_colored_polygon(PackedVector2Array([v,v+Vector2(8,0)*k,v+Vector2(20,-24)*k,v+Vector2(12,-24)*k]),c)

func _badge(pos: Vector2,id: String,kind: int,r: float=11.0,highlight: bool=false) -> void:
	var color := CYAN if kind==WAIT else (GOLD if kind==LOAD else MUTE)
	if highlight:
		if kind==WAIT: _box(Rect2(pos-Vector2.ONE*(r+3),Vector2.ONE*(2*r+6)),TEXT)
		else: s.draw_arc(pos,r+4,0,TAU,32,TEXT,1.8,true)
	if kind==WAIT:
		s.draw_rect(Rect2(pos-Vector2.ONE*(r+1.6),Vector2.ONE*(2*r+3.2)),INK)
		s.draw_rect(Rect2(pos-Vector2.ONE*r,Vector2.ONE*(2*r)),color)
	else:
		s.draw_circle(pos,r+1.6,INK,true,-1,true)
		s.draw_circle(pos,r,color,true,-1,true)
	_center(id,pos.x,pos.y+r*.48,roundi(r*1.33),INK,32)

func _header(title: String,detail: String,tint: Color) -> void:
	_seal(Vector2(30,64),true,tint)
	_text(title,88,67,34)
	_text(detail,280,63,16,SUB,540)
	var count := 0
	for row in d.ledger.records.values():
		if row.sweep>0: count += 1
	_right("本机全送   %02d  /  %02d" % [count,d.plans.size()],1190,61,16,CYAN,252)
	_rect(30,88,1160,1,EDGE)
	_rect(30,87,205,3,tint)

func _buttons() -> void:
	var ids: Array = d.options()
	var total := ids.size()
	var right := 1190.0
	for i in range(total-1,-1,-1):
		var id: String = ids[i]
		var focus: bool = d._focus==i
		var r := Rect2(right-(188 if focus else 137),599,188 if focus else 137,54)
		right = r.position.x - 10
		hit[id] = r
		var tint := GOLD if id=="bank" else CYAN
		s.draw_rect(r,tint if focus else (HIGH if hover==id else BACK))
		_box(r,tint if hover==id or focus else EDGE)
		var label: String = ACTIONS[id]
		if focus: label = "Enter   /   "+label
		_center(label,r.get_center().x,633,18,INK if focus else TEXT,r.size.x-16)
	if mode=="select": _text("↑ ↓  选择班次       Esc  主界面",30,634,16,SUB,470)
	else: _text("← →  选择       Esc  "+("继续跑" if mode=="pause" else "换班次"),30,634,16,SUB,430)

func _draw() -> void:
	if mode.is_empty() or not d.active: return
	hit.clear()
	match mode:
		"select", "pause": _board()
		"play": _hud()
		"done": _pay()

func _board() -> void:
	var plan: Dictionary = d.plans[d.index]
	var paused := mode=="pause"
	var orders: Array = d.run.orders if paused else plan.cargo
	var hot: int = d.run.track if paused else clampi(_selected_order,0,orders.size()-1)
	var tint: Color = plan.tint
	var detail_line := "S K Y   C O U R I E R    /    自由选单，送够就能收班"
	if paused: detail_line = "S K Y   C O U R I E R    /    时间已停，可规划下一单"
	elif orders.size()==6:
		var rec: Dictionary = d.ledger.records[plan.id]
		if rec.points>0:
			detail_line = "本班最高 %d 分    /    最快全送 %s" % [rec.points,("%.2f 秒" % rec.sweep if rec.sweep>0 else "暂无")]
	_header("班次暂停" if paused else "高空急件",detail_line,tint)
	if not paused:
		_text("本地班次     /     任选一班",32,126,16,SUB)
		for i in d.plans.size():
			var m: Dictionary = d.plans[i]
			var record: Dictionary = d.ledger.records[m.id]
			var y: float = 143.0+i*79.0
			var id := "pick:"+str(i)
			var row := Rect2(30,y,267,72)
			hit[id] = row
			var here: bool = i==d.index
			s.draw_rect(row,HIGH if here else (Color("19323b") if hover==id else BACK))
			if here:
				_rect(30,y,4,72,m.tint)
				_box(row,Color(m.tint,.8))
			_text("%02d" % (i+1),44,y+42,19,m.tint)
			_text(m.name,82,y+30,20,TEXT)
			_text(m.zone+"   /   "+str(m.secs)+" 秒",82,y+55,14,SUB)
			if record.rank!="": _right(record.rank,279,y+42,22,m.tint,34)
			elif here: _right("→",278,y+41,19,m.tint,34)
		_text("背包容量   2 格   /   重件占 2 格",32,567,15,CYAN,269)
	else:
		var r = d.run
		_text("当前班次     /     %02d" % (d.index+1),30,126,16,SUB)
		_text(plan.name,30,177,30)
		_text("%04.1f" % r.left(),30,236,43,tint)
		_text("秒剩余",154,233,16,SUB)
		_rect(30,259,246,2,EDGE)
		_rect(30,259,246*r.left()/float(plan.secs),2,tint)
		for j in 4:
			_text(["已送达","当前积分","使用格数","返回上站"][j],30,305+38*j,17,SUB)
			_right(["%d / %d" % [r.delivered,orders.size()],str(r.score),"%d / 2" % r.occupied,str(r.falls)][j],275,305+38*j,19,TEXT)
		_rect(30,450,246,1,EDGE)
		_text("Tab   /   选目标 · 也可点右侧清单",30,485,15,CYAN,265)
		_text("每次返回扣 3 秒，保留包裹",30,519,15,SUB,270)
		_text("F4   /   设置       F2   /   隐藏仪表",30,558,15,SUB,270)
	_text(plan.name+"   /   "+plan.code,325,126,19,TEXT,342)
	_right("至少送 %d 件" % plan.quota,775,126,16,tint,125)
	var area := Rect2(325,143,451,333)
	var player: Vector3 = d.game.player.global_position if paused else Vector3.ZERO
	_chart(area,orders,hot,paused,player,false)
	_text("虚线为建议路线，细青线是天桥",325,501,14,SUB,300)
	if not paused: _right("悬停右侧订单",775,501,14,MUTE,120)
	_text(plan.tip,325,535,16,TEXT,453)
	_text("全送 +250 分   /   余时每秒 +3 分   /   达标后超时扣 25%",325,566,15,tint,451)
	_text("急件清单",804,126,18,TEXT)
	_right("得分" if paused else "基础分",1190,126,15,SUB)
	for j in orders.size():
		var o: Dictionary = orders[j]
		var y: float = 143.0+j*56.0
		var state: int = o.state if paused else WAIT
		var can_pick: bool = not paused or d.run.valid(j)
		var id := ("track:" if paused else "inspect:")+str(j)
		var row := Rect2(804,y,386,51)
		if can_pick: hit[id] = row
		s.draw_rect(row,HIGH if j==hot or hover==id else BACK)
		if j==hot: _box(row,GOLD if state==LOAD else CYAN)
		_badge(Vector2(828,y+25.5),o.tag,state)
		_text(o.name,855,y+33,18,TEXT if state!=SENT else SUB,80)
		var detail: String = _kind(o,j,paused)
		if paused:
			if state==SENT: detail="已送达"
			elif state==LOAD: detail="在背包 · "+detail
			elif not can_pick: detail = "空间不足"
			else: detail = "待取 · "+detail
		_text(detail,934,y+32,15,GOLD if state==LOAD else SUB,172)
		_right(str(o.reward if state==SENT else o.base),1171,y+33,17,TEXT,64)
	if not paused and orders.size()<6:
		var rec: Dictionary = d.ledger.records[plan.id]
		_text("最高 %s 分  /  最快全送 %s" % [str(rec.points),("%.2f 秒" % rec.sweep if rec.sweep>0 else "暂无")],804,466,15,SUB,384)
	_text(Keys.caption("gear")+"  青色台取件，经过金色同字母台自动送达",804,502,16,CYAN,386)
	_text("Tab  换目标     /     12 秒内连送有额外奖励",804,535,15,TEXT,386)
	_text("达标后按 Enter 收班，或继续挑战全送",804,566,15,GOLD,386)
	_buttons()

func _kind(o: Dictionary,j: int,live: bool) -> String:
	if o.kind=="冷链":
		var clock: float = d.run.cold_left(j) if live else o.expiry
		return "冷链 %d 秒" % ceili(clock) if clock>0 else "已回温"
	if o.kind=="易碎" and live and o.state==LOAD: return "保护 %d / 2" % o.guard
	if o.kind=="重件": return "重件  2 格"
	return o.kind

func _chart(area: Rect2,orders: Array,hot: int,live: bool,p: Vector3,small: bool) -> void:
	var focused: Dictionary = orders[hot]
	var start: Vector3 = p if live else focused.src
	var target: Vector3 = d.run.position(hot) if live else focused.dst
	var route := nav.path(start,target)
	var region := nav.extent(orders,p,live,route)
	var size := minf(area.size.x/region.size.x,area.size.y/region.size.y)
	var origin := area.get_center()-region.get_center()*size
	var zone := area.grow(-1.0)
	s.draw_rect(area,Color("0b1f29f7"))
	var low := Vector2i(((zone.position-origin)/size).floor())
	var high := Vector2i(((zone.end-origin)/size).ceil())
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var cell := Vector2i(x,z)
			if not nav._roofs.has(cell): continue
			var center := origin+Vector2(cell)*size
			var span: Vector2 = nav._roofs[cell]*size/nav._size
			span *= .94
			var body := Rect2(center-span*.5,span).intersection(zone)
			if not body.has_area(): continue
			s.draw_rect(body,Color("1a3541") if posmod(x*3+z,4) else Color("22404a"))
			if not small:
				_line(body.position,Vector2(body.end.x,body.position.y),Color("34515e"))
				if body.size.x>25.0 and body.size.y>24.0:
					var a := body.position+Vector2(4,4)
					if posmod(z+2*x,3)==0: a.x=body.end.x-16
					_rect(a.x,a.y,10,6,Color("122c39"))
					_rect(a.x,a.y+8,6,4,Color("132c36"))
			for axis in [Vector2i.RIGHT,Vector2i.DOWN]:
				if not nav.bridge(cell,cell+axis): continue
				var av := Vector2(axis)*size
				var a := center+av*.35
				var b := center+av*.65
				if zone.has_point(a) and zone.has_point(b):
					_line(a,b,Color("4c9696"),clampf(size*.092,1.6,5.6))
	var color := GOLD if not live or focused.get("state",WAIT)==LOAD else CYAN
	for j in range(1,route.size()):
		var from := origin+Vector2(route[j-1])*size
		var to := origin+Vector2(route[j])*size
		s.draw_dashed_line(from,to,color,1.8 if small else 2.1,4.3 if small else 7.0)
	if route.size()>=2 and not d.reduced():
		var step := fposmod(_age*1.6,float(route.size()-1))
		var ix := floori(step)
		var xy := Vector2(route[ix]).lerp(Vector2(route[ix+1]),step-ix)
		s.draw_circle(origin+xy*size,2.4 if small else 3.4,TEXT)
	for j in orders.size():
		var o: Dictionary = orders[j]
		var state: int = o.state if live else WAIT
		if state==SENT: continue
		for role in 2:
			if role==WAIT and state==LOAD: continue
			if role==LOAD and state==WAIT and small: continue
			var pos := origin+nav.xy(o.src if role==WAIT else o.dst)*size
			var mark: bool = hot==j and (not live or role==state)
			var r := clampf(size*.36,6.0,9.0) if small else clampf(size*.28,10.0,15.0)
			if not small and live and state==WAIT and role==LOAD:
				s.draw_arc(pos,r,0,TAU,24,GOLD,1.4,true)
				_center(o.tag,pos.x,pos.y+5,14,GOLD,32)
			else: _badge(pos,o.tag,role,r,mark)
	if live:
		var pointer := origin+nav.xy(p)*size
		var dir := Vector2.UP.rotated(-float(d.game.player.yaw))
		var cross := Vector2(-dir.y,dir.x)
		var a := 10.0 if small else 13.0
		var poly := PackedVector2Array([pointer+dir*a,pointer-dir*a*.62+cross*a*.62,pointer-dir*a*.3,pointer-dir*a*.62-cross*a*.62,pointer+dir*a])
		s.draw_colored_polygon(poly,TEXT)
		s.draw_polyline(poly,INK,1.55,true)
	_box(area)
	if not small:
		_rect(area.position.x+10,area.position.y+10,44,25,INK)
		_text("N ↑",area.position.x+17,area.position.y+28,14,TEXT)
		var y := area.end.y-18
		var x := area.end.x-158
		_rect(x-4,y-15,152,26,INK)
		_rect(x+2,y-6,10,10,CYAN)
		_text("取件",x+19,y+5,14,CYAN)
		s.draw_circle(Vector2(x+84,y),5,GOLD)
		_text("交件",x+96,y+5,14,GOLD)
	else:
		_text("N",area.position.x+5,area.position.y+14,12,SUB)

func _hud() -> void:
	var r = d.run
	var p: Vector3 = d.game.player.global_position
	var o: Dictionary = r.orders[r.track]
	var tint := GOLD if o.state==LOAD else CYAN
	var alarm: bool = r.left()<=12.0
	var faded := WARN if alarm else TEXT
	# Run clock and delivery floor, with an independent chain countdown.
	_rect(24,22,275,95,NIGHT)
	_rect(24,22,4,95,WARN if alarm else r.plan.tint)
	_text("%02d  /  %s" % [d.index+1,r.plan.name],42,49,16,SUB,151)
	_right("%d 分" % r.score,281,49,16,TEXT,94)
	_text("%04.1f" % r.left(),40,95,37,faded,116)
	_text("秒",158,92,14,faded)
	_right("已送 %d / %d" % [r.delivered,r.plan.quota] if not r.quota_met() else "达标  %d / %d" % [r.delivered,r.orders.size()],282,90,16,CYAN if r.quota_met() else TEXT,108)
	_rect(28,114,271,3,EDGE)
	_rect(28,114,271*r.left()/float(r.plan.secs),3,WARN if alarm else r.plan.tint)
	if r.chain>0:
		var left: float = maxf(0.0,Rules.WINDOW-r.elapsed+r.last_sent)
		_rect(24,125,220,36,NIGHT)
		_text("%d 连送    /    %.1f 秒内再送" % [r.chain,left],40,149,15,GOLD,194)
		_rect(24,160,220*left/Rules.WINDOW,2,GOLD)
	# Map and active target summary. The pinned order is never mandatory.
	_rect(958,22,238,239,NIGHT)
	_chart(Rect2(963,27,228,157),r.orders,r.track,true,p,true)
	_badge(Vector2(983,209),o.tag,o.state)
	_text(("送 " if o.state==LOAD else "取 ")+o.name,1004,216,18,TEXT,98)
	_right("%.0f m" % p.distance_to(r.position(r.track)),1179,215,17,tint,78)
	_text("Tab 导航   Esc 看图   F1 连招",976,249,14,SUB,207)
	if not r.notice.is_empty() and r.started:
		_rect(24,563,317,28,NIGHT)
		_text(r.notice,38,582,14,TEXT,290)
	if r.quota_met():
		_rect(24,599,275,55,NIGHT)
		_text("Enter   /   收班，或全送再赚 250 分",38,632,16,GOLD,246)
	else:
		_rect(24,598,224,56,NIGHT)
		if r.started:
			_text("%s   ·   %.1f m/s" % [d.game.player.get_state_label(),d.game.player.get_speed()],39,623,16,TEXT,196)
			_text(Keys.caption("restart")+"  返回上站扣 3 秒",39,644,14,SUB,195)
		else:
			_text("准备接单",39,623,16,TEXT,196)
			_text("Esc  查看全部订单",39,644,14,SUB,195)
	_cargo()
	# The route itself stays open; only actionable cargo interaction gets
	# a short label on the map edge when within actual pickup range.
	if d.nearby>=0:
		var n: Dictionary = r.orders[d.nearby]
		var caption := ("[%s] 取 %s" % [Keys.caption("gear"),n.tag]) if r.valid(d.nearby) else "背包空间不足"
		_rect(958,267,238,31,NIGHT)
		_text(caption,976,288,14,CYAN,206)
	_pointer(r.position(r.track),o.tag,o.state,tint)

func _cargo() -> void:
	var r = d.run
	_rect(958,540,238,114,NIGHT)
	_text("背包    %d / 2" % r.occupied,975,567,16,SUB)
	for j in 2: _rect(1134+j*26,555,20,10,GOLD if j<r.occupied else EDGE)
	var i := 0
	for j in r.orders.size():
		var o: Dictionary = r.orders[j]
		if o.state!=LOAD: continue
		var y: float = 598.0+34*i
		_badge(Vector2(987,y-5),o.tag,LOAD,10)
		_text(o.name,1008,y,17,TEXT,64)
		var warning: bool = (o.kind=="冷链" and r.cold_left(j)<4.0) or (o.kind=="易碎" and o.guard==0)
		_right(_kind(o,j,true),1180,y,15,WARN if warning else GOLD,100)
		i += 1
	if i==0:
		_text("还没取件",974,599,17,TEXT)
		_text("两件同背，每件额外 +30",974,631,15,SUB,213)
	elif i==1:
		_text("还能再取 1 件" if r.occupied==1 else "重件占满两格",974,633,15,SUB,212)

func _pointer(dest: Vector3,tag: String,state: int,tint: Color) -> void:
	var cam: Camera3D = d.game.player.camera
	var target := dest+Vector3.UP*2.60
	var screen := cam.unproject_position(target)
	var pos := (screen-s.position)/s.scale
	var safe := Rect2(94,116,804,419)
	var in_front := not cam.is_position_behind(target)
	if not in_front or not safe.has_point(pos):
		var v := cam.global_transform.affine_inverse()*target
		var dir := Vector2(v.x,-v.y)
		if not in_front:
			dir.y = maxf(.02,v.z)
		if dir.length_squared()<.0001: dir=Vector2.DOWN
		dir = dir.normalized()
		var half := safe.size*.5
		var scale := minf(half.x/maxf(.001,absf(dir.x)),half.y/maxf(.001,absf(dir.y)))
		pos = safe.get_center()+dir*scale
		if pos.x<340 and pos.y<209: pos.y=209
		var aside := Vector2(-dir.y,dir.x)
		var base := pos+dir*(5.0+minf(32.0/maxf(.001,absf(dir.x)),17.0/maxf(.001,absf(dir.y))))
		var tri := PackedVector2Array([base+dir*11,base+aside*8,base-aside*8,base+dir*11])
		s.draw_colored_polygon(tri,tint)
		s.draw_polyline(tri,INK,1.5,true)
	else:
		if not d.game.player.is_first_person() and absf(pos.x-610.0)<68.0 and pos.y>263 and pos.y<476:
			# A centre-line delivery must not cover the runner's head or hide
			# the launch edge. Keep its marker above the silhouette.
			pos.y = 263.0
		var mark := PackedVector2Array([pos+Vector2(-6,20),pos+Vector2(0,27),pos+Vector2(6,20)])
		s.draw_polyline(mark,INK,5,true)
		s.draw_polyline(mark,tint,2.2,true)
	_rect(pos.x-31,pos.y-16,62,32,NIGHT)
	_center(("送 " if state==LOAD else "取 ")+tag,pos.x,pos.y+6,17,tint,58)

func _pay() -> void:
	var r = d.run
	var out: Dictionary = d.result
	var plan: Dictionary = r.plan
	var rec: Dictionary = d.ledger.records[plan.id]
	var tint := CYAN if out.success else WARN
	_header("急件回执","S H I F T   R E P O R T    /    %s   ·   %.2f 秒" % [plan.name,r.elapsed],tint)
	_rect(30,122,339,439,BACK)
	_rect(30,122,339,4,tint)
	_text(out.title,52,176,27,TEXT)
	_right(out.rank,344,193,56,tint,68)
	_text(str(out.points),50,270,60,tint,270)
	_text("本班结算分",55,306,17,SUB)
	_rect(53,331,293,1,EDGE)
	var badge := "未达最低件数，积分不入账"
	if out.success:
		badge = "新纪录" if out.best else "已计入个人成绩"
		if out.fastest: badge += "  /  最快全送"
		if not out.saved: badge="仅本次有效 · 本机存档失败"
	_text(badge,54,372,17,tint,288)
	_text("本机最高  /  %d 分" % rec.points,54,414,17,TEXT)
	_text("全送最快  /  %s" % ("%.2f 秒" % rec.sweep if rec.sweep>0.0 else "暂无"),54,452,17,TEXT)
	_text("累计达标  /  %d 班" % rec.clears,54,490,17,TEXT)
	_text("独立记录，不改动闯关进度",54,536,15,SUB)
	_text("计分明细",403,154,21,TEXT)
	var lines := [["基础运费",r.base_total],["两件捎带",r.pair_total],["冷链时效",r.cold_total],["易碎保护",r.glass_total],
		["连续送达",r.chain_total],["剩余时间",out.clock],["全送奖励",out.full],["超时扣除",-int(out.lost)]]
	for j in lines.size():
		var y: float = 204.0+j*43.0
		_text(lines[j][0],404,y,17,SUB)
		var val: int = lines[j][1]
		_right("%+d" % val if val else "0",725,y,19,CYAN if val>0 else (WARN if val<0 else MUTE))
		_rect(403,y+13,323,1,EDGE)
	_text("最高 %d 连送    /    返回 %d 次" % [r.best_chain,r.falls],404,557,16,GOLD)
	_text("送达 %d / %d" % [r.delivered,r.orders.size()],774,154,21,TEXT)
	_right("达标线  %d 件" % plan.quota,1190,152,16,SUB)
	for j in r.orders.size():
		var o: Dictionary = r.orders[j]
		var y: float = 183.0+j*52.0
		_rect(773,y,417,46,BACK)
		_badge(Vector2(798,y+23),o.tag,o.state)
		_text(o.name,824,y+30,17,TEXT)
		var detail: String = o.extra if o.extra!="" else ("已送达" if o.state==SENT else "未交付")
		_text(detail,901,y+30,15,SUB,194)
		_right("+%d" % o.reward if o.state==SENT else "—",1173,y+30,18,CYAN if o.state==SENT else MUTE,71)
	var hint: String = plan.tip
	if r.swept(): hint = "全送且零返回可获 S 评价。连送和余时决定最终得分。"
	elif out.timeout and out.success: hint = "达标后可按 Enter 提前收班，避免超时扣掉 25% 积分。"
	_text(hint,773,551,16,GOLD,416)
	_buttons()
