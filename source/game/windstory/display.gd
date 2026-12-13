extends CanvasLayer
## Live stage photography, no baked menu images. The running HUD stays
## against the top trim. Large subtitles are only present on stopped shots.
const F = preload("res://assets/ui-font.otf")
const Keys = preload("res://game/keybindings.gd")
const SIZE := Vector2(1280.,720.)
const INK := Color("091622")
const NIGHT := Color("081520f5")
const NAVY := Color("0b1c2bda")
const SURFACE := Color("152c3a")
const PAPER := Color("f8f2dd")
const TIDE := Color("83dacf")
const BRASS := Color("ffbd72")
const MUTED := Color("b0c7ce")
const TRACK := Color("425e68")
const FAINT := Color("63889477")
const CAPTIONS := {"archive":"查看履历","menu":"主界面","shelf":"章节目录","resume":"继续","retry":"本章重来","cancel":"保留进度","confirm":"确认重来","back":"返回"}
var d
var sheet := Control.new()
var veil := ColorRect.new()
var area := {}
var over := ""
var mode := ""

func setup(host: Node) -> void:
	d = host
	name = "SoundArchive"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	add_child(veil)
	add_child(sheet)
	sheet.size = SIZE
	sheet.draw.connect(_draw)
	sheet.gui_input.connect(_mouse)
	sheet.mouse_exited.connect(func():
		over = ""
		refresh())
	get_viewport().size_changed.connect(_resize)
	close()

func _resize() -> void:
	var screen := get_viewport().get_visible_rect().size
	var zoom := minf(screen.x/SIZE.x,screen.y/SIZE.y)
	sheet.scale = Vector2.ONE*zoom
	sheet.position = (screen-SIZE*zoom)*.5
	veil.size = screen
	refresh()

func _process(_dt: float) -> void:
	if mode=="play": visible = d.active and d.game.phase=="play" and not d.clean
	if mode=="cache": refresh()

func swap(id: String) -> void:
	mode = id
	over = ""
	area.clear()
	sheet.mouse_default_cursor_shape = Control.CURSOR_ARROW
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE if mode=="play" else Control.MOUSE_FILTER_STOP
	veil.visible = mode not in ["play","talk"]
	veil.color = Color("050e1940") if mode=="shelf" else Color("07121dae")
	show()
	_resize()

func refresh() -> void: sheet.queue_redraw()

func close() -> void:
	mode = ""
	area.clear()
	hide()

func _mouse(event: InputEvent) -> void:
	if not d.active or mode=="play" or d.game.phase=="guide": return
	if not event is InputEventMouse: return
	var next := ""
	for id in area:
		if area[id].has_point(event.position):
			next = id
			break
	if event is InputEventMouseMotion:
		if next==over: return
		over = next
		sheet.mouse_default_cursor_shape = Control.CURSOR_ARROW if over=="" else Control.CURSOR_POINTING_HAND
		refresh()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and next!="":
		sheet.accept_event()
		d.command(next)

func _rect(x: float,y: float,w: float,h: float,col: Color) -> void:
	sheet.draw_rect(Rect2(x,y,w,h),col)

func _label(txt: String,x: float,y: float,px: int,col: Color=PAPER,w := 0.,align:=0) -> void:
	var size := px
	if w>0:
		var width := F.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if width>w: size = maxi(10,floori(px*w/width))
	sheet.draw_string(F,Vector2(x,y),txt,align as HorizontalAlignment,w if w>0 else -1.,size,col)

func _cent(txt: String,x: float,y: float,px: int,col: Color,w: float) -> void:
	_label(txt,x-w*.5,y,px,col,w,HORIZONTAL_ALIGNMENT_CENTER)

func _right(txt: String,x: float,y: float,px: int,col: Color,w: float) -> void:
	_label(txt,x-w,y,px,col,w,HORIZONTAL_ALIGNMENT_RIGHT)

func _sound(x: float,y: float,scale: float,col: Color) -> void:
	var a := [4,8,15,7,11,23,31,15,8,21,12,7,10,4]
	for i in a.size():
		var h: float = a[i]*scale
		_rect(x+i*4.*scale,y-.5*h,1.65*scale,h,col)

func _button(id: String,caption: String,x: float,y: float,w: float,h: float,px:=17) -> void:
	var hot: bool = over==id or (over=="" and d.options().find(id)==d.focus)
	area[id] = Rect2(x,y,w,h)
	_rect(x,y,w,h,BRASS if hot else SURFACE)
	_cent(caption,x+w*.5,y+h*.5+px*.355,px,INK if hot else PAPER,w-20.)
	if not hot: _rect(x,y+h-1.,w,1.,TRACK)

