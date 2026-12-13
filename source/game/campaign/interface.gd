extends CanvasLayer
## Echo Relay: the route is the story. Vector cut-paper scenes stay independent of
## player graphics presets, and every screen accepts mouse and keyboard input.
signal stage_requested(index: int)
signal restart_requested(index: int)
signal back_requested
signal next_requested
signal relay_requested
signal retry_requested
signal resume_requested

const Keys = preload("res://game/keybindings.gd")
const Supplies = preload("res://game/campaign/supplies.gd")
const Story = preload("res://game/campaign/chronicle.gd")
const FONT = preload("res://assets/ui-font.otf")
const INK := Color("09171d")
const WHITE := Color("f8f4e8")
const SILVER := Color("b0c8c8")
const MINT := Color("82e5d0")
const CORAL := Color("ffbc70")
const EDGE := Color("335259")
const BRIGHT := [Color("ffc078"),Color("b6e5a2"),Color("68dcf2"),Color("ffab78"),Color("b2c6ff"),Color("72d3fc"),Color("ff9156"),Color("a4ecec"),Color("d4b4ff"),Color("ffcf7b"),Color("ffa18c"),Color("9ef7ff"),
	Color("ffc880"),Color("7ef5d6"),Color("bddafd"),Color("ff8eae"),Color("f9d59c"),Color("ff875e"),Color("7ceaea"),Color("93dbff"),Color("f3eaaf"),Color("ffb677")]
const SKY := [Color("655675"),Color("4a8c85"),Color("19364e"),Color("8a5c6b"),Color("384470"),Color("314c78"),Color("64344c"),Color("256976"),Color("171f4e"),Color("4f7fa2"),Color("383c66"),Color("152e55"),
	Color("286c84"),Color("367b74"),Color("5979a5"),Color("392860"),Color("1b2839"),Color("59324d"),Color("234966"),Color("173974"),Color("377ab0"),Color("785373")]
const GLOW := [Color("f3b976"),Color("e5e6a2"),Color("60bdb6"),Color("f4aa64"),Color("edcad9"),Color("b8edff"),Color("ffa058"),Color("e1f1cc"),Color("a78aef"),Color("ffae68"),Color("ffbd9d"),Color("8dbfdb"),
	Color("f8c284"),Color("f5efb2"),Color("f8e1ce"),Color("e1709e"),Color("96c5c2"),Color("ff834c"),Color("9fc5c6"),Color("69c7ea"),Color("e9fdff"),Color("ffba74")]
const CODES := ["QUAY","GLASSHOUSE","SLUICE","RIFT","SUMMIT","MAGLEV","FOUNDRY","CROSSWIND","POLAR ARRAY","SOLARIS","BELLFORGE","STORMSPIRE",
	"HEADLIGHT","AQUEDUCT","CABLEWAY","NEONWALK","STACKS","CALDERA","DRYDOCK","BLUE-ICE","AIRPOST","HOMECOMING"]
const STAMPS := ["潮汐货港","云顶温室","潮门泵站","赤峡断桥","云端信标","磁轨列站","熔光工厂","逆风栈道","极夜阵列","日轮镜田","钟楼暗巷","风暴天梯",
	"海角引灯","石拱水道","云岭索道","霓虹街廊","深井书库","沸泉地脉","逐浪船坞","蓝冰裂谷","飞邮航站","万家灯火"]
const SPEED := Color("b5fa79")
const JUMP := Color("dfb4ff")
const WIDTH := 1180.0
const HEIGHT := 660.0

var mode := "hidden"
var catalog: Array = []
var index := 0
var info := {}
var _surface := Control.new()
var _veil := ColorRect.new()
var _hover := ""
var _time := 0.0
var _msg_time := 0.0
var _last_msg := ""
var _clock := 0.0
var _focus := "launch"
var _anim: Tween
var _journal := false
var _choice_time := 0.0
var _soft_motion := false

func _ready() -> void:
	name="RelayUI"
	layer=14
	process_mode=Node.PROCESS_MODE_ALWAYS
	_veil.name="Cover"
	_veil.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(_veil)
	_surface.name="EchoPanel"
	add_child(_surface)
	_surface.size=Vector2(WIDTH,HEIGHT)
	_surface.draw.connect(_draw)
	_surface.gui_input.connect(_click)
	get_viewport().size_changed.connect(_resize)
	_resize()
	hide_all()

func _resize() -> void:
	var vs:=get_viewport().get_visible_rect().size
	var scale_factor:=minf(vs.x/WIDTH,vs.y/HEIGHT)
	_surface.scale=Vector2.ONE*scale_factor
	_surface.position=(vs-_surface.size*scale_factor)*0.5
	_veil.size=vs
	_surface.queue_redraw()

func _settings() -> bool:
	var host:=get_parent()
	return host and host.has_method("settings_open") and host.call("settings_open")

func _swap(next:String) -> void:
	mode=next
	_journal=false
	_hover=""
	_time=0.0
	var host:=get_parent()
	if is_instance_valid(host) and host.has_method("settings_open"):
		var settings:Node=host.get("settings")
		if is_instance_valid(settings):
			_soft_motion=bool(settings.options.get("reduced_motion",false))
	if _anim and _anim.is_valid(): _anim.kill()
	_veil.visible=next!="play"
	_veil.color=Color("06121af6") if next=="select" else Color("041117ca")
	_surface.mouse_filter=Control.MOUSE_FILTER_IGNORE if next=="play" else Control.MOUSE_FILTER_STOP
	_surface.mouse_default_cursor_shape=Control.CURSOR_ARROW
	_surface.modulate.a=0.6 if next=="play" else 0.34
	_anim=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_anim.tween_property(_surface,"modulate:a",1.0,0.13 if next=="play" else 0.22)
	show()
	_resize()

func show_select(entries:Array, selected:int=0) -> void:
	catalog=entries
	if entries.is_empty():
		hide_all()
		return
	index=clampi(selected,0,catalog.size()-1)
	_focus="launch"
	_choice_time=0.0
	_swap("select")

func show_stage(data:Dictionary) -> void:
	_focus=""
	_last_msg=""
	_msg_time=0.0
	info=data
	index=clampi(int(info.get("index",0)),0,STAMPS.size()-1)
	_swap("play")
	update_stage(data)

func update_stage(data:Dictionary) -> void:
	info=data
	var message:=str(data.get("message",""))
	if not message.is_empty() and message!=_last_msg:
		_last_msg=message
		_msg_time=2.6
	if message.is_empty() and _msg_time<=0.0:
		_last_msg=""
	# _process schedules HUD paint independently from the 60 Hz physics step.

func show_pause(data:Dictionary) -> void:
	info=data
	index=clampi(int(info.get("index",0)),0,STAMPS.size()-1)
	_focus="resume"
	_swap("pause")

func show_finish(data:Dictionary) -> void:
	info=data
	index=clampi(int(info.get("index",0)),0,STAMPS.size()-1)
	_focus="next"
	_swap("finish")

func hide_all() -> void:
	mode="hidden"
	_veil.hide()
	hide()

func _process(dt:float) -> void:
	if not visible or mode=="hidden" or _settings(): return
	_time+=dt
	_choice_time+=dt
	_clock+=dt
	if mode=="play":
		_msg_time=maxf(_msg_time-dt,0)
	var animated:=mode=="play" or (not _soft_motion and (
		(mode=="select" and (_time<0.6 or _choice_time<0.2 or (_page_start()==Story.RELAY_LENGTH and not _journal))) or
		(mode=="finish" and index==7)))
	if animated and _clock>=1.0/30.0:
		_clock=fmod(_clock,1.0/30.0)
		_surface.queue_redraw()

func _accent() -> Color:
	return BRIGHT[index]

func _entry() -> Dictionary:
	return catalog[index] if mode=="select" and index<catalog.size() else info

func _open(entry:Dictionary) -> bool:
	return bool(entry.get("unlocked",entry.get("unlock",true)))

