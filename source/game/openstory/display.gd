extends CanvasLayer
const DeskPrint = preload("res://game/openstory/handoff.gd")
## Direction-only pocket compass in play. Full bearings, landmark notes,
## voluntary challenges and deliveries live on the pause-safe map.
const Compass = preload("res://game/openstory/field_compass.gd")
const Keys = preload("res://game/keybindings.gd")
const Letters = preload("res://game/openstory/letters.gd")
const Cases = preload("res://game/openstory/cases.gd")
var compass: Control

const FONT = preload("res://assets/ui-font.otf")
const Map = preload("res://game/openstory/atlas.gd")
const DoorPhoto = preload("res://game/openstory/door_photo.gd")
const Postmark = preload("res://game/v63menu/postmark.gd")
const INK := Color("#eff6f2")
const SILVER := Color("#abbec6")
const ASH := Color("#718995")
const ACCENT := Color("#e8b47c")
const MINT := Color("#8de3bd")
var root: Control
var screen: Control
var overlay: Control
var dim: ColorRect
var story
var place: Label
var _place_panel: Control
var status: Label
var tip: Label
var small: Label
var pulse: Label
var tint: ColorRect
var _motion: Tween
var _toast_time := 0.
var _focus: Button
var paper_atlas
var _layers: Array[Button] = []
var _layer_key: Label

func setup(owner_node: Node) -> void:
	story = owner_node
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	tint = ColorRect.new()
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.color = Color("#0a121a")
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.hide()
	root.add_child(tint)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	var left := _strip(overlay,.0,.0,Vector2(22,20),Vector2(338,69))
	_place_panel = left.get_parent()
	var line := _h(left,9)
	place = _text("",20,INK)
	line.add_child(place)
	_flex(line)
	small = _text("手记  Tab   /   操作  F1",14,SILVER)
	small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(small)
	compass = Compass.new()
	compass.position = Vector2(22,77)
	compass.size = Vector2(316,76)
	overlay.add_child(compass)
	compass.hide()
	var right := _strip(overlay,1.,.0,Vector2(-362,22),Vector2(-24,76))

	status = _text("",16,INK)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(status)
	pulse = _text("",15,MINT,true)
	pulse.hide()
	pulse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(pulse)
	var middle := _strip(overlay,.5,1.,Vector2(-218,-92),Vector2(218,-26))
	tip = _text("",20,INK)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(tip)
	middle.get_parent().hide()
	close()

func _strip(at: Control, ax: float, ay: float, from: Vector2, upto: Vector2) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = ax
	panel.anchor_right = ax
	panel.anchor_top = ay
	panel.anchor_bottom = ay
	panel.offset_left = from.x
	panel.offset_top = from.y
	panel.offset_right = upto.x
	panel.offset_bottom = upto.y
	panel.add_theme_stylebox_override("panel",_box(Color("#12212bdf"),Color("#7193a44b"),10,12))
	at.add_child(panel)
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation",4)
	panel.add_child(body)
	return body

func _small_space(body: Control) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = 1.
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(c)