func _tag(txt: String,x: float,y: float) -> void:
	_sound(x,y-5.,.65,BRASS)
	_label(txt,x+49.,y,14,TIDE)

func _panel(x: float,y: float,w: float,h: float) -> void:
	_rect(x,y,w,h,NIGHT)
	_rect(x,y,w,2.,TRACK)
	_rect(x,y,w*.16,2.,BRASS)

func _act() -> String:
	if d.chosen==10: return "秋日自由行"
	if d.can_continue(d.chosen): return "继续本章"
	if d.chosen<d.unlocked: return "重温本章"
	return "进入序章" if d.chosen==0 else "进入下一章"

func _chapter_name(id: int) -> String:
	if id==0: return "序章"
	if id==9: return "尾声"
	if id==10: return "归来"
	return "第%s章"%"一二三四五六七八"[id-1]

func _draw() -> void:
	area.clear()
	if not d.active: return
	match mode:
		"shelf": _shelf()
		"talk": _talk()
		"play": _play()
		"pause","retry": _pause()
		"archive": _ledger()
		"finish": _complete()
		"cache": _cache()
		"hearing","fork": _choices()
		"journal": _journal()
		"missing":
			_panel(300.,250.,680.,220.)
			_label(d.feedback,342.,325.,19,PAPER,598.)
			_button("back","返回主界面",342.,370.,206.,50.)

func _shelf() -> void:
	# Graded negative space at the left edge, authored district on the right.
	for i in 90:
		var opacity := 1.-smoothstep(.50,1.,float(i)/89.)
		_rect(i*11.,0.,11.2,720.,Color(.018,.054,.084,.89*opacity))
	_tag("04    /    剧情模式      ·      WIND  /  CARVED",68.,70.)
	_label("逆风之城",64.,168.,69,PAPER)
	_label("风 蚀 的 边 界",70.,212.,24,BRASS)
	_rect(68.,253.,466.,1.,FAINT)
	_label("雁回市    /    林渡的声音档案",68.,294.,17,MUTED)
	_right("%02d   /   10"%mini(d.unlocked,10),527.,294.,16,TIDE,130.)
	var idx: int = d.chosen
	for i in 11:
		var x := 68.+i*43.
		var enable: bool = i<=d.unlocked
		var name_id := "jump%d"%i
		if enable: area[name_id] = Rect2(x,313.,41.,43.)
		var on := i==idx or over==name_id
		_rect(x,315.,37.,37.,BRASS if on else (SURFACE if enable else Color("10202bd6")))
		_cent("%02d"%i if enable else "·",x+18.5,340.,15,INK if on else (TIDE if enable else TRACK),36.)
		if i<d.unlocked: _rect(x+5.,349.,27.,2.,TIDE if not on else INK)
	var title: String = "秋日无尽自由行" if idx==10 else d.BOOK[idx].title
	var caption: String = "去七个街区找回声音，重走风暴过去后的路。" if idx==10 else d.BOOK[idx].quote
	_label(_chapter_name(idx)+"    "+title,68.,413.,26,PAPER,526.)
	_label("「"+caption+"」",61.,458.,17,MUTED,524.)
	_button("start",_act()+"    Enter",68.,513.,190.,53.)
	_button("archive","履历",268.,513.,122.,53.)
	_button("menu","主界面",400.,513.,130.,53.)
	_label("←  →   选章       Enter   确认       Esc   返回",68.,622.,14,MUTED)
	_label("每处铜盘自动记路。对话时可点击画面翻页。" if d.saved else "无法写入本地档案，请检查存储权限。",68.,657.,14,TIDE if d.saved else BRASS)

