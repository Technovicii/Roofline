extends PanelContainer
## A reference frame, never a second camera or a new marker. The paper
## stays alive underneath, including keyboard position and surveyed layer.
const SITES := [
	{"task_a": ["market-a","朝北看，沿蓝布下的木坡上染布廊。"],
	 "task_b": ["market-b","攀上双旗台，向右前方的钟楼飞。"]},
	{"task_a": ["harbor-a","面朝南，从「西楼登记」旁的斜坡起跑。"],
	 "task_b": ["harbor-b","站上 02 号吊臂，向北看红白灯塔。"],
	 "harbor_winch":["harbor-c","从南面找「02 · 灯塔」牌，沿坡登吊机。"]},
	{"task_a": ["station-a","朝北进红色 01 号门，登高找电机。"],
	 "task_b": ["station-b","朝北进青色 02 号门，去钟下的楼梯。"]}]
const DIRECTORY := "res://assets/v64/approaches/"
const CTA := "看入口照片"
const KEY_HINT := "拖动平移  /  滚轮缩放  /  右键复位  /  Ctrl+Enter 键盘"

var path: String
var image: TextureRect
var toggle: Button
var hint: Label
var gentle := false
var motion: Tween

static func install(ui, row: Control, tag: Label, locate: Button) -> void:
	var nav=ui.story.nav
	var id: String=nav.marked_id()
	# Browsing an unrelated challenge or mailbox is not the same as asking
	# for directions to an assignment; only an explicit pin may override it.
	if id=="":
		if nav.panel!=0: return
		id=nav.current()
	var sheet: Array=SITES[ui.story.current].get(id,[])
	if sheet.is_empty(): return
	var address:=DIRECTORY+str(sheet[0])+".jpg"
	if not ResourceLoader.exists(address): return
	var note: Dictionary=nav.advise(id)
	if not note.has("via_name"): return
	var card:=new()
	card.hide()
	card.name="StreetPhoto"
	card.path=address
	card.gentle=ui.story.reduce_motion()
	card.hint=tag
	card.mouse_filter=Control.MOUSE_FILTER_STOP
	card.mouse_force_pass_scroll_events=false
	card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel",ui._box(Color("#0c1c26"),Color("#506c79"),7,12.))
	ui.paper_atlas.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer=ui._v(card,6)
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var header: Label=ui._text("入口照片   /   "+str(note.via_name),17,ui.ACCENT,true)
	column.add_child(header)
	card.image=TextureRect.new()
	card.image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	card.image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.image.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(card.image)
	column.add_child(ui._text(sheet[1],17,ui.INK,true))
	card.toggle=ui._chip(CTA,card.flip,row)
	card.toggle.accessibility_name=CTA+" · "+str(note.via_name)
	ui.paper_atlas.focus_entered.connect(card.dismiss)
	locate.pressed.connect(card.dismiss)
	for tab in ui._layers:tab.pressed.connect(card.dismiss)

func flip() -> void:
	if visible:
		dismiss()
		return
	if not image.texture: image.texture=load(path) as Texture2D
	if not image.texture: return
	show()
	toggle.text="回到地图"
	toggle.accessibility_name="回到地图"
	hint.text="点击照片返回  /  Ctrl+Enter 操作地图"
	if not gentle:
		image.modulate.a=.28
		motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		motion.tween_property(image,"modulate:a",1.,.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func dismiss() -> void:
	if not visible:return
	if motion and motion.is_running(): motion.kill()
	hide()
	toggle.text=CTA
	toggle.accessibility_name=CTA
	if not get_parent().has_focus():hint.text=KEY_HINT

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		accept_event()
		if e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:dismiss()
