extends CanvasLayer
## One proportional canvas keeps text and hitboxes aligned in a letterboxed
## or ultrawide window. Keep active-play information at the edges.
const Route = preload("res://game/escape/route.gd")
const Keys = preload("res://game/keybindings.gd")
const FONT = preload("res://assets/ui-font.otf")
const SIZE := Vector2(1220,684)
const NIGHT := Color("08141eef")
const TINT := Color("0b1b26d8")
const BASE := Color("152d39")
const EDGE := Color("3c5561")
const TEXT := Color("fff7e9")
const SUB := Color("adc3cb")
const SKY := Color("70eddd")
const SUN := Color("ffc375")
const RISK := Color("ff887d")
const ACTIONS := {"start":"开始逃亡","shuffle":"换一条路","menu":"主界面","resume":"继续跑","retry":"同路重跑",
	"new":"换路再跑","board":"选难度","end":"收手结算","best":"纪录路线"}
var d
var s := Control.new()
var veil := ColorRect.new()
var mode := ""
var hit := {}
var over := ""

func setup(director: Node) -> void:
	d = director
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 14
	name = "Skywatch"
	add_child(veil)
	add_child(s)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	s.size = SIZE
	s.draw.connect(_draw)
	s.gui_input.connect(_mouse)
	s.mouse_exited.connect(_unhover)
	get_viewport().size_changed.connect(_resize)
	close()

func _resize() -> void:
	var screen := get_viewport().get_visible_rect().size
	var zoom := minf(screen.x/SIZE.x,screen.y/SIZE.y)
	s.scale = Vector2.ONE*zoom
	s.position = (screen-SIZE*zoom)*.5
	veil.size = screen
	refresh()

func _process(_dt: float) -> void:
	if mode!="play" or not d.active: return
	visible = d.game.phase=="play" and not d.clean

func swap(section: String) -> void:
	mode = section
	over = ""
	hit.clear()
	s.mouse_default_cursor_shape = Control.CURSOR_ARROW
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE if mode=="play" else Control.MOUSE_FILTER_STOP
	veil.color = Color("08182633") if mode=="select" else Color("06121cba")
	veil.visible = mode!="play"
	show()
	_resize()

func refresh() -> void: s.queue_redraw()

func close() -> void:
	mode = ""
	hit.clear()
	hide()

func _unhover() -> void:
	if over=="": return
	over = ""
	s.mouse_default_cursor_shape = Control.CURSOR_ARROW
	refresh()

func _pick(point: Vector2) -> String:
	for id in hit:
		if hit[id].has_point(point): return id
	return ""

func _mouse(event: InputEvent) -> void:
	if not d.active or mode=="play" or d.game.settings_open() or d.game.phase=="guide": return
	if event is InputEventMouseMotion:
		var next := _pick(event.position)
		if next==over: return
		over = next
		s.mouse_default_cursor_shape = Control.CURSOR_ARROW if over=="" else Control.CURSOR_POINTING_HAND
		refresh()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var id := _pick(event.position)
		if id!="":
			s.accept_event()
			d.command(id)

func _box(x: float,y: float,w: float,h: float,c: Color) -> void:
	s.draw_rect(Rect2(x,y,w,h),c)

func _text(txt: String,x: float,y: float,px: int,c: Color=TEXT,w := 0.,align := 0) -> void:
	var size := px
	if w>0:
		var width := FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if width>w: size = maxi(10,floori(px*w/width))
	s.draw_string(FONT,Vector2(x,y),txt,align as HorizontalAlignment,w if w>0 else -1.,size,c)

func _mid(txt: String,x: float,y: float,px: int,c: Color,w: float) -> void:
	_text(txt,x-w*.5,y,px,c,w,HORIZONTAL_ALIGNMENT_CENTER)

func _end(txt: String,x: float,y: float,px: int,c: Color,w: float) -> void:
	_text(txt,x-w,y,px,c,w,HORIZONTAL_ALIGNMENT_RIGHT)

func _diamond(x: float,y: float,r: float,col: Color) -> void:
	var pts := PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)])
	s.draw_colored_polygon(pts,col)

func _seal(x: float,y: float,col: Color) -> void:
	for i in 3:
		var p := Vector2(x+i*10,y)
		s.draw_colored_polygon(PackedVector2Array([p,p+Vector2(6,0),p+Vector2(17,-21),p+Vector2(11,-21)]),col)

func _draw() -> void:
	if not d.active or mode=="": return
	hit.clear()
	match mode:
		"select": _brief()
		"play": _play()
		"pause","done": _recap()