func _relay_available() -> bool:
	return not catalog.is_empty() and bool(catalog[0].get("relay_available",false))

func _step(delta:int) -> void:
	if catalog.is_empty(): return
	index=posmod(index+delta,catalog.size())
	_choice_time=0.0
	_focus="launch"
	_surface.queue_redraw()

func _choose(action:String) -> void:
	match action:
		"page":
			if mode=="select" and catalog.size()>Story.RELAY_LENGTH:
				_step(-index if _page_start()==Story.RELAY_LENGTH else Story.RELAY_LENGTH-index)
				_hover=""
		"master":
			if mode=="select" and catalog.size()>Story.MASTER_START:
				_step(-index if _master_page() else Story.MASTER_START-index)
				_hover=""
		"open","outbound","return":
			if mode=="select":
				var target:int={"open":0,"outbound":Story.COAST_START,"return":Story.COAST_BACK}[action]
				if target<catalog.size(): _step(target-index)
				_hover=""
		"launch":
			if _open(_entry()): stage_requested.emit(index)
		"replay":
			if mode!="select" or _open(_entry()): restart_requested.emit(index)
		"relay":
			if mode=="select" and _relay_available(): relay_requested.emit()
		"next": next_requested.emit()
		"resume": resume_requested.emit()
		"back": back_requested.emit()
		"journal":
			_journal=not _journal
			_focus="launch"
			_hover=""
		"settings":
			var host:=get_parent()
			if host and host.has_method("_open_settings"): host.call("_open_settings")
		_:
			if action.begins_with("card"):
				var n:=int(action.trim_prefix("card"))
				if n==index and _open(_entry()):
					stage_requested.emit(n)
				else:
					index=n
					_focus="launch"
					_choice_time=0.0
					_surface.queue_redraw()

func _input(event:InputEvent) -> void:
	if mode in ["play","hidden"] or not visible or _settings(): return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k:Key=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	if mode=="select" and k==KEY_J:
		_choose("journal")
	elif _journal:
		if k in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_choose("journal")
		elif k in [KEY_LEFT,KEY_Q,KEY_RIGHT,KEY_E]:
			_step(-1 if k in [KEY_LEFT,KEY_Q] else 1)
	elif mode=="select" and k==KEY_F5 and _relay_available():
		_choose("relay")
	elif k==KEY_ESCAPE:
		_choose("resume" if mode=="pause" else "back")
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_choose(_focus)
	elif k==KEY_X:
		_choose("replay")
	elif mode=="select" and k in [KEY_LEFT,KEY_RIGHT,KEY_Q,KEY_E,KEY_A,KEY_D]:
		_step(-1 if k in [KEY_LEFT,KEY_Q,KEY_A] else 1)
	elif mode=="select" and k in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var starts := [0, Story.RELAY_LENGTH]
		if catalog.size()>Story.MASTER_START: starts.append(Story.MASTER_START)
		if catalog.size()>Story.COAST_START: starts.append(Story.COAST_START)
		if catalog.size()>Story.COAST_BACK: starts.append(Story.COAST_BACK)
		var page := starts.find(_page_start())
		_step(int(starts[posmod(page + (-1 if k==KEY_PAGEUP else 1), starts.size())])-index)
		_hover = ""
	elif mode=="select" and k==KEY_END and catalog.size()>Story.COAST_START:
		_choose("outbound")
	elif mode=="select" and k==KEY_HOME:
		_choose("open")
	elif mode=="select" and k==KEY_0 and catalog.size()>Story.MASTER_START:
		_step(Story.MASTER_START-index)
	elif mode=="select" and k>=KEY_1 and k<=KEY_9:
		var next:=int(k)-int(KEY_1)
		if next<catalog.size():
			index=next
			_choice_time=0
			_focus="launch"
	elif k in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		var choices:=_actions().keys()
		var inc:=-1 if k in [KEY_UP,KEY_LEFT] or event.shift_pressed else 1
		_focus=str(choices[posmod(choices.find(_focus)+inc,choices.size())])
	else:
		return
	get_viewport().set_input_as_handled()
	_surface.queue_redraw()

func _second_page() -> bool:
	return index>=Story.RELAY_LENGTH

func _master_page() -> bool:
	return index >= Story.MASTER_START and index < Story.COAST_START

func _act_name() -> String:
	if index>=Story.COAST_BACK: return "归途邮路"
	if index>=Story.COAST_START: return "远岸邮路"
	if _master_page(): return "云上来信"
	return "越界试炼" if _second_page() else "回声接力"

func _page_start() -> int:
	if index>=Story.COAST_BACK: return Story.COAST_BACK
	if index>=Story.COAST_START: return Story.COAST_START
	if _master_page(): return Story.MASTER_START
	return Story.RELAY_LENGTH if _second_page() else 0

func _page_end() -> int:
	if index>=Story.COAST_BACK: return catalog.size()
	if index>=Story.COAST_START: return mini(Story.COAST_BACK,catalog.size())
	if _master_page(): return mini(Story.COAST_START,catalog.size())
	return mini(Story.MASTER_START if _second_page() else Story.RELAY_LENGTH, catalog.size())

func _card(i:int) -> Rect2:
	var column:=i-_page_start()
	var shift:=0.0
	if not _soft_motion:
		shift=clampf(1.0-(_time-0.032*column)*4.0,0,1)
	var lift:=0.0
	if i==index: lift=7.0 if _soft_motion else 7.0*minf(_choice_time*8.0,1.0)
	return Rect2(42+221*column,147+shift*shift*18-lift,211,220)

func _actions() -> Dictionary:
	if mode=="select":
		var row:={"launch":Rect2(829,520,308,52)}
		if _open(_entry()) and int(_entry().get("saved_gate",0))>0:
			row["replay"]=Rect2(651,520,166,52)
		if _relay_available(): row["relay"]=Rect2(832,390,305,105)
		if catalog.size()>Story.RELAY_LENGTH:
			row["open"]=Rect2(238,57,128,42)
			row["page"]=Rect2(378,57,128,42)
		if catalog.size()>Story.MASTER_START: row["master"]=Rect2(518,57,128,42)
		if catalog.size()>Story.COAST_START: row["outbound"]=Rect2(658,57,128,42)
		if catalog.size()>Story.COAST_BACK: row["return"]=Rect2(798,57,128,42)
		row["back"]=Rect2(971,57,166,42)
		row["journal"]=Rect2(43,520,166,52)
		return row
	if mode=="pause":
		return {"resume":Rect2(80,361,416,53),"replay":Rect2(80,427,202,47),"settings":Rect2(294,427,202,47),"back":Rect2(80,486,416,47)}
	return {"next":Rect2(615,472,461,54),"replay":Rect2(615,537,224,45),"back":Rect2(852,537,224,45)}

func _under(point:Vector2) -> String:
	if _journal: return "journal" if Rect2(825,168,141,44).has_point(point) else ""
	if mode=="select":
		for i in range(_page_start(),_page_end()):
			if _card(i).has_point(point): return "card%d"%i
	var hit:=_actions()
	for h in hit.keys():
		if hit[h].has_point(point):
			if h=="launch" and not _open(_entry()): return ""
			return h
	return ""