func _box(fill: Color, edge: Color, radius: int, margin: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = margin
	b.content_margin_right = margin
	b.content_margin_top = margin*.78
	b.content_margin_bottom = margin*.78
	return b

func _text(words: String, size_px: int, color: Color, wrap := false) -> Label:
	var n := Label.new()
	n.text = words
	n.add_theme_font_override("font",FONT)
	n.add_theme_font_size_override("font_size",size_px)
	n.add_theme_color_override("font_color",color)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return n

func _but(text_value: String, action: Callable, parent: Control, highlight := false) -> Button:
	var b := Button.new()
	b.text = text_value
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	b.add_theme_color_override("font_focus_color",Color.WHITE)
	b.add_theme_stylebox_override("normal",_box(Color("#24414a") if highlight else Color("#182a34"),Color("#5e969e") if highlight else Color("#344956"),8,12))
	b.add_theme_stylebox_override("hover",_box(Color("#284451"),Color("#84b7b9"),8,12))
	b.add_theme_stylebox_override("pressed",_box(Color("#33535b"),Color("#b3e7d8"),8,12))
	var fs := _box(Color.TRANSPARENT,MINT,8,0.)
	fs.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",fs)
	b.custom_minimum_size.y = 42
	b.pressed.connect(action)
	parent.add_child(b)
	if not is_instance_valid(_focus): _focus = b
	return b

func _v(parent: Control, spacing := 12) -> VBoxContainer:
	var n := VBoxContainer.new()
	n.add_theme_constant_override("separation",spacing)
	parent.add_child(n)
	return n

func _h(parent: Control, spacing := 14) -> HBoxContainer:
	var n := HBoxContainer.new()
	n.add_theme_constant_override("separation",spacing)
	parent.add_child(n)
	return n

func _flex(parent: Control) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(gap)

func _clean() -> void:
	if _motion and _motion.is_running(): _motion.kill()
	tint.hide()
	compass.hide()
	if is_instance_valid(screen):
		root.remove_child(screen)
		screen.queue_free()
		screen = null
	_focus = null
	paper_atlas = null
	_layers.clear()
	_layer_key = null

func _open(across: Vector2, down: Vector2, solid := true) -> VBoxContainer:
	tint.hide()
	_clean()
	root.show()
	overlay.visible = not solid
	prompt("")
	dim = ColorRect.new()
	dim.color = Color("#071016b8") if solid else Color("#07101646")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	screen = dim
	var panel := PanelContainer.new()
	panel.anchor_left = across.x
	panel.anchor_right = across.y
	panel.anchor_top = down.x
	panel.anchor_bottom = down.y
	panel.add_theme_stylebox_override("panel",_box(Color("#11212bee"),Color("#506c79"),17,24))
	screen.add_child(panel)
	return _v(panel,11)

func _reveal(focus := true) -> void:
	if not is_instance_valid(screen): return
	if not story.reduce_motion():
		screen.modulate.a = .0
		_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_motion.tween_property(screen,"modulate:a",1.,.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if focus and is_instance_valid(_focus): _activate_focus.call_deferred(_focus)

func _activate_focus(control: Button) -> void:
	if is_instance_valid(control) and control==_focus and control.is_inside_tree(): control.grab_focus()

func _kicker(parent: Control,text_value: String,color := ACCENT) -> void:
	parent.add_child(_text(text_value,13,color))

func close() -> void:
	_clean()
	root.hide()

func play() -> void:
	_clean()
	root.show()
	overlay.show()
	prompt("")

func prompt(words: String) -> void:
	if tip.text != words: tip.text = words
	tip.get_parent().get_parent().visible = not words.is_empty()

func instruments(id: String, mission: String, unobstructed: bool) -> void:
	place.text = id
	status.text = mission
	_place_panel.visible = unobstructed
	status.visible = not mission.is_empty()
	status.get_parent().get_parent().visible = unobstructed and (not mission.is_empty() or _toast_time>0.)
	if not unobstructed: compass.hide()

func toast(words: String) -> void:
	pulse.text = words
	_toast_time = 3.8
	pulse.show()

func _process(dt: float) -> void:
	if _toast_time>0.:
		_toast_time = maxf(0.,_toast_time-dt)
		if _toast_time<=0.: pulse.hide()

func enter_fade() -> void:
	if story.reduce_motion(): return
	if _motion and _motion.is_running(): _motion.kill()
	tint.show()
	tint.modulate.a = 1.
	root.move_child(tint,0)
	_motion = create_tween()
	_motion.tween_property(tint,"modulate:a",0.,.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_callback(tint.hide)

func loading(district: String) -> void:
	var body := _open(Vector2(.32,.68),Vector2(.38,.62))
	dim.color = Color("#08151c")
	_kicker(body,"巡 回 联 络   /   ROOFLINE",ACCENT)
	body.add_child(_text("前往 "+district,31,INK))
	var status_label := _text("街区载入中  /  Esc 返回",15,SILVER)
	body.add_child(status_label)
	if not story.reduce_motion():
		_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
		_motion.tween_property(status_label,"modulate:a",.48,.6).set_trans(Tween.TRANS_SINE)
		_motion.tween_property(status_label,"modulate:a",1.,.6).set_trans(Tween.TRANS_SINE)

func instrument_panel(panel: Control) -> void:
	_clean()
	root.show()
	overlay.hide()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = panel
	root.add_child(panel)
	_reveal(false)

func shelf(data: Array, state: Array, is_return: bool) -> void:
	var body := _open(Vector2(.08,.92),Vector2(.07,.93))
	_kicker(body,"ROOFLINE  /  第四模式    开放街区")
	body.add_child(_text("三声收到",42,INK))
	var finished: bool = story.ending_available()
	var checked_in: bool = finished and story.home.checked_in
	body.add_child(_text(Cases.dispatch_intro(state,checked_in),18,SILVER,true))
	_small_space(body)
	var row := _h(body,14)
	for i in range(data.size()):
		var d: Dictionary = data[i]
		var note := Cases.dispatch_card(d,int(state[i][0]),finished,checked_in)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",_box(Color("#172c36"),Color("#4d6570"),10,13))
		row.add_child(card)
		var col := _v(card,9)
		var accent := Color(str(d.get("accent","#e8b47c")))
		var picture := "res://assets/v64/portraits/%s.jpg"%["market","harbor","station"][i]
		if ResourceLoader.exists(picture):
			var photo := TextureRect.new()
			photo.texture = load(picture) as Texture2D
			photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.custom_minimum_size.y = 109
			photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(photo)
		var caption_row := _h(col,6)
		var col_title := _v(caption_row,3)
		col_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_kicker(col_title,"街区  0%d   /   %s" % [i+1,note[0]],accent)
		col_title.add_child(_text(d.name,25,INK))
		var stamp := Postmark.new()
		stamp.set_district(i,accent)
		caption_row.add_child(stamp)
		col.add_child(_text(note[1],16,INK,true))
		col.add_child(_text(note[2],15,SILVER,true))
		_flex(col)
		var index := i
		var active_here: bool = i==story.current and (is_return or story.has_saved_foothold(i))
		var entry := _but("继续探索  →" if active_here else "进入街区  →",func(): story.travel(index),col,i == story.current)
		entry.accessibility_name = ("继续探索 " if active_here else "进入街区 ")+str(d.name)
		if active_here and not is_return: entry.tooltip_text = "优先回到上次安全落脚处"
		if i == story.current: _focus = entry
	_flex(body)
	var footer := _h(body)
	if is_return:
		_but("返回当前街区",story.resume,footer)
	_flex(footer)
	if story.ending_available(): _but("听取三地回信",story.ending,footer,true)
	_but("返回主界面",story.game._show_menu,footer)
	_reveal()

func _chip(txt: String, action: Callable, parent: Control, strong := false) -> Button:
	var b := _but(txt,action,parent,strong)
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size",15)
	return b

func select_layer(index: int) -> void:
	if not is_instance_valid(paper_atlas): return
	story.nav.atlas_layer = clampi(index,0,2)
	paper_atlas.choose_floor(story.nav.atlas_layer)
	for i in _layers.size():
		var b: Button = _layers[i]
		var active: bool = i==story.nav.atlas_layer
		b.add_theme_stylebox_override("normal",_box(Color("#284a55") if active else Color("#172b34"),MINT if active else Color("#41535f"),8,10))
		b.add_theme_color_override("font_color",MINT if active else SILVER)
	if is_instance_valid(_layer_key):
		_layer_key.text = "▲ 你   ◆ 目标   ● 街坊   ○ 地标"
		var target: String = story.nav.current()
		if target.is_empty() or target=="@pin": return # a free pin has no certified elevation
		if not target.begins_with("@") and not story.stage.anchors.has(target): return
		var at: Vector3 = story.nav.current_position(target)
		if at.is_finite() and not paper_atlas.layer_matches(at.y):
			_layer_key.text = "↑ 目标在高处 · 切换「高处」" if story.nav.atlas_layer==1 else "↓ 目标在街面 · 切换「街面」"

func journal(stage: Node, data: Dictionary, flags: Array, choice: int, pins: Array[Dictionary], focus_task := false) -> void:
	var stay: bool = is_instance_valid(paper_atlas)
	var keyboard: bool = stay and paper_atlas.has_focus()
	var key_at: Vector2 = paper_atlas.key_position if keyboard else Vector2.INF
	var body := _open(Vector2(.038,.962),Vector2(.043,.957))
	var heading := _h(body,12)
	heading.add_child(_text(data.name+"  /  街区手记",24,INK))
	var tally := _text("三地通报  %d / 3"%story.posted(),15,MINT)
	tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_child(tally)
	_flex(heading)
	_sound_label(heading)
	var page: int = story.nav.panel
	var handed := Letters.count(int(story.found_mail[story.current]) & int(story.thanked_mail[story.current]))
	var practice = story.trials
	_chip("委托",story.chart_jobs,heading,page==0)
	_chip("回执送达  %d / 3"%handed,func():story.chart_mail(story.nav.cur_page),heading,page==1)
	if practice.enabled()>0:
		_chip("挑战  %d / %d"%[practice.count(),practice.enabled()],func():practice.show(story,practice.page),heading,page==2)
	_chip("罗盘  开" if story.nav.show_nav else "罗盘  关",story.chart_toggle,heading,story.nav.show_nav)
	_chip("关闭  [Tab]",story.resume,heading)
	var row := _h(body)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var chart := _v(row,6)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper_atlas = Map.new()
	paper_atlas.custom_minimum_size = Vector2(408,316)
	paper_atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper_atlas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper_atlas.survey(stage)
	paper_atlas.pins = pins
	paper_atlas.player = story.p.position
	paper_atlas.yaw = float(story.p.yaw)
	paper_atlas.accent = Color(str(data.get("accent","#e8b47c")))
	paper_atlas.zoom = story.nav.zoom
	paper_atlas.pan = story.nav.pan
	paper_atlas.key_position = story.nav.keyboard_point
	paper_atlas.target_chosen.connect(story.chart_pin)
	chart.add_child(paper_atlas)
	var tabs := _h(chart,8)
	var level_label := _text("地图分层",14,SILVER)
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tabs.add_child(level_label)
	for j in 3:
		var layer_idx: int = j
		var item := _chip(["综合","街面","高处"][j],func():select_layer(layer_idx),tabs)
		_layers.append(item)
	if "workshop" in story: story.workshop.journal(self,tabs)
	_flex(tabs)
	_layer_key = _text("",14,SILVER)
	_layer_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tabs.add_child(_layer_key)
	select_layer(story.nav.atlas_layer)
	var help_row := _h(chart,6)
	var atlas_help := _text("拖动平移  /  滚轮缩放  /  右键复位  /  Ctrl+Enter 键盘",14,SILVER)
	atlas_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	help_row.add_child(atlas_help)
	_flex(help_row)
	var locate := _chip("定位自己",paper_atlas.center_player,help_row)
	locate.accessibility_name = "定位自己，保留地图缩放"
	DoorPhoto.install(self,help_row,atlas_help,locate)
	paper_atlas.focus_entered.connect(func(): atlas_help.text="方向键移动  /  +/- 缩放  /  End 定位  /  Enter 标记")
	paper_atlas.focus_exited.connect(func(): atlas_help.text="拖动平移  /  滚轮缩放  /  右键复位  /  Ctrl+Enter 键盘")
	var side := _v(row,7)
	side.custom_minimum_size.x = 401
	if page==1: _letters_page(side,data,focus_task)
	elif page==2 and practice.enabled()>0: _practice_page(side,data,focus_task)
	else: _orders(side,data,flags,choice,focus_task)
	_flex(side)
	var footer := _h(body,9)
	var target: String = story.nav.current()
	var primary: bool = story.nav.override!=""
	if target!="":
		var point: Vector3 = story.nav.current_position(target)
		var gap: Vector3 = point-story.p.global_position
		var distance := Vector2(gap.x,gap.z).length()
		var offset := "" if target=="@pin" else ("   与你同高" if absf(gap.y)<1. else ("   比你高 %.0f m" if gap.y>0. else "   比你低 %.0f m")%absf(gap.y))
		var caption := "定位  %s   %.0f m%s"%[story.nav.title(target),distance,offset]
		var goal := _chip(caption,func():paper_atlas.center_on(point),footer)
		var preview := paper_atlas.get_node_or_null("StreetPhoto") as DoorPhoto
		if preview: goal.pressed.connect(preview.dismiss)
		goal.accessibility_name = "在地图定位 " + story.nav.title(target)
		goal.tooltip_text = "把目标移回地图中，不改变标记、图层或缩放"
		goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif story.vistas[story.current]: footer.add_child(_text("已记入街景  /  %s"%story.VISTAS[story.current][0],15,MINT))
	else: footer.add_child(_text("随意探索，或在地图上选一处感兴趣的地标。",15,SILVER))
	_flex(footer)
	if primary: _chip("清除标记",story.chart_back,footer)
	if story.nav.advise(target).has("via"): _chip("标记"+str(story.nav.advise(target).get("via_name","接近点")),story.chart_via,footer)
	if story._replay_job>=0: _chip("停止重送",story._finish_replay,footer)
	if practice.active>=0: _chip(practice.stop_label(),func():practice.finish(story),footer)
	_chip("三个街区",story.show_shelf,footer)
	_chip("回到街区",story.resume,footer,true)
	if keyboard and not focus_task:
		paper_atlas.key_position = key_at
		paper_atlas.grab_focus.call_deferred()
	elif not stay: _reveal()
	elif is_instance_valid(_focus): _activate_focus.call_deferred(_focus)

## A manual pin identifies its own landmark and foothold. Leaving a page open
## while looking around must not present an unrelated assignment as its cue.
func _manual_note(side: Control, data: Dictionary, ordinary: String) -> bool:
	var id: String = story.nav.override
	if id=="" or id==ordinary: return false
	var title: String = story.nav.title(id)
	if title.is_empty(): return false
	if id=="@pin":
		_kicker(side,"自由标记  /  到达后自动清除",ACCENT)
		side.add_child(_text("只标街面方位，不指定楼层或路线。右下可清除标记，不用退出当前页。",16,SILVER,true))
		return true
	var dest: String = story.nav.via if id=="@via" else id
	var hint: Dictionary = story.nav.advise(dest)
	_kicker(side,"入口参考  /  到达后转回目标" if id=="@via" else "地图标记",ACCENT)
	side.add_child(_text(title,19,INK,true))
	if id=="@via":
		side.add_child(_text("从这里接近"+story.nav.title(dest)+"。也可以自行找路。",16,SILVER,true))
	elif data.npcs.has(id):
		var actor: Dictionary = data.npcs[id]
		var letter := Letters.RESIDENTS.find(id)
		if Letters.pending(story,letter):
			side.add_child(_text("收信人  /  "+str(actor.role),16,MINT,true))
			side.add_child(_text("你带着《%s》。到%s身边按 Enter 交给对方，回信会留在「回执」页。"%[Letters.NAMES[story.current][letter],actor.name],16,INK,true))
			return true
		side.add_child(_text(str(actor.role)+"  /  到身边按 Enter 交谈。",16,MINT,true))
		var job: int = int(actor.get("job",-1))
		if id in story.trials.IDS:
			var index: int = story.trials.IDS.find(id)
			side.add_child(_text(str(actor.done if story.trials.earned(index) else actor.first),16,SILVER,true))
		elif id=="station_cook":
			var meal=story.stage.get_node_or_null("NightMeal")
			if is_instance_valid(meal):
				var words:="餐车旁有位老人。她在等人帮忙给北楼送夜饭。"
				if meal.served: words="夜饭送到了。禾婆婆给其中一碗多添了什么？"
				elif meal.rolling: words="饭篮正在去北楼的路上。"
				elif meal.ordered: words="已接单。要是掉下去了，踩东边的五只箱子回到接饭台。"
				side.add_child(_text(words,16,SILVER,true))
		elif Letters.delivered(story,letter):
			_kicker(side,"《%s》  /  对方已回信"%Letters.NAMES[story.current][letter],MINT)
			side.add_child(_text(Letters.REACTIONS[story.current][letter],16,SILVER,true))
		elif letter>=0 and not story.letters_known(letter):
			side.add_child(_text("可以问问%s，有没有等着送的信。"%actor.name,16,SILVER,true))
		elif letter>=0:
			side.add_child(_text("《%s》的线索已记在「回执」页。"%Letters.NAMES[story.current][letter],16,SILVER,true))
		elif job>=0 and job<data.tasks.size():
			side.add_child(_text(story.objective_copy(job),16,SILVER,true))
	elif story._is_observation(id) or id=="lookout":
		side.add_child(_text("站稳后按 Enter 观景。计时运送和挑战中暂停开放。",16,MINT,true))
	elif id=="exit":
		side.add_child(_text("到换乘点按 Enter 选择街区，也可以直接在右下角切换。",16,MINT,true))
	elif story._task_index(id)>=0:
		var action: String = story.nav.caption(id)
		side.add_child(_text("这里已处理，仍可自由前往。" if action=="已处理" else "按 Enter  /  "+action,16,MINT,true))
	if hint.has("approach"): side.add_child(_text(str(hint.approach),16,INK,true))
	if hint.has("retry"): side.add_child(_text("没赶上时  /  "+str(hint.retry),15,SILVER,true))
	var move: String = story.nav.movement(dest)
	if move!="": side.add_child(_text(move,15,MINT,true))
	return true

func _orders(side: Control, data: Dictionary, flags: Array, choice: int, focus_task: bool) -> void:
	var tasks: Array = data.tasks
	for i in range(tasks.size()):
		var flag := int(flags[i])
		var order := i
		var state := "已完成" if flag&4 else ("进行中" if flag&8 else "未接")
		if story._replay_job==i: state = "重送中"
		var card := _chip("%s  ·  %s  /  %s" % ["主线" if i==0 else "支线",tasks[i].title,state],func():story.track(order),side,i==choice)
		if i==choice and focus_task: _focus = card
	var id: String = story.nav.destination(choice)
	if _manual_note(side,data,id): return
	side.add_child(_text(story.objective_title(choice),19,INK,true))
	side.add_child(_text(story.objective_copy(choice),16,SILVER,true))
	if story.nav.both(choice):
		var pair:=_h(side,7)
		if story.nav.fixed_order(choice):
			_chip("切换先去的地点  /  已固定",story.chart_swap,pair)
			_chip("恢复就近",story.chart_nearby,pair)
		else:
			_chip("切换先去的地点  /  默认就近",story.chart_swap,pair)
	if choice==0 and int(flags[choice])&4:
		side.add_child(_text(story.next_dispatch(),16,MINT,true))
		if story.ending_available(): _chip("听取回信，回访街坊",story.ending,side,true)
		else: _chip("选择要去的街区",story.show_shelf,side,true)
	if story._replay_job<0 and story.trials.active<0 and int(flags[choice])&4 and story._timed(choice):
		_chip("再送一趟  /  取货开始计时",func():story._start_replay(choice),side,true)
	elif id!="":
		var hint: Dictionary = story.nav.advise(id)
		if not hint.is_empty():
			_kicker(side,"到达后按 Enter  /  "+story.nav.caption(id),MINT)
			side.add_child(_text(str(hint.get("approach","")),16,INK,true))
			if story._replay_job==choice and story._replay_step==1:
				var client: String = data.npcs["optional_npc" if choice==1 else "optional_npc2"].name
				var option: String = story.delivery.SHORTCUTS[story.current][choice]
				side.add_child(_text("%s的近路  /  %s"%[client,option],15,ACCENT,true))
			elif hint.has("retry"): side.add_child(_text("失手后  /  "+str(hint.retry),15,SILVER,true))
			var move: String = story.nav.movement(id)
			if move!="": side.add_child(_text(move,15,MINT,true))
		elif not int(flags[choice])&8:
			_kicker(side,"找人接单  /  靠近后按 Enter",MINT)
			side.add_child(_text(str(data.danger),15,SILVER,true))
	if story.trials.active<0 and int(flags[choice])&4 and story._timed(choice) and (story._replay_job<0 or story._replay_job==choice):
		var race_title: String = story.pace.caption(story,choice)
		if race_title.is_empty():
			side.add_child(_text("4 分钟内无复位重送，可与自己的最快纸影同跑。纸影只存本机。",15,SILVER,true))
		elif story._replay_step==1 and story.delivery.trial_faults>0:
			side.add_child(_text("本次已复位，纸影暂停。再送一趟可重试。",15,SILVER,true))
		else:
			var toggle_paper := _chip(race_title,story.pace.toggle.bind(story,choice),side)
			toggle_paper.pressed.connect(func():
				toggle_paper.text = story.pace.caption(story,choice)
				toggle_paper.add_theme_color_override("font_color",MINT if story.pace.enabled else INK))
			toggle_paper.add_theme_color_override("font_color",MINT if story.pace.enabled else INK)
			side.add_child(_text("纸影是本机最快无复位重送。取货后出现，路线自选。",15,SILVER,true))
	if story._replay_job>=0 and story._replay_job!=choice:
		side.add_child(_text("重送中。要改追踪目标，请先停止重送。",15,ACCENT,true))

func _letters_page(side: Control, data: Dictionary, focus_task: bool) -> void:
	var d: int = story.current
	var j: int = story.nav.cur_page
	for i in 3:
		var idx: int = i
		var card := _chip("%s   /   %s"%[Letters.NAMES[d][i],Letters.step(story,i)],func():story.chart_mail(idx),side,i==j)
		if i==j and focus_task: _focus = card
	var who := Letters.addressee(story,j)
	var found := Letters.carried(story,j)
	if _manual_note(side,data,Letters.RESIDENTS[j] if found or not story.letters_known(j) else Letters.key(j)): return
	if found:
		_kicker(side,"给"+who+"的信",MINT)
		side.add_child(_text(Letters.NEWS[d][j],17,INK,true))
		if Letters.delivered(story,j):
			_kicker(side,who+"的回信",MINT)
			side.add_child(_text(Letters.REACTIONS[d][j],16,SILVER,true))
		else:
			_kicker(side,"收信人  /  "+who+"  ·  "+str(data.npcs[Letters.RESIDENTS[j]].role),ACCENT)
			side.add_child(_text("到对方身边按 Enter 送信，回信会留在这里。",16,SILVER,true))
	elif story.letters_known(j):
		_kicker(side,"手写线索",MINT)
		var clue: Dictionary = story.nav.advise(Letters.key(j))
		side.add_child(_text(str(clue.get("landmark",Letters.HINT[d][j])),17,INK,true))
		side.add_child(_text(str(clue.get("approach",Letters.HINT[d][j])),16,SILVER,true))
		if clue.has("retry"): side.add_child(_text(str(clue.retry),15,SILVER,true))
	else:
		_kicker(side,"雨后回执",MINT)
		side.add_child(_text("上屋顶找紫色灯带的铜信箱。可先向"+who+"询问，也可以自己找到，读完再去听回信。",16,INK,true))
	_chip(Letters.errand(story,j),func():story._follow_mail(j),side,not Letters.delivered(story,j))
	var remembered: PackedStringArray = story.remembered_views()
	if not remembered.is_empty():
		side.add_child(_text("街景记忆  /  "+"、".join(remembered),14,ACCENT,true))

func _practice_page(side: Control, data: Dictionary, focus_task: bool) -> void:
	var practice = story.trials
	var j: int = practice.page
	var power_out: bool = story.current==2 and not (int(story.marks[2][0])&story.DONE)
	for i in practice.enabled():
		var idx: int = i
		var done: bool = practice.earned(i)
		var caption := "正在挑战" if practice.active==i else ("已达成" if done else "可挑战")
		if i==0 and power_out: caption = "待通电"
		elif i==0 and story.current==0 and practice.street.laundry!=0 and not done and practice.active!=i:
			caption = "可接着晾"
		var card := _chip("%s   /   %s"%[practice.title(i),caption],func():practice.show(story,idx),side,i==j)
		if i==j and focus_task: _focus = card
	if story.nav.override!="" and story.nav.override not in practice.chart_points(story) and not (story.current==1 and practice.active==1 and story.nav.override=="@pin" and story.nav.custom==practice.BELL):
		if _manual_note(side,data,practice.IDS[j]): return
	var who: String = data.npcs[practice.IDS[j]].name
	_kicker(side,practice.house(j)+"  /  "+who,MINT)
	side.add_child(_text(practice.result(j),18,INK,true))
	side.add_child(_text(practice.suggestion(j),16,SILVER,true))
	if practice.earned(j): side.add_child(_text(practice.tale(j),15,MINT,true))
	if power_out and j==0:
		_chip("查看供电委托",func():story.track(0),side)
	if practice.active!=j:
		_chip("去见"+who,func():practice.follow(story),side,not (power_out and j==0))
	elif story.current==1 and j==1:
		_chip("找不到？标记屋顶铜铃",func():practice.hint(story),side)
	elif story.current==1 and j==0:
		_chip("标记西崖观风台",func():practice.flight_mark(story,"kite_west"),side)
		_chip("标记 02 号吊机顶",func():practice.flight_mark(story,"harbor_winch"),side)


# A receipt must not cover the empty train tray or the newly delivered
# bag. Decide once while opening: never chase a moving target during play.
func _receipt_edge(mark: Node3D) -> Vector2:
	if not is_instance_valid(mark) or not mark.is_visible_in_tree(): return Vector2.ZERO
	var lens := get_viewport().get_camera_3d()
	if not lens: return Vector2.ZERO
	# Feet can be outside the frame while the lid is still in sight.
	var frame := get_viewport().get_visible_rect()
	var box := Rect2(Vector2.INF,Vector2.ZERO)
	for mesh: MeshInstance3D in mark.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree(): continue
		var bound := mesh.get_aabb()
		for i in 8:
			var corner := mesh.to_global(bound.get_endpoint(i))
			if lens.is_position_behind(corner): continue
			var at := lens.unproject_position(corner)
			box = box.expand(at) if box.position.is_finite() else Rect2(at,Vector2.ZERO)
	if not box.position.is_finite() or not frame.intersects(box): return Vector2.ZERO
	var left := box.intersection(frame).get_center().x < frame.get_center().x
	return Vector2(.655,.970) if left else Vector2(.030,.345)

func dialog(who: String, role: String, lines: String, options: Array, receipt := {}) -> void:
	var side := _receipt_edge(receipt.get("beside"))
	var card := side!=Vector2.ZERO
	var top := .53 if lines.count("\n")>2 or lines.length()>89 else .56
	var body := _open(side if card else Vector2(.055,.70),Vector2(.94 if card else top,.94),false)
	overlay.hide()
	var text_area := body
	if not receipt.is_empty():
		if card: _kicker(body,str(receipt.ribbon),MINT if receipt.signed else ACCENT)
		var row := _h(body,17 if card else 25)
		if not card: row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var art := DeskPrint.new()
		row.add_child(art)
		art.setup(receipt,story.reduce_motion())
		var title := _v(row,9)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if card:
			body.get_parent().grow_vertical = Control.GROW_DIRECTION_BEGIN
			art.custom_minimum_size = Vector2(96.,96.)
			# Break at the sentence, not at the final character of 纱布.
			if not receipt.signed:
				var stop := lines.find("。")
				if stop>=0 and stop+1<lines.find("\n"): lines=lines.insert(stop+1,"\n")
			title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		else:
			text_area = title
			_kicker(title,str(receipt.ribbon),MINT if receipt.signed else ACCENT)
		title.add_child(_text(str(receipt.head),25,INK,true))
	else:
		_kicker(text_area,role)
		text_area.add_child(_text(who,26,INK))
	text_area.add_child(_text(lines,18,SILVER,true))
	_flex(text_area)
	var footer := _h(text_area)
	for choice in options:
		_but(str(choice.label), choice.action, footer, bool(choice.get("strong",false)))
	_reveal()

var _speaker_tag: Label

func refresh_sound() -> void:
	if is_instance_valid(_speaker_tag):
		_speaker_tag.text = "%s  /  %s" % [Keys.caption("mute"),story.sound_caption()]

func _sound_label(line: Control) -> void:
	_speaker_tag = _text("",14,SILVER)
	_speaker_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_speaker_tag)
	refresh_sound()

func pause_panel() -> void:
	var body := _open(Vector2(.27,.73),Vector2(.24,.76))
	var heading := _h(body)
	_kicker(heading,"故事  /  暂停")
	_flex(heading)
	_sound_label(heading)
	body.add_child(_text("歇一会儿",40,INK))
	_but("继续探索",story.resume,body,true)
	_but("打开街区手记  [Tab]",story.open_journal,body)
	_but("选择街区",story.show_shelf,body)
	_but("设置  [F4]",story.open_settings,body)
	_but("返回主界面",story.game._show_menu,body)
	_reveal()

func _final_dispatches(body: Control) -> void:
	# These are fixed illustrations of equipment the player really used.
	# The meaning of each item is also spelled out, even with no images.
	var slips:=_h(body,12)
	for i in 3:
		var record:Array=Cases.REPORTS[i]
		var district:Dictionary=story.districts[i]
		var card:=PanelContainer.new()
		var edge:=Color(district.accent)
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",_box(Color("#172f39"),Color(edge,.35),11,14))
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slips.add_child(card)
		var contents:=_v(card,9)
		var row:=_h(contents,11)
		var art:="res://assets/v64/post/art/%s.png"%record[0]
		if ResourceLoader.exists(art):
			var picture:=TextureRect.new()
			picture.texture=load(art)
			picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size=Vector2(66.,66.)
			picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
			row.add_child(picture)
		var lines:=_v(row,3)
		lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		lines.alignment=BoxContainer.ALIGNMENT_CENTER
		lines.add_child(_text(str(district.name),16,edge))
		lines.add_child(_text(record[1],21,INK,true))
		contents.add_child(_text(record[2],16,SILVER,true))

func epilogue(with_data: String) -> void:
	var body := _open(Vector2(.122,.878),Vector2(.102,.898))
	_kicker(body,"雁回救援站  /  通报存档")
	body.add_child(_text(Cases.END_TITLE,42,INK))
	_final_dispatches(body)
	body.add_child(_text(with_data,20,INK,true))
	_flex(body)
	_kicker(body,"回访街坊  /  不必按顺序")
	var row := _h(body,9)
	for i in 3:
		var index: int = i
		var name: String = story.districts[i].npcs.coordinator.name
		var tick := "  已见" if story.home.visited&(1<<i) else ""
		if i==0: tick = "  已报平安" if story.home.checked_in else "  可以报平安"
		_chip("%s · %s%s"%[story.districts[i].name,name,tick],func():story.revisit(index),row)
	_but("回到街区" if is_instance_valid(story.stage) else "返回街区选择",story.resume,body,true)
	_reveal()