func _buttons(x: float,y: float,w: float,h: float) -> void:
	var ids: Array = d.options()
	var other := (w-52.-9.*(ids.size()-1))/ids.size()
	for i in ids.size():
		var id: String = ids[i]
		var focus: bool = i==d.focus
		var size := other+52. if focus else other
		var r := Rect2(x,y,size,h)
		hit[id] = r
		var c := SUN if id=="end" else SKY
		s.draw_rect(r,c if focus else (EDGE if over==id else BASE))
		var title: String = ("Enter  /  " if focus else "")+ACTIONS[id]
		_mid(title,r.get_center().x,r.get_center().y+6,17,NIGHT if focus else TEXT,size-14)
		x += size+9

func _brief() -> void:
	var book: Dictionary = d.records[int(d.hard)]
	var tint := RISK if d.hard else SKY
	_box(651,26,544,632,NIGHT)
	_box(651,26,544,4,tint)
	_seal(684,84,tint)
	_text("天际逃亡",743,88,36)
	_end("S K Y   P U R S U I T",1163,83,14,SUB,167)
	_text("每过一区都在提速，巡隼抗干扰。七档封顶。",684,128,18,SUB,478)
	for i in 2:
		var x := 684.+244*i
		var sel: bool = int(d.hard)==i
		var id := "classic" if i==0 else "storm"
		var r := Rect2(x,154,233,83)
		hit[id] = r
		s.draw_rect(r,Color("1f3a45") if sel or over==id else BASE)
		s.draw_rect(r,tint if sel else EDGE,false,1.5)
		_text("经典追逐" if i==0 else "风暴追逐",x+16,186,21,tint if sel else TEXT)
		_text("领先 16 米  /  11.2 → 20 m/s" if i==0 else "领先 12.5 米  /  12.8 → 24 m/s",x+16,218,15,SUB,199)
		if sel: _diamond(x+207,179,6,tint)
	_text("最高 %d 分    /    最远 %d m"%[book.score,book.distance],684,270,16,TEXT,314)
	_end("路线  %06d"%d.code,1160,270,15,tint,143)
	_box(684,291,477,1,EDGE)
	_text("自动疾跑",684,328,21)
	_end("横移控制方向，鼠标只管视角",1161,326,15,SUB,292)
	var lateral := Keys.caption("left")+"  /  "+Keys.caption("right")
	var low := Keys.caption("crouch")+"  /  "+Keys.caption("crouch",1)
	_control(684,349,lateral,"左右变线",TEXT)
	_control(928,349,Keys.caption("back"),"按住减速",TEXT)
	_control(684,395,Keys.caption("jump"),"跳断口",SUN)
	_control(928,395,low,"按住滑铲",SKY)
	_control(684,441,Keys.caption("grab"),"抓边 / 撑跃",SUN)
	_control(928,441,"Tab","按住后视",TEXT)
	_text("见金色箭头起跳，青色箭头滑铲，分岔时提前选边。",684,518,16,SUB,477)
	_buttons(684,547,477,56)
	_text("← →  难度        ↑ ↓  选操作        Esc  主界面",684,636,15,SUB,477)
	_box(25,481,579,177,NIGHT)
	_text("沿途补给",46,517,19,TEXT)
	_end("光片每枚 15 分   /   过障与连招可加分",580,516,15,SUB,416)
	var effects: Array = ["坠落拉回",Keys.caption("gear")+" 空中补跳","短暂干扰巡隼","吸取光片","抵挡抓捕","双方减速 9.5%","过障光片双倍","矮箱自动撑跃"]
	for i in mini(8,Route.ITEMS.size()):
		var xp := 52.+137*(i%4)
		var yp := 544.+58*(i/4)
		_diamond(xp,yp,6,Route.COLORS[i])
		_text(Route.ITEMS[i],xp+14,yp+6,16,Route.COLORS[i])
		_text(effects[i],xp-6,yp+31,14,SUB,124)

func _control(x: float,y: float,key: String,txt: String,col: Color) -> void:
	_box(x,y,100,35,BASE)
	_mid(key,x+50,y+24,16,col,90)
	_text(txt,x+111,y+24,17,TEXT,118)