func _click(event:InputEvent) -> void:
	if mode in ["play","hidden"] or _settings(): return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var hit:=_under(event.position)
	_hover=hit
	_surface.mouse_default_cursor_shape=Control.CURSOR_ARROW if hit.is_empty() else Control.CURSOR_POINTING_HAND
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and not hit.is_empty(): _choose(hit)
		elif mode=="select" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_step(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	_surface.queue_redraw()

func _line(x1:float,y1:float,x2:float,y2:float,c:Color,w:=1.0) -> void:
	_surface.draw_line(Vector2(x1,y1),Vector2(x2,y2),c,w,true)

func _box(x:float,y:float,w:float,h:float,c:Color) -> void:
	_surface.draw_rect(Rect2(x,y,w,h),c)

func _disc(x:float,y:float,r:float,c:Color) -> void:
	_surface.draw_circle(Vector2(x,y),r,c,true,-1,true)

func _shape(points:Array,c:Color) -> void:
	var poly:=PackedVector2Array()
	for i in range(0,points.size(),2): poly.append(Vector2(points[i],points[i+1]))
	_surface.draw_colored_polygon(poly,c)

func _txt(x:float,y:float,s:String,px:int=16,c:Color=WHITE,width:float=-1.0,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_surface.draw_string(FONT,Vector2(x,y),s,align,width,px,c)

func _fit(x:float,y:float,s:String,px:int,c:Color,width:float,minimum:=12) -> void:
	while px>minimum and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	_txt(x,y,s,px,c,width)

func _paragraph(x:float,y:float,s:String,w:float,px:int,lines:int,c:Color) -> void:
	_surface.draw_multiline_string(FONT,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,px,lines,c,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)

func _stamp(t:float) -> String:
	if t<=0.0: return "--:--.--"
	var ticks:=int(floor(t*100.0))
	return "%02d:%02d.%02d" % [floori(ticks/6000.0),floori(ticks/100.0)%60,ticks%100]

func _button(action:String,caption:String,primary:=false,enabled:=true) -> void:
	var rect:Rect2=_actions()[action]
	var hovered:=_hover==action
	var tint:=_accent()
	var bg:=tint if primary else Color("142b33")
	if hovered: bg=bg.lightened(0.13)
	if not enabled: bg=Color("20343b")
	_surface.draw_rect(rect,bg)
	if enabled and (hovered or not primary):
		_surface.draw_rect(rect,tint if hovered else EDGE,false,1.2)
	if action==_focus and enabled:
		_surface.draw_rect(rect.grow(3.0),Color(WHITE,0.79),false,1.0)
	_txt(rect.position.x,rect.get_center().y+6,caption,17 if primary else 15,(INK if primary else WHITE) if enabled else SILVER,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	if mode=="select":
		_select()
		if _journal: _logbook()
	elif mode=="play": _play()
	elif mode=="pause": _pause()
	elif mode=="finish": _finish()

func _select() -> void:
	if catalog.is_empty(): return
	var e:=_entry()
	var a:=_accent()
	var done:=0
	var count:=0
	var stars:=0
	for item in catalog:
		if item.get("completed",false): done+=1
		count+=int(item.get("secrets",0))
		stars+=int(item.get("stars",0))
	_txt(43,44,"R / L     V6      +        S T O R Y     M O D E",13,MINT)
	_txt(42,99,_act_name(),39)
	if catalog.size()>Story.RELAY_LENGTH:
		_button("open","始章  01–05",_page_start()==0)
		_button("page","进阶  06–09",_page_start()==Story.RELAY_LENGTH)
	if catalog.size()>Story.MASTER_START: _button("master","高阶  10–12",_master_page())
	if catalog.size()>Story.COAST_START: _button("outbound","远岸  13–17",_page_start()==Story.COAST_START)
	if catalog.size()>Story.COAST_BACK: _button("return","归途  18–22",_page_start()==Story.COAST_BACK)
	_txt(684,39,"通关  %d / %d     ·     星章  %02d / %d     ·     线索  %02d / %d" % [done,catalog.size(),stars,catalog.size()*3,count,catalog.size()*3],15,SILVER,453,HORIZONTAL_ALIGNMENT_RIGHT)
	_button("back","回到城区   /   ESC")
	_line(42,118,1137,118,EDGE)
	for i in range(_page_start(),_page_end()):
		var r:=_card(i)
		var item:Dictionary=catalog[i]
		var locked:=not _open(item)
		var tint:Color=BRIGHT[i]
		var selected:=i==index
		var hover:=_hover=="card%d"%i
		_surface.draw_rect(r,Color("1b3239") if selected or hover else Color("11262e"))
		_surface.draw_set_transform(r.position)
		_scene(i)
		if locked: _box(0,0,211,132,Color("07152152"))
		_box(11,10,38,26,Color("071521d0"))
		_txt(11,29,"%02d"%(i+1),15,WHITE,38,HORIZONTAL_ALIGNMENT_CENTER)
		if bool(item.get("completed",false)):
			_box(140,10,61,26,Color("071521e0"))
			_txt(140,29,"已通过",13,MINT,61,HORIZONTAL_ALIGNMENT_CENTER)
		elif locked:
			_box(140,10,61,26,Color("071521df"))
			_txt(140,29,"待解锁",13,SILVER,61,HORIZONTAL_ALIGNMENT_CENTER)
		_fit(13,164,str(item.get("title",STAMPS[i])),22,WHITE,185)
		_txt(14,190,CODES[i],13,tint)
		for n in catalog.size():
			_box(14+n*5.5,203,4,4,tint if n<int(item.get("difficulty",i+1)) else EDGE)
		if int(item.get("stars",0))>0: _stars(146,204,int(item.stars),tint,5)
		_surface.draw_set_transform(Vector2.ZERO)
		_surface.draw_rect(r,tint if selected else (SILVER if hover else EDGE),false,2 if selected else 1)
		if selected: _box(r.position.x,r.end.y+7,r.size.x,2,a)
	if _master_page(): _master_guide()
	elif _page_start()==Story.RELAY_LENGTH: _field_guide()
	var title:=str(e.get("title",STAMPS[index]))
	_txt(43,407,"CH. %02d    /    关卡简报"%(index+1),13,a)
	_fit(43,449,title,29,WHITE,300)
	_fit(43,482,str(e.get("subtitle","")),16,SILVER,280)
	_line(329,401,329,493,EDGE)
	_paragraph(354,420,str(e.get("intro","")) if _open(e) else "前一站的信号尚未抵达。接通中继后，下一段任务将在这里显示。",450 if _relay_available() else 747,18,3,WHITE)
	if _relay_available():
		var field:Rect2=_actions()["relay"]
		_surface.draw_rect(field,Color("245254") if _hover=="relay" else Color("113238"))
		_surface.draw_rect(field,MINT if _focus=="relay" or _hover=="relay" else Color("366965"),false,1.6)
		_txt(847,418,"经典五章接力    /    F5",18,MINT)
		_txt(847,448,"无补给连跑 01–05，重试加 5 秒",15,WHITE)
		_txt(847,477,"全程最佳    "+_stamp(float(catalog[0].get("relay_best",0.0))),15,SILVER)
	var saved:=int(e.get("saved_gate",0))
	var open:=_open(e)
	var score:=float(e.get("best",0))
	var metrics:="最佳  %s     ·     目标  %ds     ·     线索  %d / %d" % [_stamp(score),roundi(e.get("par",0)),int(e.get("secrets",0)),int(e.get("available",3))]
	if not open: metrics="先完成上一章，即可解锁这片区域。"
	_button("journal","回声档案   /   J")
	_fit(228,552,metrics,15,a,410)
	if open and saved>0: _button("replay","从头重跑   /   X")
	var launch:="继续  %02d    /    ENTER"%saved if saved>0 else ("再次出发    /    ENTER" if score>0.0 else "开始本章    /    ENTER")
	_button("launch",launch if open else "尚未解锁",true,open)
	_line(43,600,1137,600,EDGE)
	_txt(43,632,"Q / E  选关   ·   PgUp / PgDn  翻页   ·   0  高阶篇   ·   End  远岸第 13 章",14,SILVER)
	_txt(614,632,"完成、达到目标时间、零重试各得一枚星章",14,SILVER,523,HORIZONTAL_ALIGNMENT_RIGHT)

func _logbook() -> void:
	var entry:=_entry()
	var notes:Array=entry.get("notes",[])
	var a:=_accent()
	_box(0,0,WIDTH,HEIGHT,Color("050d15df"))
	_box(176,128,828,404,Color("0d2028"))
	_box(176,128,87,3,a)
	_txt(210,180,"07    /    E C H O   L O G     ·     %02d / %02d"%[index+1,catalog.size()],14,a)
	_txt(209,224,str(entry.get("title",STAMPS[index]))+"   /   回声档案",26)
	_box(825,168,141,44,Color("30505b") if _hover=="journal" else Color("1c353f"))
	_txt(825,195,"收起   /   J",15,WHITE,141,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var y:=250+i*67
		_line(210,y,967,y,EDGE)
		_txt(211,y+39,"%02d"%(i+1),16,a)
		var note:=str(notes[i]) if i<notes.size() else "未找回"
		if note.is_empty() or note.contains("未找回"):
			_txt(257,y+39,"未找回。寻找偏离主线的青色回声装置。",16,SILVER)
		else:
			_fit(257,y+39,note,17,WHITE,699)
	_line(210,451,967,451,EDGE)
	_txt(211,495,"Q / E  翻页   ·   集齐 01–05、01–09、10–12 或 13–22 的线索，重过对应末章解锁隐藏结局。",15,MINT)
	
func _stars(x:float,y:float,n:int,tint:Color,radius:float=10.0) -> void:
	for j in 3:
		var px:=x+j*radius*3.1
		var poly:=PackedVector2Array()
		for i in 10:
			poly.append(Vector2(px,y)+Vector2.UP.rotated(i*PI/5.0)*radius*(0.48 if i%2 else 1.0))
		_surface.draw_colored_polygon(poly,tint if j<n else Color("3d555d"))

func _arch(radius:float,ink:Color) -> void:
	# Trim each round tunnel rib at the flood line, not over the card title.
	var extent:=asin(clampf(21.0/radius,0.0,1.0))
	var shape:=PackedVector2Array()
	for i in 49:
		var ang:=lerpf(PI-extent,TAU+extent,i/48.0)
		shape.append(Vector2(105+radius*cos(ang),111+radius*sin(ang)))
	_surface.draw_colored_polygon(shape,ink)

func _scene(i:int) -> void:
	# 211 x 132. Each landscape is a miniature of a real part of its chapter.
	var sky:Color=SKY[i]
	var bright:Color=GLOW[i]
	var near:=Color("12222f").lerp(sky,0.24)
	var half:=near.lerp(bright,0.32)
	for y in 33:
		_box(0,4*y,211,4,sky.lerp(bright,clampf(y/24.0,0.0,1.0)))
	_disc(125,54,32,Color(bright,0.30))
	_disc(125,54,22,Color("fff4c3"))
	match i:
		0:
			for j in 15:
				var h:=12+(j*13)%26
				_box(14*j,101-h,14,h,half)
			_box(0,100,211,32,sky)
			for n in 7: _line(109+n%2*8,102+n*4,141-n*3,102+n*4,bright,1.5)
			for off in [22,160]:
				var lower:=12 if off>100 else 0
				_line(off-15,111,off+2,43+lower,near,4)
				_line(off+21,111,off+5,44+lower,near,4)
				_line(off-9,80,off+14,80,near,3)
				_line(off-17,44+lower,off+50,44+lower,near,5)
				_line(off+2,44+lower,off+5,17+lower,near,4)
				_line(off+5,17+lower,off+49,44+lower,near,1.5)
				_line(off+5,17+lower,off-16,44+lower,near,1.5)
				_line(off+37,44+lower,off+37,80+lower,near,0.9)
				_box(off+31,80+lower,13,6,near)
			for j in 3:
				_box(j*28,100+j%2*10,27,32-j%2*10,near)
				for f in 4: _line(j*28+4+f*6,103+j%2*10,j*28+4+f*6,124,half)
			_box(147,114,64,18,near)
		1:
			_shape([0,106,48,78,133,86,168,57,211,71,211,132,0,132],half)
			for n in 8:
				var x:=13+n*26
				_line(x,111,x,87-n%3*5,near,2)
				_disc(x,85-n%3*5,10,half.darkened(0.3))
			for n in 3:
				var cx:=61+n*42
				_line(cx-57,85,cx,32,near,2.4)
				_line(cx,32,cx+57,85,near,2.4)
				_line(cx-57,85,cx-57,127,near,2)
				_line(cx+57,85,cx+57,127,near,2)
			for y in [32,50,67,85,107]:
				var w:float=minf(57.0,1.075*(y-32))
				_line(61-w,y,145+w,y,near,1.7)
			_shape([0,115,40,112,106,96,156,108,211,103,211,132,0,132],near)
			for n in 6:
				var x:=12+n*34
				_disc(x,115,9+n%3*3,near)
			_shape([84,132,105,103,121,103,132,132],half)
		2:
			_box(0,0,211,132,near)
			for j in 5:
				var r:=91-j*15
				var col:=near.lerp(bright,0.12+j*0.18)
				_arch(r,col)
				_arch(r-7,col.darkened(0.36))
				for side in [-1,1]:
					_line(105+side*(r-3)*0.75,111-0.64*(r-3),105+side*(r-3)*0.56,111-0.82*(r-3),Color("b9fbe9"),2)
			_shape([0,132,89,92,121,92,211,132],Color("0e2731"))
			_shape([75,132,100,92,110,92,136,132],Color("71c3bc"))
			for x in [5,46,159,205]:
				_line(x,132,105+(x-105)*0.13,94,bright,2)
			for j in 6: _line(100-2*j,95+j*6,113+j,95+j*6,half,1.2)
		3:
			_shape([0,44,30,26,49,31,65,74,97,60,112,88,136,64,174,57,211,38,211,132,0,132],half)
			_shape([0,59,29,55,41,63,58,90,83,104,105,132,0,132],near.darkened(0.1))
			_shape([148,132,155,113,177,89,184,45,211,41,211,132],near)
			_line(20,79,197,79,near,4)
			for x in [52,92,132,172]:
				_line(x,79,x,118,near,3)
				_line(x-16,79,x,94,near,2)
				_line(x,94,x+17,79,near,2)
			_line(44,44,44,79,near,3)
			_line(168,44,168,79,near,3)
			for j in 11:
				var y:=44+30*sin(j*PI/10.0)
				_line(44+j*12.4,y,44+j*12.4,79,near,1)
				if j<10: _line(44+j*12.4,y,44+(j+1)*12.4,44+30*sin((j+1)*PI/10.0),near,1.5)
		4:
			_shape([0,92,34,65,46,74,69,53,97,85,132,69,151,83,180,42,211,72,211,132,0,132],half)
			_shape([46,74,69,53,89,76,68,65,59,72,63,63],Color("f5efe8"))
			_shape([151,83,180,42,211,72,183,59,173,63,173,57],Color("f5efe8"))
			_shape([0,111,47,125,83,85,108,82,146,96,211,111,211,132,0,132],near)
			_line(105,10,105,80,near,2)
			for side in [-1,1]:
				_line(105,29,105+24*side,95,near,3)
				_line(105,23,105+46*side,104,near,0.9)
			for h in [35,47,58,67,76]:
				_line(104-h*0.22,h,106+h*0.22,h,near,4)
			_disc(105,11,3,Color("ffe2a0"))
			for j in 3:
				_surface.draw_arc(Vector2(105,11),9+j*10,0.28,PI-0.28,32,Color(WHITE,0.65-j*0.15),1.1,true)
			_box(84,82,55,15,near)
			for j in 5: _box(91+j*9,87,5,2,bright)

		5:
			# Perspective rail lines, cantilevered canopy and streamlined cab.
			for j in 17:
				var h:=12+(j*19)%37
				_box(12*j,92-h,11,h,half)
			_shape([0,35,105,79,211,34,211,0,0,0],near)
			for j in 4:
				var u:=15+j*18
				_line(u,26+j*12,u,124-j*10,near,6-j)
				_line(211-u,26+j*12,211-u,124-j*10,near,6-j)
				_line(10+j*24,32+j*12,200-j*24,32+j*12,half,1.4)
			_shape([0,132,0,107,104,87,211,107,211,132],near)
			for x in [12,54,122,173]:
				_line(x,131,106+(x-106)*.09,87,bright,2.0)
			_shape([91,85,138,68,177,68,193,90,192,115,136,115,91,96],Color("e4eef0"))
			_shape([137,74,175,74,186,90,138,90],near)
			_shape([92,86,133,74,133,90,92,90],half)
			_shape([92,92,136,97,193,97,193,101,136,101,92,94],Color("2187c1"))
			_box(144,105,11,3,Color("ffce84"))
			_box(174,105,11,3,Color("ffce84"))
		6:
			# Backlit furnace and smoke, with staggered catwalks.
			_box(0,89,211,43,Color("c14d31"))
			for j in 15:
				var x:float=fmod(43*j,183.0)
				_line(x,93+j*2.3,x+23,93+j*2.3,bright,2.7)
			for j in 3:
				var x:=22+29*j
				var y:=32+j%2*12
				for h in 4:
					_disc(x-h*2.8,y-h*5-7,7+h*2,Color(half,.26))
				_shape([x-7,y,x+7,y,x+10,98,x-11,98],near)
				for h in 3: _box(x-7,y+h*7,14,3,bright)
			_box(168,49,43,55,near)
			_box(143,68,68,7,near)
			_box(143,74,4,31,near)
			_box(35,81,113,6,near)
			for j in 10: _box(35+j*12,71,2,13,near)
			_box(35,71,110,2,near)
			_shape([0,102,45,102,117,132,0,132],near)
			_shape([211,107,194,107,167,132,211,132],near)
			for j in 23:
				var x:=103+(j*31)%36
				var y:=102-(j*13)%55
				_line(x,y,x+1,y-2,Color("ffe39b"),1.2)
		7:
			# Turbines over a choppy sea. Silent with reduced motion enabled.
			_shape([0,85,51,67,95,82,146,70,191,75,211,63,211,95,0,95],half)
			_box(0,89,211,43,sky)
			for j in 23:
				var x:=j*39%175
				var y:=91+j*11%39
				_line(x,y,x+8+j%17,y,Color(bright,.55),1.4)
			for j in 3:
				var x:=34+65*j
				var y:=43+j%2*19
				var reach:=29-j%2*9
				_line(x,110,x,y,near,3)
				_disc(x,y,3.7,near)
				for k in 3:
					var dir:=Vector2.UP.rotated(.5+j+k*TAU/3.0+(0. if _soft_motion else _time*.35))
					var base:=Vector2(x,y)
					var tip:=base+dir*reach
					var mid:=base+dir*reach*.27+dir.orthogonal()*4
					_shape([x,y,tip.x,tip.y,mid.x,mid.y],near)
			_shape([0,91,165,105,211,91,211,103,165,114,0,102],near)
			for x in [23,80,141,190]: _line(x,101,x,130,near,5)
			for j in 6: _box(9+j*29,93+j*2.5,13,2,bright)
		8:
			# Aurora above an antenna field. Draw arcs in perspective.
			_box(0,0,211,132,sky)
			for j in 33:
				var x:=5+j*39%201
				var y:=6+j*53%73
				_disc(x,y,.5+float(j%3)*.24,WHITE)
			for j in 70:
				var y:=38+sin(j*.073)*15.0+cos(j*.165)*7.0
				_line(2+j*3,y-16,2+j*3,y+4,Color(MINT,.17),3)
				_line(2+j*3,y,2+j*3,y+14,Color(bright,.40),3)
			_shape([0,84,33,66,58,78,108,61,151,81,189,54,211,63,211,132,0,132],half)
			_shape([0,102,35,109,76,96,121,102,174,89,211,92,211,132,0,132],near)
			for j in 4:
				var x:=27+j*47
				var y:=53+j%3*13
				var r:=24.0-j*3
				var center:=Vector2(x,y)
				_line(x,y+r*.68,x,110,near,4)
				_surface.draw_arc(center,r,.19,2.06,21,near,5,true)
				_line(x,y,x+r*.65,y+r*.74,near,1.6)
				_line(x,y,x-r*.45,y+r*.81,near,1.6)
				_disc(x,y,2,CORAL)
			for x in [43,98,163]: _box(x,112,19,3,bright)

		9:
			# Dawn above a salt plain. Concentric mirror fields focus on a
			# single receiver; each mirror is a skewed trapezoid in perspective.
			_shape([0,73,20,64,51,70,78,56,105,70,156,51,211,63,211,132,0,132],half)
			_shape([0,82,45,76,75,82,115,76,140,77,177,70,211,81,211,132,0,132],bright.darkened(.16))
			for h in 3:
				for n in 8:
					var x:float=7+n*26+h*2
					var y:float=83+h*h*7+abs(n-3.5)*1.8
					var w:float=7+h*3
					_line(x,y,x,y+8,near,1.5)
					_shape([x-w,y-6,x+w,y-8,x+w*.6,y,x-w*.7,y+3],near)
					_line(x-w+2,y-4,x+w-3,y-6,Color("c3edf4"),2)
			var top:=Vector2(75,31)
			_shape([64,95,72,31,78,31,86,95],near)
			for j in 6: _line(71-j,45+j*8,79+j,45+j*8,half,1.6)
			for x in [15.,50.,101.,164.,195.]: _line(x,105,top.x,top.y,Color("ffedaf58"),1)
			_box(69,24,12,18,near)
			_box(71,25,8,12,Color("fffac6"))
			_disc(75,31,11,Color("ffe7a960"))
		10:
			for j in 11:
				var x:float=j*20
				var e:float=81-(j*7)%17
				_box(x,e,19,132-e,half)
				_shape([x,e,x+11,e-18,x+20,e],half)
			for j in 6:
				var x:float=j*36-2
				var h:float=108-(j*9)%19
				_box(x,h,37,132-h,near)
				_shape([x,h,x+17,h-24,x+36,h],near)
				_box(x+6,h-19,4,16,near)
				for n in 3: _box(x+6+n*9,h+5,4,8,bright)
			_box(52,51,50,81,near)
			_shape([48,51,61,36,77,12,93,36,106,51],near)
			_line(77,5,77,28,near,2)
			_line(50,92,104,92,half,4)
			_disc(77,70,17,bright)
			for n in 12:
				var hand:=Vector2.UP.rotated(n*TAU/12.)
				_line(77+hand.x*13,70+hand.y*13,77+hand.x*16,70+hand.y*16,near,1.3)
			_line(77,70,73,61,near,2.2)
			_line(77,70,89,66,near,1.5)
			for n in 3: _box(60+n*14,101,6,18,half)
		11:
			_box(0,0,211,132,sky)
			for n in 26:
				var x:float=(n*37)%213
				_line(x,6+n%7*8,x-15,45+n%7*8,Color(bright,.2),1)
			_shape([0,85,28,76,53,89,98,81,136,73,172,84,211,71,211,132,0,132],half)
			_shape([0,113,31,109,73,95,108,112,161,103,187,115,211,109,211,132,0,132],near)
			_shape([75,132,91,27,119,27,135,132],near)
			_line(105,7,105,40,near,5)
			_disc(105,8,2.2,CORAL)
			for n in 5:
				var y:float=28+n*20
				var w:float=22+n*4
				_line(105-w,y,105+w,y,near,9)
				_line(105-w,y-3,105+w,y-3,MINT,1.6)
				if n<4:
					_line(105-w,y+20,105+w,y,near,5)
					_line(105-w,y+17,105+w,y-2,CORAL,1.3)
			for side in [-1.,1.]:
				_line(105+side*17,30,105+side*77,130,Color("94d8e5"),1)
			_line(16,115,192,115,near,6)
			for n in 9: _box(18+n*20,112,6,2,MINT)
		12:
			# Flash above the sea wall.
			_shape([0,83,23,78,44,59,85,85,105,80,156,90,199,66,211,78,211,132,0,132],half)
			_box(0,92,211,40,sky)
			for j in 17:
				_line(69+j*29%115,95+j*2,86+j*29%115,95+j*2,Color(bright,.7),1.4)
			_shape([0,92,31,83,68,86,103,132,0,132],near)
			_shape([44,102,53,36,68,36,78,102],WHITE)
			for j in 3:
				_box(51-j*2,46+j*18,20+j*4,9,Color("c94d36"))
			_box(46,31,29,6,near)
			_box(51,18,19,14,near)
			_box(54,20,13,10,bright)
			_shape([46,18,60,8,75,18],near)
			_shape([66,20,207,34,206,62,66,29],Color("fff4c836"))
		13:
			# Cut archways against the basin.
			_shape([0,69,48,41,98,76,143,60,175,35,211,71,211,132,0,132],half)
			_box(0,102,211,30,sky)
			for j in 18: _box((31*j)%195,103+(7*j)%28,14,1,Color(bright,.45))
			for j in 4:
				var center:=Vector2(26.4+j*52.8,85)
				_surface.draw_arc(center,22.,PI,TAU,20,near,9.,true)
				_box(j*52.8,77,9,36,near)
				_box(j*52.8,84,9,4,bright)
			_box(202,80,9,33,near)
			_box(0,47,211,13,near)
			_box(0,50,211,2,bright)
			for j in 19: _box(j*11.4,40,2,9,near)
		14:
			_shape([0,65,30,41,54,72,83,51,130,86,177,41,211,74,211,132,0,132],half)
			_shape([0,85,39,119,104,105,141,120,211,77,211,132,0,132],near)
			_line(0,63,211,10,near,2)
			_line(0,70,211,17,near,1)
			for j in 2:
				var x:=61+j*96
				var y:=48-j*24
				_line(x,y,x,y+17,near,3)
				_box(x-21,y+14,42,30,near)
				_box(x-18,y+18,36,13,bright)
				_box(x-1,y+17,3,15,near)
				_box(x-19,y+34,38,6,Color("d64e2c"))
		15:
			for j in 15:
				var h:=29+(j*39)%65
				_box(14*j,132-h,14,h,half)
			for j in 5:
				var h:=31+(j*31)%69
				_box(j*43,132-h,41,h,near)
				for a in 5: _box(j*43+6,137-h+a*6,23,2,bright)
			_box(62,19,65,113,near)
			_surface.draw_rect(Rect2(67,24,55,96),bright,false,2)
			for j in 3:
				_surface.draw_arc(Vector2(94,56),13.+j*4.,0,TAU,27,Color("6ff4ff"),1.3,true)
			_txt(75,100,"317",20,bright)
			_line(1,121,209,97,near,8)
			_line(1,118,209,94,MINT,1.5)
		16:
			_box(0,0,211,132,near)
			for row in 5:
				for i2 in 22:
					var h:=9+(i2*31+row*21)%11
					var ink:=half if (i2+row)%3 else Color("c78454")
					_box(i2*9.6,row*26+22-h,7,h,ink)
				_box(0,row*26+23,211,1,Color("e8bb75"))
			_shape([66,0,146,0,126,132,86,132],near)
			for j in 4: _line(71+j*9,0,83+j*9,132,half,1)
			_box(79,43,55,50,near)
			_box(79,43,55,3,bright)
			_txt(84,76,"021",21,bright)
		17:
			_box(0,100,211,32,Color("da5c2e"))
			for j in 20: _box((j*17)%180,101+(j*13)%29,25,1.5,bright)
			for j in 3:
				var x:=34+j*72
				var y:=22+((j+1)%2)*28
				_shape([x-14,y,x+14,y,x+29,110,x-29,110],near)
				_box(x-19,y-6,38,8,near)
				_box(x-17,y-8,34,3,bright)
				for t in 5: _line(x+(t-2)*6,y+3,x+(t-2)*10,109,bright,1)
			_box(0,84,211,9,near)
			_box(0,84,211,2,bright)
		18:
			_box(0,105,211,27,sky)
			for j in 12: _box(j*17,108+(j*13)%23,17,1.5,bright)
			for x in [49,105,166]:
				var y:int=16 if x==105 else 43
				_line(x,y,x,110,near,3)
				_line(x,y,x-37,107,near,1)
				_line(x,y,x+37,107,near,1)
				for j in 3:
					var w:=11+j*5
					var at:=y+4+j*17
					_shape([x-w,at,x+w,at,x+w+6,at+13,x-w-5,at+13],WHITE if j!=1 else Color("bc5034"))
					_box(x-w-3,at,2*w+6,2,near)
			_shape([21,99,188,99,161,118,41,118],near)
		19:
			_box(0,0,211,132,sky)
			for j in 37: _disc(4+j*19%203,6+j*13%68,1,Color(WHITE,.57))
			for j in 37:
				var y:=40+sin(j*.24)*8.
				_line(2+j*5.7,y-19,2+j*5.7,y+8,Color(MINT,.34),4)
			for j in 7:
				var x:=j*31
				var y:=29+j*19%55
				_shape([x,y+13,x+15,y,x+31,y+11,x+31,132,x,132],half)
				_shape([x,y+13,x+15,y,x+12,132,x,132],near)
			_shape([0,116,76,96,126,114,211,97,211,132,0,132],bright)
			_shape([78,116,104,90,128,116],near)
			_shape([94,115,104,101,112,115],CORAL)
		20:
			_shape([0,120,44,84,78,113,130,102,174,79,211,114,211,132,0,132],half)
			_shape([14,32,55,53,55,64,18,79,26,55],near)
			_box(75,73,62,17,near)
			_box(80,79,52,5,bright)
			_disc(107,53,30,near)
			for j in 51:
				var half_h:=sqrt(maxf(0.,1.-pow((j-25.)/25.,2.)))*30.
				_box(31+j*3,53-half_h,3.3,half_h*2.,WHITE if j not in [15,16,34,35] else Color("c95f32"))
			_box(185,61,5,71,near)
			_box(175,80,25,5,near)
			_disc(187,57,3,CORAL)
		21:
			var hub:=Vector2(119,62)
			for x in [-31,31]: _line(hub.x,hub.y,hub.x+x,127,near,5)
			_surface.draw_arc(hub,50.,0.,TAU,48,near,4.,true)
			_surface.draw_arc(hub,46.,0.,TAU,48,bright,1.35,true)
			for j in 16:
				var tip:=hub+Vector2.UP.rotated(j*TAU/16.)*50.
				_line(hub.x,hub.y,tip.x,tip.y,near,1.5)
				_box(tip.x-6,tip.y-1,12,11,near)
				_box(tip.x-4,tip.y+1,8,5,bright)
			for j in 10:
				var h:=13+j*17%25
				_box(j*21,132-h,21,h,near)
				_box(j*21+5,135-h,7,5,bright)
			_disc(hub.x,hub.y,5,near)
			_disc(hub.x,hub.y,2,bright)

func _glyph(x:float,y:float,fast:bool,c:Color) -> void:
	for j in [-4,4]:
		if fast:
			_line(x+j-3,y-7,x+j+3,y,c,2.8)
			_line(x+j+3,y,x+j-3,y+7,c,2.8)
		else:
			_line(x-7,y+j+3,x,y+j-3,c,2.8)
			_line(x,y+j-3,x+7,y+j+3,c,2.8)

func _field_guide() -> void:
	_box(926,147,211,220,Color("11262e"))
	_box(926,147,211,2,MINT)
	_txt(941,177,"补给图鉴    /    KIT",15,MINT)
	_glyph(950,205,true,SPEED)
	_txt(971,211,"疾速芯  ·  提速 8 秒",15,WHITE)
	_glyph(950,239,false,JUMP)
	_txt(971,245,"跃升芯  ·  跳高 8 秒",15,WHITE)
	_line(941,262,1122,262,EDGE)
	_fit(941,287,"靠近拾取  ·  %s 使用"%Keys.caption("gear"),15,SILVER,180)
	_fit(941,315,"一次只能携带 1 枚",15,SILVER,180)
	_fit(941,343,"重试恢复检查点背包",15,SILVER,180)

func _kit_glyph(x:float,y:float,kind:String) -> void:
	var c:=Supplies.tint(kind)
	match kind:
		"step":
			_line(x-7,y+1,x,y-6,c,2.6)
			_line(x,y-6,x+7,y+1,c,2.6)
			_line(x-7,y+6,x+7,y+6,c,2.6)
		"pin","lens":
			var pos:=Vector2(x,y-3 if kind=="pin" else y)
			_surface.draw_arc(pos,6.3 if kind=="pin" else 8.4,0.,TAU,4,c,2.1,true)
			if kind=="pin": _line(x,y+2,x,y+9,c,2.2)
			else: _disc(x,y,2.4,WHITE)
		_: _glyph(x,y,kind=="speed",c)

func _master_guide() -> void:
	var a:=_accent()
	_box(705,147,432,220,Color("11262e"))
	_box(705,147,432,2,a)
	_txt(723,178,"高阶篇    /    10–12",17,a)
	_txt(723,207,"第 10 章直接开放，通关后依次解锁后两章。",15,WHITE)
	_line(723,220,1118,220,EDGE)
	for j in 3:
		var kind:String=Supplies.ALL[j+2]
		var y:=247+j*32
		_kit_glyph(734,y-5,kind)
		_txt(755,y,Supplies.name_of(kind),16,Supplies.tint(kind))
		_txt(835,y,["起跳后再向前上方借力一次","设临时落点，坠落回到此处一次","直接接收附近一条回声线索"][j],15,WHITE)
	_fit(723,348,"自动拾取  ·  单格背包  ·  %s 使用  ·  无需道具也能通关"%Keys.caption("gear"),14,SILVER,397)

func _inventory(shade:Color) -> void:
	var boost:Dictionary=info.get("boost",{})
	var remaining:=float(boost.get("remaining",0.0))
	var stock:=str(info.get("stock",""))
	var active:=remaining>.001
	var kind:=str(boost.get("kind","")) if active else stock
	var tint:=Supplies.tint(kind)
	var key:=Keys.caption("gear")
	var headline:="补给  /  空"
	var hint:="靠近补给盒自动拾取"
	if not kind.is_empty():
		headline=Supplies.name_of(kind)
		hint="%s  ·  %s"%[key,Supplies.USES[kind]]
	if active:
		headline+="    %.1f s"%remaining
		hint="背包  /  空" if stock.is_empty() else "已备  /  "+Supplies.name_of(stock)
	if info.get("pin_active", false):
		_box(947,204,208,25,shade)
		_txt(961,222,"回溯钉已设  ·  限本段一次",13,Supplies.tint("pin"))
	_box(947,132,208,69,shade)
	_box(960,146,24,24,INK)
	if kind.is_empty():
		_line(967,158,977,158,tint,2)
		_line(972,153,972,163,tint,2)
	else:
		_kit_glyph(972,158,kind)
	_fit(993,163,headline,16,tint,150)
	_fit(961,188,hint,13,SILVER,181)
	if active: _box(947,198,208*clampf(remaining/8.,0,1),3,tint)

func _play() -> void:
	var a:=_accent()
	var total:=maxi(1,int(info.get("total",1)))
	var gate:=int(info.get("gate",0))
	var pos:=mini(total,gate+1)
	var shade:=Color("07161de2")
	_box(25,22,345,103,shade)
	_box(25,22,54,3,a)
	_fit(39,48,"%02d     /     %s"%[index+1,str(info.get("title",STAMPS[index]))],15,a,204)
	_txt(240,48,"%02d / %02d"%[pos,total],14,WHITE,114,HORIZONTAL_ALIGNMENT_RIGHT)
	_fit(39,80,str(info.get("objective","前往中继站")),20,WHITE,242)
	_txt(272,80,"%d m"%roundi(info.get("distance",0)),16,a,82,HORIZONTAL_ALIGNMENT_RIGHT)
	var w:=315.0/float(total)
	for i in total:
		_box(40+i*w,103,w-3,4,a if i<gate else (Color(a,0.65) if i==gate else EDGE))
	_box(947,22,208,103,shade)
	_box(1101,22,54,3,a)
	_txt(962,48,"计时  /  目标 %d 秒"%roundi(info.get("par",0)),13,SILVER)
	_txt(961,86,_stamp(maxf(0.01,float(info.get("elapsed",0.0)))),29)
	_txt(961,112,"重试  %02d     线索  %d / %d"%[info.get("falls",0),info.get("secrets",0),info.get("available",3)],14,a)
	if info.get("relay_active",false):
		_box(947,130,208,53,shade)
		_txt(960,152,"全程   "+_stamp(float(info.get("relay_time",0.0))),16,MINT)
		_txt(960,173,"含重试罚时   +%d 秒"%(5*int(info.get("relay_falls",0))),13,SILVER)
	else: _inventory(shade)
	_radar()
	_disc(590,330,3,Color("0d1e21cb"))
	_disc(590,330,1.25,WHITE)
	var hazard:=str(info.get("hint",""))
	if not hazard.is_empty():
		_box(25,129,172,30,shade)
		_box(25,129,3,30,Color("ff9175"))
		_fit(36,149,hazard,15,Color("ffaf94"),148)
	if _msg_time>0.0 and not _last_msg.is_empty():
		var fade:=clampf(_msg_time*4.0,0.,1.)
		_box(25,536,310,28,Color(INK,.87*fade))
		_fit(37,556,_last_msg,14,Color(a,fade),286)
	_box(25,571,219,65,shade)
	_txt(40,601,"%.1f  m/s"%float(info.get("speed",0)),22,WHITE)
	_fit(40,625,str(info.get("state","站立")),14,a,185)
	var running:=bool(info.get("sprint",false))
	var tint:=a if running else SILVER
	_box(168,583,62,25,Color(tint,.14))
	_txt(168,601,"疾跑" if running else "步行",14,tint,62,HORIZONTAL_ALIGNMENT_CENTER)
	_box(932,571,223,65,shade)
	_fit(946,598,("第一人称" if info.get("first",false) else "第三人称")+"     ·     %s 切换"%Keys.caption("view"),15,WHITE,194)
	_fit(946,624,"%s  重新尝试     ESC  暂停"%Keys.caption("restart"),14,SILVER,194)

func _radar() -> void:
	var pts:Variant=info.get("route",[])
	if not (pts is Array or pts is PackedVector3Array) or pts.size()<2: return
	var pos:Vector3=info.get("player_pos",Vector3.ZERO)
	var goal:Vector3=info.get("goal_pos",Vector3.ZERO)
	var yaw:=float(info.get("yaw",0.0))
	var center:=Vector2(99,203)
	_disc(99,203,61,Color("08161dcc"))
	_surface.draw_arc(center,59.0,0,TAU,48,Color(SILVER,0.38),1,true)
	_surface.draw_arc(center,30.0,0,TAU,48,Color(SILVER,0.19),1,true)
	var scale_px:=1.55
	var prev:=Vector2.ZERO
	var layered:=index==11 or index>=Story.COAST_START
	for i in pts.size():
		var q:Vector3=pts[i]-pos
		var p:=Vector2(q.x,q.z).rotated(yaw)*scale_px
		if i>0:
			var d:=p-prev
			var dd:=d.length_squared()
			if dd>0.0001:
				var t:=clampf(-prev.dot(d)/dd,0,1)
				var nearest:=prev+d*t
				if nearest.length_squared()<54.0*54.0:
					var m:=-prev.dot(d)/dd
					var gap:=sqrt(maxf(0.0,(54.0*54.0-(prev+d*m).length_squared())/dd))
					var opacity:=.8
					if layered:
						var height:float=lerpf(pts[i-1].y,pts[i].y,t)
						opacity*=1.-.9*smoothstep(5.,10.,absf(height-pos.y))
					_surface.draw_line(center+prev+d*maxf(0.0,m-gap),center+prev+d*minf(1.0,m+gap),Color(_accent(),opacity),3.0,true)
		prev=p
	if info.has("switch_path"):
		var cut:Dictionary=info.switch_path
		for step in 16:
			var p:Vector3=cut.from.lerp(cut.to,(step+.5)/16.)-pos
			var offset:=Vector2(p.x,p.z).rotated(yaw)*scale_px
			if offset.length()<53.: _surface.draw_circle(center+offset,1.36,Color("cba0ff"))
	var items:Array=info.get("gear",[])
	for i in items.size():
		if int(info.get("taken",0)) & (1<<i): continue
		var v:Vector3=items[i].point-pos
		if layered and absf(v.y)>7.: continue
		var off:=Vector2(v.x,v.z).rotated(yaw)*scale_px
		if off.length_squared()>2704.0: continue
		var at:=center+off
		_box(at.x-4,at.y-4,8,8,INK)
		_box(at.x-2.5,at.y-2.5,5,5,Supplies.tint(items[i].kind))
	if info.has("clue_points"):
		var range_m:float = info.get("lens_reach",12.0)
		_surface.draw_arc(center,range_m*scale_px,0,TAU,36,Color("64e7ffbd"),1.2,true)
		for j in info.clue_points.size():
			if int(info.clue_mask) & (1<<j): continue
			var delta:Vector3=info.clue_points[j]-pos
			var off:=Vector2(delta.x,delta.z).rotated(yaw)*scale_px
			if off.length()>50.0 or absf(delta.y)>4.0: continue
			var pt:=center+off
			_surface.draw_arc(pt,4,0.,TAU,4,Supplies.tint("lens"),2.,true)
			if delta.length()<=range_m: _disc(pt.x,pt.y,2.,WHITE)
	var to:=goal-pos
	var p:=center+(Vector2(to.x,to.z).rotated(yaw)*scale_px).limit_length(51.0)
	_disc(p.x,p.y,5,INK)
	_disc(p.x,p.y,3.5,_accent())
	_shape([91,211,99,193,107,211,99,207],WHITE)

func _pause() -> void:
	var a:=_accent()
	_box(47,94,482,471,Color("081a20f6"))
	_box(47,94,73,3,a)
	_txt(81,144,_act_name()+"     /     CH. %02d"%(index+1),15,a)
	_txt(79,203,"暂停",40,WHITE)
	_fit(81,244,str(info.get("title",STAMPS[index]))+"     ·     "+_stamp(float(info.get("elapsed",0.0))),19,SILVER,413)
	_line(81,270,493,270,EDGE)
	var relay:=bool(info.get("relay_active",false))
	if relay:
		_paragraph(81,302,"全程 "+_stamp(float(info.get("relay_time",0)))+"   ·   重试加 5 秒。退出不保留本次接力。",412,16,2,MINT)
	else:
		_paragraph(81,302,"检查点  %02d / %02d     ·     %s"%[info.get("gate",0),info.get("total",0),"本章进度已保存" if info.get("saved",true) else "未能保存到本机"],412,16,2,MINT)
	_button("resume","继续奔跑    /    ESC",true)
	_button("replay","重开全程   /   X" if relay else "重开本章   /   X")
	_button("settings","游戏设置   /   F4")
	_button("back","退出全程接力" if relay else "返回章节选择")
	var digest:=str(info.get("briefing",""))
	var radio:=str(info.get("radio",""))
	if not digest.is_empty() or not radio.is_empty():
		_box(666,132,460,150,Color("081a20ed"))
		_txt(689,166,"中继频道     /     07",14,a)
		if radio.is_empty():
			_paragraph(689,202,digest,418,16,3,WHITE)
		else:
			_paragraph(689,195,radio,418,15,2,WHITE)
			if not digest.is_empty():
				_paragraph(689,240,digest,418,14,2,SILVER)
	_box(666,307,460,224,Color("081a20ed"))
	_txt(689,347,"跑者备忘     /     MOVEMENT",14,a)
	var toggle:=true
	var host:=get_parent()
	if host and host.get("settings"): toggle=bool(host.settings.options.get("toggle_sprint",true))
	var tips:=[
		"%s %s疾跑     ·     %s 跳跃或攀上"%[Keys.caption("sprint"),"切换" if toggle else "按住",Keys.caption("jump")],
		"%s 撑跃、抓边     ·     %s / %s 滑铲、落地翻滚"%[Keys.caption("grab"),Keys.caption("crouch"),Keys.caption("crouch",1)],
		"按住 %s 蓄力，松开远跳     ·     空中 %s 俯冲翻滚"%[Keys.caption("precision"),Keys.caption("dive")],
		"经典接力不提供道具" if relay else "靠近补给自动拾取     ·     %s 使用     ·     可携带 1 枚"%Keys.caption("gear")
	]
	for i in tips.size(): _fit(689,384+i*38,tips[i],16,WHITE,416)

func _finish() -> void:
	var a:=_accent()
	var relay:=bool(info.get("relay_active",false))
	var length:=Story.RELAY_LENGTH if relay else STAMPS.size()
	var last:=index==length-1 or index in [Story.MASTER_START-1,Story.COAST_START-1]
	_box(60,70,1060,545,Color("071920f7"))
	_box(60,70,107,3,a)
	_txt(101,129,"R / L     V6    ·      %02d   /   %02d"%[index+1,length],15,a)
	_fit(99,197,"全线复明" if last else "接力完成",42,WHITE,427)
	_txt(101,242,str(info.get("title",STAMPS[index])),21,SILVER)
	_surface.draw_set_transform(Vector2(101,280),0.0,Vector2(2.05,2.05))
	_scene(index)
	_surface.draw_set_transform(Vector2.ZERO)
	_line(566,104,566,580,EDGE)
	_txt(614,128,"终章    /    EPILOGUE" if last else "章节汇报    /    RELAY LOG",15,a)
	_paragraph(614,172,str(info.get("outro","")),457,18,5,WHITE)
	_line(615,286,1076,286,EDGE)
	_txt(614,320,"本次 "+_stamp(float(info.get("elapsed",0.0))),22)
	_txt(613,351,"最佳  "+_stamp(float(info.get("best",0.0))),16,SILVER)
	_stars(936,322,int(info.get("run_stars",1)),a,16)
	_txt(615,393,"重试  %02d 次      ·      线索  %d / %d"%[info.get("falls",0),info.get("secrets",0),info.get("available",3)],16,WHITE)
	var result:="邮路已通。集齐邮路 30 段回声可读到另一封信。" if last else "下一章已解锁。"
	if index==Story.COAST_START-1: result="高阶篇完成。选关时按 End 可直达远岸邮路。"
	if index==8: result="北岸任务完成。选关时按 0 可前往高阶篇。"
	if index==4 and not relay: result="已解锁「越界试炼」及经典五章接力。"
	if info.get("pb",false): result="刷新个人最佳！  "+result
	if relay:
		result="全程  "+_stamp(float(info.get("relay_time",0.0)))+"    ·    罚时 +%d 秒"%(5*int(info.get("relay_falls",0)))
		if last:
			result+=("    ·    新纪录！" if info.get("relay_pb",false) else "    ·    最佳  "+_stamp(float(info.get("relay_best",0.0))))
	if not info.get("saved",true): result="本次进度未能写入本机。"
	_fit(614,431,result,15,MINT,460)
	_button("next","查看全部章节    /    ENTER" if last else "下一章    /    ENTER",true)
	_button("replay","重开全程   /   X" if relay else "重跑本章   /   X")
	_button("back","退出接力   /   ESC" if relay and not last else "章节选择   /   ESC")