func _talk() -> void:
	area.next = Rect2(Vector2.ZERO,SIZE)
	_rect(0.,0.,1280.,39.,INK)
	_rect(0.,681.,1280.,39.,INK)
	_label("%02d    /    %s"%( [d.chapter,d.place_name] ),52.,26.,14,TIDE,434.)
	_right(d.label,1228.,26.,14,PAPER,550.)
	_rect(88.,519.,1104.,136.,Color("071520eb"))
	_rect(88.,519.,4.,136.,BRASS)
	var s: String = d.lines[d.line_no]
	var split := s.find("｜")
	var speaker: String = s.left(split) if split>=0 else (d.BOOK[d.chapter].title if d.after=="go" and d.chapter<10 else d.label)
	var text := s.substr(split+1) if split>=0 else s
	_sound(124.,553.,.65,BRASS)
	_label(speaker,173.,559.,18,BRASS,650.)
	_right("%02d  /  %02d"%[d.line_no+1,d.lines.size()],1155.,556.,14,MUTED,140.)
	var rows := [""]
	for chara in text:
		var row: String = rows[-1]
		if F.get_string_size(row+chara,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>880. and chara not in ["。","，","？","！","、","；","…","”","："]:
			rows.append(chara)
		else: rows[-1] += chara
	for i in rows.size():
		_label(rows[i],124.,599.+i*32.,22,PAPER,918.)
	_right("Enter    下一句" if d.line_no+1<d.lines.size() else "Enter    继续",1155.,630.,14,TIDE,122.)
	if d.after=="go" and d.line_no==d.lines.size()-1:
		var caption := "%s  疾跑    %s  跳跃 / 下落按住滑翔    %s  护腕牵引    Tab  手记"%[Keys.caption("sprint"),Keys.caption("jump"),Keys.caption("gear")]
		if d.open_route(): caption = "任意顺序    靠近铜盘按 Enter 交谈    Tab 标记地点"
		if d.chapter==3 and d.part==1: caption = "六年前    /    追上林苒"
		if d.chapter==4 and d.done==15: caption = "自由奔跑    /    雨里不必看路标"
		if d.wander: caption = "Tab  自由换区与查看线索    每区藏有一卷磁带"
		_cent(caption,640.,706.,15,TIDE,1198.)

func _play() -> void:
	if d.chapter==4 and d.done==15: return
	var z: float = -d.p.position.z
	var t: float = -d.CACHE_POINTS[d.part].z if d.collecting else d.target_slot*40.
	var dx: float = d.target_x-d.p.position.x
	var dz := t-z
	var dist := roundi(Vector2(dx,dz).length())
	var local := Vector3(dx,0.,-dz).rotated(Vector3.UP,-d.p.yaw)
	var direction := "回头  " if local.z>1.6 and local.z>absf(local.x) else ""
	if absf(local.x)>1. and absf(local.x)>absf(local.z)*.70:
		direction = "往左  " if local.x<0. else "往右  "
	var message: String = d.prompt if not d.prompt.is_empty() else d.target_text
	var accent: Color = BRASS if d.prompt!="" else PAPER
	_rect(28.,23.,326.,68.,NAVY)
	_rect(28.,23.,3.,68.,BRASS if d.prompt!="" else TIDE)
	_label("%02d   /   %s"%( [d.chapter,d.place_name] ),45.,46.,13,TIDE,168.)
	_right("Tab   手记",337.,46.,13,MUTED,96.)
	_label(message,45.,75.,17,accent,194.)
	_right(direction+"%d m"%dist,337.,74.,15,accent,96.)
	_rect(28.,91.,326.,2.,TRACK)
	_rect(28.,91.,326.*clampf(z/240.,0.,1.),2.,TIDE)
	for i in range(1,7):
		_rect(28.+326.*float(i)/6.-2.,89.,4.,6.,BRASS if d.target_slot==i else MUTED)
	if d.race>=0.:
		_rect(994.,23.,257.,75.,NAVY)
		_label("银线   /   小周   %.2f"%d.RUN_TIME,1012.,46.,13,MUTED)
		_right("%.2f"%d.race,1233.,47.,17,BRASS,96.)
		_rect(1012.,62.,221.,4.,TRACK)
		_rect(1012.,62.,221.*clampf((z-80.)/160.,0.,1.),4.,BRASS)
		_rect(1012.,77.,221.,4.,TRACK)
		_rect(1012.,77.,221.*clampf(d.race/d.RUN_TIME,0.,1.),4.,TIDE)
	else:
		_rect(1074.,23.,177.,41.,NAVY)
		var detail := "护腕" if not d.stage.soaring else "滑翔"
		if d.stage.reel>0.: detail = "%.1f s"%d.stage.reel
		_label(detail,1090.,50.,15,BRASS if d.stage.reel>0. else TIDE)
		_right("%.1f m/s"%d.p.get_speed(),1236.,50.,15,PAPER,84.)
		_rect(1074.,64.,177.*(1.-d.stage.reel/2.8),2.,TIDE)

func _pause() -> void:
	_panel(362.,88.,556.,544.)
	var retry := mode=="retry"
	_tag("雁回市    /    暂停",411.,144.)
	_label("从本章起点重来？" if retry else d.place_name,411.,216.,33,PAPER,454.)
	var text := "只会覆盖这一章的临时落点。已解锁章节保留。" if retry else "%s    /    铜盘 %02d     ·     %d m"%[_chapter_name(d.chapter),d.post,d.post*40]
	_label(text,411.,257.,17,MUTED,458.)
	for i in d.options().size():
		var id: String = d.options()[i]
		_button(id,CAPTIONS[id],411.,295.+i*61.,458.,50.)
	_label("Esc   返回     /     对话与听证均可暂停",411.,586.,14,TIDE,458.)

func _choices() -> void:
	var route := mode=="fork"
	_panel(207.,111.,866.,498.)
	_tag("长夜    /    分岔的灯火" if route else "天亮以前    /    个人陈述",264.,166.)
	_label("两条路，由你先走一条。" if route else "你希望他们记下什么？",264.,226.,33)
	var note := "许遥会调度另一组接应。你的选择将改变北岸的展品。" if route else "林渡的陈述会进入公共档案。三种选择都不等于原谅。"
	_label(note,264.,270.,17,MUTED,741.)
	var items: Array = d.FORKS if route else d.PLEAS
	for i in items.size():
		_button(d.options()[i],"%d       /       %s"%[i+1,items[i]],264.,312.+i*74.,752.,60.,20)
	_label("数字键选择    /    方向键切换，Enter 确认",264.,572.,14,TIDE)

func _journal() -> void:
	_panel(73.,46.,594.,626.)
	_tag("个人手记    /    %s"%d.place_name,114.,99.)
	_label("秋日换乘" if d.wander else d.BOOK[d.chapter].title,114.,156.,29,PAPER,509.)
	if d.wander:
		for i in 7:
			var status := "已收录" if d.heard&(1<<i) else "未收录"
			_button("route"+str(i),"%s     /     %s"%( [d.Stage.DISTRICT_TEXT[i],status] ),114.,181.+48.*i,510.,40.,16)
		_label(d.CACHE_CLUES[d.part],114.,541.,15,BRASS,508.)
	elif d.open_route():
		var note := "三份证词缺一不可。访谈后去 240 m 修理店。" if d.chapter==1 else ("可直接前往 240 m 的听证会。" if d.chapter==6 else "未完成的撤离由专业队接手。240 m 连廊汇合。")
		_label(note,114.,194.,16,MUTED,505.)
		for i in d.BOOK[d.chapter].beats.size():
			var caption := "%03d m    /    %s"%( [d.STOPS[d.chapter][i]*40,d.BOOK[d.chapter].beats[i].name] )
			if d.done&(1<<i):
				_label(caption+"   已记录",126.,242.+54.*i,16,TIDE,495.)
			else:
				_button("pin"+str(i),caption,114.,213.+54.*i,510.,44.,16)
		_label("点击目标只标记方向。到场后按 Enter 交谈。",114.,511.,15,MUTED,508.)
	else:
		_label("「"+d.BOOK[d.chapter].quote+"」",106.,208.,17,MUTED,528.)
		_rect(114.,244.,502.,1.,FAINT)
		_label("目的地",114.,285.,16,TIDE)
		_label(d.target_text if d.target_text!="" else "无路线 · 在雨中自由奔跑",114.,323.,23,PAPER,512.)
		var guide := "跟着铜盘走，靠近目标自动交谈。"
		if d.chapter==7: guide = "断桥前按 %s、按住 %s。失手可在 200 m 处叫应急桥。"%[Keys.caption("gear"),Keys.caption("jump")]
		if d.chapter==3 and d.part==0: guide = "琉璃上收脚仍会滑行。反向蹬地可以刹住。"
		_label(guide,114.,372.,17,MUTED,508.)
		_label("%s  牵引前方平台    /    下落按住 %s  滑翔"%[Keys.caption("gear"),Keys.caption("jump")],114.,423.,16,BRASS,508.)
		_label("%s  回最近铜盘      F1  动作表      F2  隐藏界面"%Keys.caption("restart"),114.,462.,16,TIDE,508.)
	_button("resume","返回    /    Tab",114.,563.,510.,54.)
	_label("自动存档    ·    已落盘" if d.saved else "自动存档失败，请检查储存空间。",114.,646.,13,MUTED if d.saved else BRASS)

func _ledger() -> void:
	_panel(151.,60.,978.,600.)
	_tag("雁回市    /    个人履历",208.,115.)
	var title := "你走过的路"
	_label(title,208.,176.,33,PAPER,850.)
	_rect(208.,204.,864.,1.,FAINT)
	var short := "未抵达"
	var info := [
		["01     /     街巷调查","三段证词已归档" if d.unlocked>=2 else short],
		["02     /     银线天际","个人最快    %.2f s"%d.race_best if d.race_best>0. else short],
		["06     /     居民委托","自愿协助    %d / 5"%d.count(d.favors) if d.unlocked>=7 else short],
		["07     /     船厂撤离","亲自接应    %d / 3    ·    专业队接应    %d / 3"%[d.count(d.saved_residents),3-d.count(d.saved_residents)] if d.branch>=0 else short],
		["07     /     博物馆展品",["名单原件    ·    历史档案复制件","手写原档    ·    救援名单副本"][d.branch] if d.branch>=0 else short],
		["08     /     我的陈述",d.PLEAS[d.plea] if d.plea>=0 else short],
		["10     /     秋日之声","已收集    %d / 7    ·    自由换乘已开放"%d.count(d.heard) if d.unlocked==10 else "完成尾声后开放"]
	]
	for i in info.size():
		_label(info[i][0],208.,244.+42.*i,16,MUTED,337.)
		_label(info[i][1],535.,244.+42.*i,17,TIDE if info[i][1]!=short else TRACK,526.)
	_button("back","返回",208.,554.,244.,54.)
	if d.heard>0: _button("listen","重听磁带",470.,554.,244.,54.)
	if not d.saved: _label("进度未能写入磁盘。",208.,637.,14,BRASS)

func _complete() -> void:
	_panel(151.,108.,978.,504.)
	_tag("雁回市    /    %s归档"%_chapter_name(d.chapter),208.,163.)
	_label(d.BOOK[d.chapter].title,208.,227.,36,PAPER,856.)
	_label("「"+d.BOOK[d.chapter].quote+"」",199.,277.,19,MUTED,862.)
	_rect(208.,314.,864.,1.,FAINT)
	var items := [
		["本次里程","%.0f m"%d.footprint],["护腕牵引","%d 次"%d.hooks],["展开滑翔翼","%d 次"%d.glides],["失足","%d 次"%d.faults]
	]
	if d.chapter==2: items[3] = ["天空赛道最快","%.2f s"%d.race_best]
	if d.chapter==6: items[3] = ["完成委托","%d / 5"%d.count(d.favors)]
	if d.chapter==7: items[3] = ["接应居民","%d / 3"%d.count(d.saved_residents)]
	for i in items.size():
		_label(items[i][0],208.+223.*i,352.,15,MUTED)
		_label(items[i][1],208.+223.*i,393.,24,TIDE)
	var line: String = "下一章    /    "+(d.BOOK[d.chosen].title if d.chosen<10 else "秋日无尽自由行    ·    七区的声音磁带已开放")
	if d.chapter==7: line = d.FORKS[d.branch]+("    /    已接通应急桥" if d.assisted else "    /    断桥已跨越")
	if d.chapter==8: line = "陈述已收入公共档案    /    "+d.PLEAS[d.plea]
	_label(line if d.saved else "章节完成，但未能写入磁盘。",208.,454.,17,BRASS,864.)
	_button("start",_act(),208.,500.,269.,54.)
	_button("archive","履历",489.,500.,153.,54.)
	_button("shelf","章节目录",654.,500.,204.,54.)
	_button("menu","主界面",870.,500.,202.,54.)

func _cache() -> void:
	_panel(197.,142.,886.,428.)
	var i: int = d.note_found
	_tag("声音档案室     /     %02d     %s"%[i+1,d.Stage.DISTRICT_TEXT[i]],251.,206.)
	_label(d.SOUNDS[i],251.,282.,34,PAPER,750.)
	_label(d.TAPES[i],251.,356.,20,MUTED,769.)
	var r: AudioStreamPlayer = d.recorder
	var percent := r.get_playback_position()/r.stream.get_length() if r.playing and r.stream!=null else 1.
	for bar in 128:
		var h := 4.+(1.+sin(float(bar)*1.418+i))*(4.+3.*cos(bar*.168+i*.16))
		_rect(251.+bar*6.,402.-h*.5,3.,h,TIDE if float(bar)<128.*percent else TRACK)
	_button("back","返回履历",251.,448.,230.,54.)
	_right("←   →     切换已收录的磁带",1018.,481.,16,TIDE,408.)