func _recap() -> void:
	var done := mode=="done"
	var book: Dictionary = d.records[int(d.hard)]
	var c := RISK if done else SKY
	_box(159,82,902,520,NIGHT)
	_box(159,82,902,4,c)
	_seal(192,143,c)
	_text(d.result if done else "追逐已暂停",248,148,32,TEXT,432)
	_end(("风暴" if d.hard else "经典")+"   /   路线 %06d"%d.code,1029,142,17,SUB,277)
	_box(193,171,836,1,EDGE)
	_text("%d"%d.score(),190,250,57,SUN,345)
	_text("本局得分    /    第 %d 档    ·    最高 %.1f m/s"%[d.tier,d.max_pace],194,283,16,SUB,392)
	_end("%.1f m"%d.furthest,1028,241,42,TEXT,400)
	_end("用时 %.1f 秒    /    %s"%[d.time,Route.DISTRICTS[Route.district(d.stream.head)]],1028,283,17,SUB,414)
	var left := ["距离  × 2","光片  %d  /  其中 %d 枚双倍"%[d.chips,d.hot_chips],"过障与动作奖励"]
	var right := ["通过障碍","最长连过","技巧衔接"]
	var a := [floori(d.furthest)*2,(d.chips+d.hot_chips)*15,d.bonus]
	var b := [d.clears,d.best_streak,d.style_count]
	for i in 3:
		var y := 333.+38*i
		_text(left[i],194,y,17,SUB)
		_end(str(a[i]),571,y,18,TEXT,146)
		_text(right[i],654,y,17,SUB)
		_end(str(b[i]),1027,y,18,TEXT,145)
	_box(193,431,836,1,EDGE)
	if done:
		var record := "本机新纪录" if d.best else "已保存至本机"
		if not d.saved: record = "存档写入失败"
		_text("%s    /    最高 %d 分    /    最远 %d m"%[record,book.score,book.distance],194,468,17,SKY,620)
		_end("索扣救援  %d 次"%d.retries,1027,468,16,SUB,192)
	else:
		_text("F4 设置    /    F1 连招    /    按住 Tab 后视",194,467,16,SUB,431)
		_end("收手保留成绩；重跑或回主界面不计分",1027,467,16,SUN,367)
	_buttons(194,492,833,53)
	_text("← →  选操作        Esc  "+("选难度" if done else "继续跑"),194,579,15,SUB)

func _play() -> void:
	# Keep the route clear. Obstacle labels, action tips, keys and score
	# toasts have no centre-screen layer. The selector is the place to learn.
	var h = d.hunter
	var zone := Route.district(d.stream.head)
	var accent: Color = Route.ACCENTS[zone]
	var threat: Color = RISK if h.alert else (SUN if h.gap<14 else SKY)
	_box(24,22,254,86,TINT)
	_box(24,22,4,86,accent)
	_text(Route.DISTRICTS[zone]+"    /    "+("风暴" if d.hard else "经典"),41,48,16,accent,131)
	_end("%d 分"%d.score(),263,48,16,TEXT,110)
	_text("%d m"%floori(d.furthest),40,91,33,TEXT,139)
	_end("%d 连过"%d.streak,263,87,17,SUN,86)
	_box(28,105,250,3,EDGE)
	_box(28,105,250*fposmod(d.furthest,256.)/256.,3,accent)
	_box(952,22,244,86,TINT)
	_text(("巡隼逼近" if h.alert else ("巡隼减速" if h.stunned>.0 else "巡隼距离")),968,48,16,threat,112)
	_end("后视" if d.back_view else ("%.1f 秒"%h.stunned if h.stunned>0. else ("抗扰 %.1f s"%h.resistance if h.resistance>0. else "追逐中")),1180,48,14,SUB,91)
	_text("%.1f m"%maxf(0.,h.gap),967,86,28,threat,118)
	_end("%.1f m/s"%h.speed,1180,84,16,SUB,90)
	_box(968,96,212,4,EDGE)
	_box(968,96,212*clampf((h.gap-1.65)/22.,0.,1.),4,threat)
	if h.alert:
		_box(0,0,5,684,RISK)
		_box(1215,0,5,684,RISK)
	var tone := SUN if d.tier>=5 else accent
	if d.calm>0.: tone = SKY
	_box(24,585,225,72,TINT)
	_text("速度  %d / 7"%d.tier,40,614,16,tone,99)
	_end("%.1f m/s"%d.forward_speed,233,615,18,TEXT,106)
	for i in 7:
		_box(40+28*i,631,24,7,tone if i<d.tier else EDGE)
	_box(911,585,285,72,TINT)
	_diamond(932,606,6,SUN)
	_text(d.message if d.message!="" else "光片  %d"%d.chips,945,612,15,SUN,92)
	var power := ""
	if d.blaze>0.: power += "×2  %ds"%ceili(d.blaze)
	if d.magnet>0.: power += "  磁 %ds"%ceili(d.magnet)
	if d.calm>0.: power += "  定 %ds"%ceili(d.calm)
	_end(power,1180,612,14,SKY,145)
	var colors := [0,1,4,7]
	for i in 4:
		if colors[i]>=Route.ITEMS.size(): continue
		var on: bool = [d.hook,d.step,d.shield,d.assist][i]
		var tint: Color = Route.COLORS[colors[i]] if on else Color("8597a1")
		if on: _diamond(932+i*66,636,3.5,tint)
		_text(Route.ITEMS[colors[i]],941+i*66,642,15,tint,49)
