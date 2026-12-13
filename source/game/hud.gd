extends CanvasLayer

const Bindings = preload("res://game/keybindings.gd")
## ROOFLINE • field instrument. Runtime-only UI: no asset downloads or textures.
signal start_requested
signal free_requested
signal menu_requested
signal resume_requested
signal restart_requested
signal quit_requested
signal cycle_requested(delta: int)
signal atlas_requested
signal guide_toggled(opened: bool)
signal instruments_requested
signal pin_requested(index: int)
signal training_requested
signal next_lesson_requested
signal retry_lesson_requested
signal skip_lesson_requested
signal settings_requested
signal campaign_requested
signal dispatch_requested
signal escape_requested
signal story_requested
signal wardrobe_requested
signal mode_guide_closed

const MAP = preload("res://game/field_map.gd")
const LETTERING = preload("res://game/wordmark.gd")
const MINT := Color("82e5d0")

const INK := Color("#0e1b20")
const PAPER := Color("#f1eee2")
const SILVER := Color("#afc2c1")
const AMBER := Color("#ffc276")
const FAINT := Color("#779295")
const SHADE := Color(0.047, 0.088, 0.103, 0.88)
const BORDER := Color(0.65, 0.77, 0.74, 0.23)

# Thin vector trim: crisp at arbitrary resolution, without icon-font symbols.
class Dial extends Control:
    var kind := ""
    var value := 0.0
    func _draw() -> void:
        var gold := Color("#ffc276")
        var grey := Color(0.79, 0.84, 0.81, 0.36)
        var white := Color(0.92, 0.94, 0.9, 0.92)
        if kind == "mark":
            var h := size.y
            draw_polyline(PackedVector2Array([Vector2(1,h*0.77),Vector2(h*0.43,h*0.13),Vector2(h*0.65,h*0.46),Vector2(h*0.40,h*0.82)]),gold,2.3,true)
            draw_polyline(PackedVector2Array([Vector2(h*0.52,h*0.84),Vector2(h*0.91,h*0.22),Vector2(h*1.20,h*0.68)]),white,1.8,true)
        elif kind == "sight":
            var c := size * 0.5
            draw_circle(c,2.3,Color(0.05,0.09,0.12,0.6),true,-1,true)
            draw_circle(c,1.1,white,true,-1,true)
            for s in [-1, 1]:
                var side := float(s)
                draw_line(c+Vector2(side*6,0),c+Vector2(side*10,0),grey,1,true)
        elif kind == "ruler":
            for i in range(45):
                var x := i * size.x / 44.0
                draw_line(Vector2(x,0), Vector2(x, 7 if i%5==0 else 3), gold if i%10==0 else grey,1.0)
        elif kind == "gauge":
            var n := 20
            var w := size.x / float(n)
            for i in range(n):
                var h := lerpf(size.y * 0.37,size.y,float(i)/float(n-1))
                draw_rect(Rect2(i*w,size.y-h,maxf(1,w-2),h),gold if float(i)<value*n else grey)
        elif kind == "bar":
            draw_rect(Rect2(Vector2.ZERO,size),Color(0.74,0.81,0.8,0.20))
            if value > 0.0:
                draw_rect(Rect2(0,0,size.x*clampf(value,0.0,1.0),size.y),gold)
        elif kind == "folio":
            for j in range(7):
                var x := size.x - j*6
                draw_line(Vector2(x-12,size.y),Vector2(x,0),grey if j>1 else gold,1.7,true)

var canvas := Control.new()
var menu := Control.new()
var hud := Control.new()
var handbook: Control
var nav_panel := Control.new()
var action_panel := Control.new()
var title_eyebrow: Label
var title_large: Label
var title_cn: Label
var title_blurb: Label
var finish_data: Label
var menu_status: Label
var play_button: Button
var secondary: Button
var quit_button: Button
var primary_rule: ColorRect
var handbook_button: Button
var active_mode := "menu"
var home_button: Button
var traversal_hint: Control
var hint_text: Label
var help_visible := false
var free_mode := false
var clock_text: Label
var best_text: Label
var route_id: Label
var target_text: Label
var range_text: Label
var speed_text: Label
var posture_text: Label
var view_text: Label
var toast_text: Label
var coach_text: Label
var progress_bar: Dial
var speed_bar: Dial
var guide_timer := 0.0
var toast_alpha: Tween
var panel_tween: Tween
var logo: Control
var selector: Control
var cover_map: Control
var radar: Control
var atlas: Control
var atlas_map: Control
var atlas_title: Label
var atlas_state: Label
var atlas_info: Label
var atlas_detail: Label
var atlas_hint: Label
var atlas_legend: Label
var course_name: Label
var course_mini: Label
var course_best: Label
var course_count: Label
var course_medals: Label
var footnote: Label
var chart_button: Button
var result_stats: Label
var nav_title: Label
var timer_title: Label
var district_name: Label
var current_course := {}
var trophies := PackedFloat32Array()
var pickup_count := 0
var record := 0.0
var chart_fade: Tween
var practice_button: Button
var comfort_button: Button
var campaign_button: Button
var dispatch_button: Button
var escape_button: Button
var story_button: Button
var wardrobe_button: Button
var training := false
var race_info: Control
var lesson_card: Control
var lesson_label: Label
var lesson_title: Label
var lesson_hint: Label
var lesson_progress: Dial
var controls_footer: Label
var handbook_keys: Array[Label] = []
var handbook_values: Array[Label] = []
var _guide_pages: Array[Control] = []
var _guide_tab: Button
var _guide_header: Label
var _advanced_detail: Array[Label] = []
var _guide_advanced := false
var _embedded_guide := false
var _guide_prior := []
var menu_shortcuts: Label
var lesson_shortcuts: Label
var lesson_result: Control
var lesson_score: Label
var lesson_message: Label
var lesson_takeaway: Label
var continue_button: Button
var clock_key := ""
var best_key := ""

func _ready() -> void:
    layer = 8
    process_mode = Node.PROCESS_MODE_ALWAYS
    canvas.name = "FieldInterface"
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var theme_res := Theme.new()
    if ResourceLoader.exists("res://assets/ui-font.otf"):
        theme_res.default_font = load("res://assets/ui-font.otf") as Font
    canvas.theme = theme_res
    add_child(canvas)
    _root_frame(hud,canvas,"Instruments")
    _root_frame(menu,canvas,"Frontispiece")
    _make_menu()
    _make_hud()
    _make_handbook()
    _make_atlas()
    _make_practice()
    _resize()
    get_viewport().size_changed.connect(_resize)
    show_menu()

# Authoring in reference pixels keeps the F1 sheet, menu and HUD usable on 16:10 / 4:3 too.
func _resize() -> void:
    var vp := get_viewport().get_visible_rect().size
    var f := minf(vp.x / 1180.0,vp.y / 660.0)
    if f <= 0: return
    canvas.scale = Vector2(f,f)
    canvas.size = vp / f

func _root_frame(node: Control,parent: Control,node_name: String) -> void:
    node.name = node_name
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(node)
    node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _loc(node: Control,parent: Control,x: float,y: float,w: float,h: float,ax:=0.0,ay:=0.0) -> void:
    parent.add_child(node)
    node.anchor_left=ax
    node.anchor_right=ax
    node.anchor_top=ay
    node.anchor_bottom=ay
    node.offset_left=x
    node.offset_right=x+w
    node.offset_top=y
    node.offset_bottom=y+h

func _label(parent: Control,txt: String,x: float,y: float,w: float,h: float,px: int,color: Color=PAPER,ax:=0.0,ay:=0.0) -> Label:
    var l := Label.new()
    l.text=txt
    l.clip_text=true
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size",px)
    l.add_theme_color_override("font_color", color)
    _loc(l,parent,x,y,w,h,ax,ay)
    return l

func _rect(parent: Control,x: float,y: float,w: float,h: float,clr: Color,ax:=0.0,ay:=0.0) -> ColorRect:
    var r := ColorRect.new()
    r.color=clr
    r.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(r,parent,x,y,w,h,ax,ay)
    return r

func _dial(parent: Control,kind: String,x: float,y: float,w: float,h: float,ax:=0.0,ay:=0.0) -> Dial:
    var d := Dial.new()
    d.kind=kind
    d.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(d,parent,x,y,w,h,ax,ay)
    return d

func _box(bg: Color,edge: Color,edge_w: int=1) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color=bg
    s.border_color=edge
    s.set_border_width_all(edge_w)
    s.content_margin_left=16
    s.content_margin_right=12
    s.content_margin_top=0
    s.content_margin_bottom=0
    return s

func _button(parent: Control,txt: String,x: float,y: float,w: float,h: float,important:=false) -> Button:
    var b := Button.new()
    b.text=txt
    b.alignment=HORIZONTAL_ALIGNMENT_LEFT
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.add_theme_font_size_override("font_size",15 if important else 14)
    b.add_theme_stylebox_override("normal",_box(AMBER if important else Color(0.045,0.10,0.12,0.8),AMBER if important else BORDER))
    b.add_theme_stylebox_override("hover",_box(Color("#ffce93") if important else Color("#263b40"),AMBER))
    b.add_theme_stylebox_override("pressed",_box(Color("#c69457") if important else Color("#172e34"),AMBER))
    var outline := _box(Color.TRANSPARENT,Color("#f7f5df"),2)
    outline.expand_margin_left=2
    outline.expand_margin_right=2
    outline.expand_margin_top=2
    outline.expand_margin_bottom=2
    b.add_theme_stylebox_override("focus",outline)
    for n in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
        b.add_theme_color_override(n, INK if important else PAPER)
    _loc(b,parent,x,y,w,h)
    return b

func _wash(parent: Control) -> void:
    var r := TextureRect.new()
    var g := Gradient.new()
    g.offsets = PackedFloat32Array([0.0,0.29,0.51,0.78,1.0])
    g.colors = PackedColorArray([Color(0.027,0.064,0.08,0.99),Color(0.037,0.077,0.090,0.91),Color(0.045,0.086,0.10,0.31),Color(0.05,0.095,0.10,0.04),Color(0.05,0.095,0.10,0.1)])
    var t := GradientTexture2D.new()
    t.width=256
    t.height=2
    t.gradient=g
    t.fill_to=Vector2(1,0)
    r.texture=t
    r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    _root_frame(r,parent,"Atmosphere")

func _make_menu() -> void:
    _wash(menu)
    _dial(menu,"mark",46,30,43,33)
    _label(menu,"越 脊",103,24,100,37,24)
    _label(menu,"R / L     V6   城 市 跑 酷",185,32,272,22,12,SILVER)
    _rect(menu,48,79,41,2,AMBER)
    _rect(menu,93,79,360,1,BORDER)
    menu_status=_label(menu,"",-416,28,371,28,13,PAPER,1.0)
    menu_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    _outline(menu_status)
    _dial(menu,"folio",-99,62,51,12,1.0)
    _loc(nav_panel,menu,48,-222,458,461,0,0.5)
    nav_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    title_eyebrow=_label(nav_panel,"",0,0,430,21,12,AMBER)
    title_large=_label(nav_panel,"", -3,13,456,106,71)
    logo=LETTERING.new()
    logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(logo,nav_panel,0,34,405,79)
    title_cn=_label(nav_panel,"",0,120,425,45,25)
    title_blurb=_label(nav_panel,"",1,176,430,32,17,SILVER)
    finish_data=_label(nav_panel,"",1,208,450,30,15,AMBER)
    result_stats=_label(nav_panel,"",1,242,449,26,14,PAPER)
    selector=_card(nav_panel,0,143,407,145)
    course_count=_label(selector,"",16,8,202,22,12,AMBER)
    course_name=_label(selector,"",15,32,205,36,24,PAPER)
    course_mini=_label(selector,"",16,70,247,22,13,SILVER)
    course_best=_label(selector,"",16,96,266,23,13,PAPER)
    course_medals=_label(selector,"",16,117,339,22,11,SILVER)
    cover_map=MAP.new()
    cover_map.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(cover_map,selector,244,13,98,86)
    for i in range(2):
        var swap := _button(selector,"<" if i == 0 else ">",356,12+47*i,40,40)
        swap.alignment=HORIZONTAL_ALIGNMENT_CENTER
        swap.tooltip_text="上一条路线 (Q)" if i==0 else "下一条路线 (E)"
        swap.pressed.connect(_step_course.bind(-1 if i==0 else 1))
    primary_rule=_rect(nav_panel,0,285,55,2,AMBER)
    play_button=_button(nav_panel,"",0,304,407,48,true)
    play_button.pressed.connect(_primary)
    secondary=_button(nav_panel,"",0,363,199,42)
    secondary.pressed.connect(_secondary)
    practice_button=_button(nav_panel,"新手训练   /   T",209,304,198,48)
    practice_button.pressed.connect(func(): training_requested.emit())
    comfort_button=_button(nav_panel,"游戏设置   /   F4",209,363,198,42)
    comfort_button.pressed.connect(func(): settings_requested.emit())
    quit_button=_button(nav_panel,"退出游戏",292,415,115,40)
    quit_button.pressed.connect(func(): quit_requested.emit())
    handbook_button=_button(nav_panel,"手册   /   F1",0,415,130,40)
    handbook_button.pressed.connect(_flip_help)
    home_button=_button(nav_panel,"返回主菜单",140,415,142,40)
    home_button.pressed.connect(func(): menu_requested.emit())
    chart_button=_button(nav_panel,"地图   /   TAB",140,415,142,40)
    chart_button.pressed.connect(func(): atlas_requested.emit())
    footnote=_label(menu,"",49,-55,485,25,12,SILVER,0,1)
    menu_shortcuts = _label(menu,"WASD  移动    /    SPACE  跳跃    /    V  视角",-434,-55,387,25,13,PAPER,1,1)
    menu_shortcuts.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    _outline(menu_shortcuts)
    campaign_button = _mode_card("EchoRelay","01 /  剧 情 闯 关","回声接力","二十二章  ·  第十三章可直接开跑","B",84,MINT)
    campaign_button.pressed.connect(func(): campaign_requested.emit())
    dispatch_button = _mode_card("Dispatch","02 /  独 立 玩 法","高空急件","接单、选路  ·  把包裹送到目的地","F10",205,AMBER)
    dispatch_button.pressed.connect(func(): dispatch_requested.emit())
    escape_button = _mode_card("Escape","03 /  无 限 追 逐","天际逃亡","越跑越快  ·  别让巡隼追上","F9",326,Color("efa79a"))
    escape_button.pressed.connect(func(): escape_requested.emit())
    story_button = _mode_card("WindCarved","04 /  剧 情 模 式","逆风之城","雁回市  ·  林渡的三日旅程","F5",447,Color("d4bbff"))
    story_button.pressed.connect(func(): story_requested.emit())
    wardrobe_button=_button(menu,"衣柜 · 更换外观     /     F7",0,0,338,37)
    wardrobe_button.name="Wardrobe"
    wardrobe_button.anchor_left=1.0
    wardrobe_button.anchor_right=1.0
    wardrobe_button.offset_left=-383
    wardrobe_button.offset_right=-45
    wardrobe_button.offset_top=561
    wardrobe_button.offset_bottom=598
    wardrobe_button.pressed.connect(func(): wardrobe_requested.emit())

func _mode_card(node_name: String, index: String, name_text: String, sub: String, key: String, y: float, accent: Color) -> Button:
    var b := _button(menu,"",0,0,338,105)
    b.name = node_name
    b.anchor_left = 1.0
    b.anchor_right = 1.0
    b.offset_left = -383.0
    b.offset_right = -45.0
    b.offset_top = y
    b.offset_bottom = y + 105.0
    b.add_theme_stylebox_override("normal",_box(Color("0b2027f4"), accent.darkened(.43)))
    b.add_theme_stylebox_override("hover",_box(Color("16373d"), accent))
    b.add_theme_stylebox_override("pressed",_box(Color("0f2b31"), accent))
    _rect(b,0,0,53,3,accent)
    _label(b,index,19,10,230,23,12,accent)
    _label(b,name_text,18,33,236,44,28)
    _label(b,sub,19,76,290,25,13,SILVER)
    _rect(b,258,37,57,40,accent)
    _label(b,key,258,37,57,40,19 if key.length() == 1 else 16,INK).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    return b

func _outline(label: Label) -> void:
    label.add_theme_color_override("font_outline_color",Color(0.035,0.066,0.08,0.75))
    label.add_theme_constant_override("outline_size",4)

func _step_course(direction: int) -> void:
    if active_mode=="menu" and not atlas.visible:
        cycle_requested.emit(direction)
        play_button.grab_focus()
        if chart_fade and chart_fade.is_valid(): chart_fade.kill()
        selector.modulate.a=0.36
        chart_fade=create_tween()
        chart_fade.tween_property(selector,"modulate:a",1.0,0.20)

func _rank(seconds: float) -> String:
    if seconds<=0.0: return "未完赛"
    if seconds<=trophies[0]: return "金牌"
    if seconds<=trophies[1]: return "银牌"
    if seconds<=trophies[2]: return "铜牌"
    return "完赛"

func set_course(city: Node3D, route: Dictionary, index: int, total: int, best: float, medals: PackedFloat32Array, collected: int, available: int) -> void:
    current_course=route
    trophies=medals
    record=best
    pickup_count=available
    for chart in [cover_map,radar,atlas_map]:
        chart.call("configure",city,route)
    course_count.text="路线   %02d / %02d      Q  ·  E   切换" % [index+1,total]
    course_name.text=route.title
    course_mini.text="%d 米    /    %d 个检查点" % [roundi(route.length),route.gates.size()]
    course_best.text="最佳   %s   /   %s" % [_best_text(best),_rank(best)]
    course_medals.text="金  %ds      银  %ds      铜  %ds" % [int(medals[0]),int(medals[1]),int(medals[2])]
    footnote.text="自由漫游   /   已收集 %02d 处风标，共 %02d 处" % [collected,available]
    menu_status.text="%s   /   %03d M" % [route.title,roundi(route.length)]


func _card(parent: Control,x: float,y: float,w: float,h: float,ax:=0.0,ay:=0.0) -> Control:
    var panel := Control.new()
    panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(panel,parent,x,y,w,h,ax,ay)
    _rect(panel,0,0,w,h,SHADE)
    _rect(panel,0,0,w,1,BORDER)
    _rect(panel,0,0,31,2,AMBER)
    return panel

func _make_hud() -> void:
    race_info=Control.new()
    _root_frame(race_info,hud,"Navigation")
    var course := _card(race_info,27,25,270,88)
    nav_title=_label(course,"路线导航",16,8,160,19,12,AMBER)
    radar=MAP.new()
    radar.set("kind","radar")
    radar.clip_contents=true
    radar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _loc(radar,race_info,27,121,151,128)
    _rect(race_info,27,249,151,24,SHADE)
    district_name=_label(race_info,"",36,249,139,24,11,SILVER)
    route_id=_label(course,"01 / 01",171,7,83,21,12,SILVER)
    route_id.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    target_text=_label(course,"前往检查点",16,30,175,31,21)
    range_text=_label(course,"0 m",185,33,69,26,16,AMBER)
    range_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    progress_bar=_dial(course,"bar",17,72,237,3)
    var timecard := _card(race_info,-225,25,198,88,1)
    timer_title=_label(timecard,"计时    /    RUN TIME",15,8,168,18,11,SILVER)
    clock_text=_label(timecard,"00:00.00",14,23,174,38,28)
    best_text=_label(timecard,"最佳    --:--.--",16,61,170,18,11,AMBER)
    _dial(hud,"sight",-13,-13,26,26,0.5,0.5)
    traversal_hint=_card(hud,-149,42,298,36,0.5,0.5)
    hint_text=_label(traversal_hint,"",8,0,282,36,15,PAPER)
    hint_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    traversal_hint.hide()
    var kine := _card(hud,27,-88,231,62,0,1)
    _label(kine,"速度",13,5,45,20,11,SILVER)
    speed_bar=_dial(kine,"gauge",14,33,85,17)
    speed_text=_label(kine,"0.0",106,13,77,40,25)
    speed_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    _label(kine,"m/s",188,28,35,22,12,AMBER)
    var modecard := _card(hud,-251,-88,224,62,1,1)
    posture_text=_label(modecard,"待机",15,6,113,30,19)
    view_text=_label(modecard,"第三人称",129,6,80,29,14,AMBER)
    view_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    controls_footer=_label(modecard,"TAB  地图    F1  手册    ESC  暂停",15,37,197,17,11,SILVER)
    coach_text=_label(hud,"", -325,-78,650,39,15,PAPER,0.5,1.0)
    coach_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    coach_text.add_theme_constant_override("outline_size",5)
    coach_text.add_theme_color_override("font_outline_color",Color(0.03,0.07,0.08,0.78))
    _loc(action_panel,hud,27,-124,358,29,0,1)
    action_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _rect(action_panel,0,0,358,29,Color(0.045,0.09,0.105,0.84))
    _rect(action_panel,0,0,2,29,AMBER)
    _label(action_panel,"R / L",10,0,47,29,11,AMBER)
    toast_text=_label(action_panel,"",59,0,288,29,13)
    action_panel.hide()

func _make_handbook() -> void:
    handbook=_card(canvas,-485,-287,447,574,1,0.5)
    _rect(handbook,0,1,447,573,Color(0.041,0.082,0.094,0.98))
    _rect(handbook,0,0,37,3,AMBER)
    _label(handbook,"F I E L D   N O T E S     /     V6",23,15,325,18,10,AMBER)
    _guide_header=_label(handbook,"跑者手册",22,32,269,42,26)
    _guide_tab=_button(handbook,"连招   ›",309,39,113,29)
    _guide_tab.tooltip_text="切换连招说明（Page Down）"
    _guide_tab.focus_mode=Control.FOCUS_NONE
    _guide_tab.pressed.connect(_guide_page.bind(-1))
    for i in 2:
        var page := Control.new()
        page.mouse_filter=Control.MOUSE_FILTER_IGNORE
        _loc(page,handbook,0,0,447,518)
        _guide_pages.append(page)
    for i in range(13):
        var y := 82+i*31
        _rect(_guide_pages[0],23,y,399,1,BORDER)
        handbook_keys.append(_label(_guide_pages[0],"",24,y+1,117,30,13,AMBER))
        handbook_values.append(_label(_guide_pages[0],"",142,y+1,284,30,14,PAPER))
    var advanced_rows := ["俯冲翻滚后接跳","滑过横梁后接跳","伏身撑跃与落台滑铲","悬檐后蹬换落点","交替蹬两面墙","远跨距与空踏"]
    for i in advanced_rows.size():
        var y := 82+i*71
        _rect(_guide_pages[1],23,y,399,1,BORDER)
        _label(_guide_pages[1],"%02d" % (i+1),24,y+7,29,21,12,AMBER)
        _label(_guide_pages[1],advanced_rows[i],55,y+5,344,28,16,PAPER)
        var body := _label(_guide_pages[1],"",55,y+32,351,41,13,SILVER)
        body.clip_text=false
        body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
        body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        _advanced_detail.append(body)
    _guide_pages[1].hide()
    _rect(handbook,23,519,399,1,BORDER)
    _label(handbook,"F1 收起   /   Page ↑↓ 翻页   /   主菜单 T 练习",24,529,401,29,13,SILVER)
    handbook.hide()

func _make_atlas() -> void:
    atlas=Control.new()
    _root_frame(atlas,canvas,"CityAtlas")
    atlas.mouse_filter=Control.MOUSE_FILTER_STOP
    var veil := ColorRect.new()
    veil.color=Color(0.023,0.047,0.057,0.90)
    _root_frame(veil,atlas,"Veil")
    atlas_map=MAP.new()
    atlas_map.set("kind","atlas")
    atlas_map.clip_contents=true
    _loc(atlas_map,atlas,-487,-273,546,546,0.5,0.5)
    atlas_map.connect("pin_requested",func(i: int): pin_requested.emit(i))
    var page := _card(atlas,87,-273,400,546,0.5,0.5)
    _label(page,"R / L    V6    /    C I T Y   A T L A S",26,23,340,22,12,AMBER)
    atlas_title=_label(page,"",25,52,354,49,29)
    atlas_state=_label(page,"",26,108,353,31,17,SILVER)
    _rect(page,26,161,346,1,BORDER)
    atlas_info=_label(page,"",26,179,350,32,18,PAPER)
    atlas_detail=_label(page,"",26,215,352,32,15,AMBER)
    _rect(page,26,263,346,1,BORDER)
    _label(page,"方位   /   上北下南，白色箭头是你",26,282,353,27,14)
    atlas_legend=_label(page,"",26,314,353,26,14,MINT)
    _label(page,"浅色屋顶较高，青色连线为步桥。",26,346,353,26,14,SILVER)
    atlas_hint=_label(page,"",26,406,353,29,14,PAPER)
    var close := _button(page,"返回     /     TAB",26,463,347,49,true)
    close.pressed.connect(func(): atlas_requested.emit())
    atlas.hide()

func set_atlas(opened: bool) -> void:
    atlas.visible=opened
    handbook.hide()
    help_visible=false
    if opened:
        var focus := get_viewport().gui_get_focus_owner()
        if focus: focus.release_focus()
        atlas.modulate.a=0.0
        create_tween().tween_property(atlas,"modulate:a",1.0,0.11)
    elif active_mode=="menu":
        play_button.grab_focus()

func sync_map(pos: Vector3, yaw: float, gate: int, roaming: bool, found: Dictionary, pin: int, district: String, include_atlas := true) -> void:
    if current_course.is_empty(): return
    district_name.text=district+"     /   TAB"
    if not include_atlas:
        radar.call("set_live",pos,yaw,gate,roaming,found,pin)
        return
    atlas_map.call("set_live",pos,yaw,gate,roaming,found,pin)
    atlas_title.text="自由漫游" if roaming else current_course.title
    atlas_state.text="%s    /    X %d    Z %d" % [district,roundi(pos.x),roundi(pos.z)]
    footnote.text="自由漫游   /   已收集 %02d 处风标，共 %02d 处" % [found.size(),pickup_count]
    if roaming:
        atlas_info.text="风标收集     %02d / %02d" % [found.size(),pickup_count]
        atlas_detail.text="导航至风标 %02d" % (pin+1) if pin>=0 else "全城风标已集齐"
        atlas_legend.text="青色菱形为风标，圆圈标记当前目标。"
        atlas_hint.text="点击未收集的菱形，立即追踪。" if pin>=0 else "你可以继续自由探索。"
    else:
        atlas_info.text="检查点  %02d / %02d     ·     %d m" % [gate,current_course.gates.size(),roundi(current_course.length)]
        atlas_detail.text="金  %ds      银  %ds      铜  %ds" % [int(trophies[0]),int(trophies[1]),int(trophies[2])]
        atlas_legend.text="青点为起点，琥珀圆圈为下一检查点。"
        atlas_hint.text="可以抄近路，但需要按顺序经过检查点。"


func _primary() -> void:
    if active_mode=="pause":
        resume_requested.emit()
    elif active_mode=="finish":
        restart_requested.emit()
    else:
        set_free_mode(false)
        start_requested.emit()

func _secondary() -> void:
    if active_mode=="pause":
        restart_requested.emit()
    elif active_mode=="menu":
        set_free_mode(true)
        free_requested.emit()
    elif active_mode=="finish":
        resume_requested.emit()
    else:
        _flip_help()

func _flip_help() -> void:
    help_visible=not help_visible
    handbook.visible=help_visible
    guide_toggled.emit(help_visible)
    if help_visible:
        refresh_key_help()
        handbook.modulate.a=0.0
        create_tween().tween_property(handbook,"modulate:a",1.0,0.12)

## Campaign and dispatch have their own HUD. Reuse this handbook without
## making the city menu or map receive inputs underneath the active run.
func show_mode_guide() -> void:
    if _embedded_guide: return
    _guide_prior = [visible, layer, is_processing_input(),menu.visible,hud.visible]
    _embedded_guide=true
    layer=64
    menu.hide()
    hud.hide()
    show()
    set_process_input(true)
    _guide_page(1)
    help_visible=true
    handbook.modulate.a=1.0
    handbook.show()

func close_mode_guide() -> void:
    if not _embedded_guide: return
    _embedded_guide=false
    help_visible=false
    handbook.hide()
    visible=_guide_prior[0]
    layer=_guide_prior[1]
    set_process_input(_guide_prior[2])
    menu.visible=_guide_prior[3]
    hud.visible=_guide_prior[4]
    _guide_prior.clear()

func _guide_page(page: int) -> void:
    _guide_advanced=not _guide_advanced if page < 0 else page == 1
    _guide_pages[0].visible=not _guide_advanced
    _guide_pages[1].visible=_guide_advanced
    _guide_header.text="动作连招" if _guide_advanced else "跑者手册"
    _guide_tab.text="‹   基础" if _guide_advanced else "连招   ›"
    refresh_key_help()

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    var host := get_parent()
    if _embedded_guide:
        # Other handlers (e.g. performance stats) are still available;
        # the guide owns only its close and pagination keys.
        if event.keycode in [KEY_ESCAPE,KEY_F1]:
            mode_guide_closed.emit()
        elif event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
            _guide_page(1 if event.keycode == KEY_PAGEDOWN else 0)
        else:
            return
        get_viewport().set_input_as_handled()
        return
    if host.has_method("settings_open") and host.call("settings_open"): return
    if host.has_method("dispatch_active") and host.call("dispatch_active"): return
    if host.has_method("escape_active") and host.call("escape_active"): return
    if host.has_method("story_active") and host.call("story_active"): return
    if host.has_method("wardrobe_active") and host.call("wardrobe_active"): return
    if active_mode=="lesson_done":
        if event.keycode==KEY_ESCAPE: menu_requested.emit()
        elif event.is_action_pressed("restart"): retry_lesson_requested.emit()
        elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: next_lesson_requested.emit()
        else: return
    elif help_visible and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
        _guide_page(1 if event.keycode == KEY_PAGEDOWN else 0)
    elif active_mode=="menu" and not atlas.visible and not help_visible and event.keycode in [KEY_B, KEY_F9, KEY_F10, KEY_F5, KEY_F7]:
        if event.keycode == KEY_F9:
            escape_requested.emit()
        elif event.keycode == KEY_F10:
            dispatch_requested.emit()
        elif event.keycode == KEY_F5:
            story_requested.emit()
        elif event.keycode == KEY_F7:
            wardrobe_requested.emit()
        else:
            campaign_requested.emit()
    elif active_mode=="menu" and not atlas.visible and not help_visible and (event.keycode==KEY_T or (event.keycode in [KEY_ENTER,KEY_KP_ENTER] and practice_button.has_focus())):
        training_requested.emit()
    elif event.keycode==KEY_N and training and active_mode=="play" and not help_visible:
        skip_lesson_requested.emit()
    elif event.keycode==KEY_TAB and active_mode in ["menu","play"]:
        if help_visible: _flip_help()
        atlas_requested.emit()
    elif atlas.visible:
        if event.keycode==KEY_ESCAPE:
            atlas_requested.emit()
        else: return
    elif event.keycode==KEY_F1 or (event.keycode==KEY_ESCAPE and help_visible):
        _flip_help()
    elif active_mode=="play" and event.keycode==KEY_F2:
        instruments_requested.emit()
    elif active_mode=="menu" and event.keycode in [KEY_Q,KEY_LEFT,KEY_E,KEY_RIGHT]:
        _step_course(-1 if event.keycode in [KEY_Q,KEY_LEFT] else 1)
    else: return
    get_viewport().set_input_as_handled()


func _panel(mode: String) -> void:
    active_mode=mode
    hud.hide()
    menu.show()
    lesson_result.hide()
    play_button.size.x=199 if mode=="menu" else 407
    practice_button.visible=mode=="menu"
    campaign_button.visible=mode=="menu"
    dispatch_button.visible=mode=="menu"
    escape_button.visible=mode=="menu"
    story_button.visible=mode=="menu"
    wardrobe_button.visible=mode=="menu"
    comfort_button.visible=mode!="finish"
    secondary.size.x=407 if mode=="finish" else 199
    atlas.hide()
    logo.visible=mode=="menu"
    selector.visible=mode=="menu"
    chart_button.visible=mode=="menu"
    primary_rule.visible=mode!="menu"
    for n in [title_large,title_cn,title_blurb,finish_data,result_stats]:
        n.visible=mode!="menu"
    handbook.hide()
    help_visible=false
    action_panel.hide()
    handbook_button.show()
    home_button.visible=mode!="menu"
    if panel_tween and panel_tween.is_valid(): panel_tween.kill()
    nav_panel.modulate.a=0.0
    panel_tween=create_tween()
    panel_tween.tween_property(nav_panel,"modulate:a",1.0,0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    play_button.grab_focus()

func show_menu() -> void:
    refresh_key_help()
    _panel("menu")
    title_eyebrow.text="城市天际线    /    S K Y L I N E     S E R I E S"
    play_button.text="开始计时    /    RUN"
    secondary.text="自由漫游    /    FREE"


func show_pause(checked := 0, total := 0, seconds := 0.0, falls := 0, split_delta := NAN) -> void:
    _panel("pause")
    menu_status.text="跑者手册   /   STANDBY"
    title_eyebrow.text="02   /   F I E L D   B R E A K"
    title_large.text="INTERVAL"
    title_cn.text="暂 停"
    title_blurb.text="自由漫游" if free_mode else current_course.title
    result_stats.text="已收集的风标与最佳记录将保留。"
    if free_mode:
        finish_data.text="探索进度  %02d / %02d 风标" % [checked, total]
    else:
        finish_data.text="%s    ·    检查点 %02d / %02d    ·    坠落 %d" % [_time_text(seconds), checked, total, falls]
        if not is_nan(split_delta):
            var margin := "持平" if absf(split_delta) < 0.015 else ("%s %.2f 秒" % ["快" if split_delta < 0.0 else "慢", absf(split_delta)])
            result_stats.text="上个检查点比个人最佳分段%s。" % margin
        else:
            result_stats.text="重新开始将清空本次路线进度。"
    play_button.text="继续奔跑       /       RESUME"
    secondary.text="重新开始"
    if training:
        title_blurb.text="新手训练"
        finish_data.text="当前练习不计时，可以放心重试。"
        result_stats.text="按 N 可跳过当前练习。"
        secondary.text="重试本节"

func show_play() -> void:
    refresh_key_help()
    active_mode="play"
    lesson_result.hide()
    menu.hide()
    hud.show()
    handbook.hide()
    help_visible=false
    guide_timer=0.0
    coach_text.hide()
    traversal_hint.hide()
    action_panel.hide()


func show_finish(seconds: float,best: float,falls: int=0,pb: bool=false,saved: bool=true) -> void:
    _panel("finish")
    title_eyebrow.text="03   /   R O U T E   C O M P L E T E"
    title_large.text="FINISH"
    title_cn.text="%s    /    %s" % [current_course.title,_rank(seconds)]
    title_blurb.text="刷新个人最佳" if pb else "路线完成"
    result_stats.text=("坠落  %d 次     ·     金牌目标  %d s" % [falls,int(trophies[0])]) if saved else "本次记录未能写入本机。"
    finish_data.text="本次   %s       /       最佳   %s" % [_time_text(seconds),_best_text(best)]
    menu_status.text="路线档案   /   COMPLETE"
    play_button.text="再跑一次       /       REPLAY"
    secondary.text="继续自由漫游"

func _time_text(s: float) -> String:
    var ticks := maxi(0,int(floor(s*100.0+0.00001)))
    return "%02d:%02d.%02d" % [floori(ticks/6000.0),floori(ticks/100.0)%60,ticks%100]

func _best_text(s: float) -> String:
    return _time_text(s) if s>0.0 else "--:--.--"

func set_free_mode(enabled: bool) -> void:
    free_mode=enabled
    clock_key=""
    best_key=""
    nav_title.text="风标导航" if enabled else str(current_course.title)
    timer_title.text="探索    /    EXPLORE" if enabled else "计时    /    RUN TIME"

func update_run(seconds: float,best: float,index: int,total: int,target: String,distance: float,speed: float,state: String,first: bool) -> void:
    var t := "自由漫游" if free_mode else _time_text(seconds)
    if t!=clock_key:
        if not free_mode:
            var slot := 0
            while slot < trophies.size() and seconds > trophies[slot]: slot += 1
            if slot < trophies.size():
                var goal: String = ["金","银","铜"][slot]
                timer_title.text="计时    /    %s牌  %ds" % [goal,int(trophies[slot])]
            else:
                timer_title.text="计时    /    RUN TIME"
        clock_text.text=t
        clock_key=t
    var b := ("已收集   %02d / %02d" % [index,total]) if free_mode else _best_text(best)
    if b!=best_key:
        best_text.text=b if free_mode else "最佳    "+b
        best_key=b
    var next_index := index if free_mode else mini(index+1,total)
    _update_text(route_id, "%02d / %02d" % [next_index,total])
    _update_text(target_text, target if not target.is_empty() else "下一检查点")
    _update_text(range_text, "" if free_mode and index==total else "%d m" % maxi(0,roundi(distance)))
    var fraction := clampf(float(index)/maxf(1.0,float(total)),0.0,1.0)
    if absf(progress_bar.value-fraction)>0.0001:
        progress_bar.value=fraction
        progress_bar.queue_redraw()
    var speed_frac := clampf(speed/12.0,0.0,1.0)
    if roundi(speed_frac*20.0)!=roundi(speed_bar.value*20.0):
        speed_bar.value=speed_frac
        speed_bar.queue_redraw()
    _update_text(speed_text, "%.1f" % maxf(0.0,speed))
    _update_text(posture_text, _motion(state))
    _update_text(view_text, "第一人称" if first else "第三人称")

func _update_text(label: Label, value: String) -> void:
    if label.text != value:
        label.text = value

func _motion(m: String) -> String:
    match m.to_lower():
        "idle","stand": return "站立"
        "walk","walking": return "步行"
        "run","running": return "奔跑"
        "sprint","sprinting": return "冲刺"
        "jump","air","airborne": return "腾空"
        "fall","falling": return "下落"
        "vault","vaulting": return "翻越"
        "roll","rolling": return "翻滚"
        "slide","sliding": return "滑行"
        "hang","hanging","grab": return "悬挂"
        "mantle","mantling","climb","climbing": return "攀爬"
        _: return m

func update_hint(message: String) -> void:
    if message==hint_text.text: return
    hint_text.text=message
    traversal_hint.visible=not message.is_empty()

func notify(message: String) -> void:
    if message.is_empty(): return
    if toast_alpha and toast_alpha.is_valid(): toast_alpha.kill()
    toast_text.text=message
    action_panel.modulate.a=0.0
    action_panel.show()
    toast_alpha=create_tween()
    toast_alpha.tween_property(action_panel,"modulate:a",1.0,0.13)
    toast_alpha.tween_interval(2.4)
    toast_alpha.tween_property(action_panel,"modulate:a",0.0,0.35)
    toast_alpha.tween_callback(action_panel.hide)

func _process(delta: float) -> void:
    if active_mode=="play" and guide_timer>0.0:
        guide_timer-=delta
        coach_text.modulate.a=clampf(guide_timer/0.5,0.0,1.0)
        if guide_timer<=0.0:
            coach_text.hide()

func recommend_training(newcomer: bool, completed: bool) -> void:
    practice_button.text="新手训练   /   推荐  T" if newcomer else ("重温训练   /   T" if completed else "新手训练   /   T")
    var base := Color("19433f") if newcomer else Color(0.045,0.10,0.12,0.8)
    practice_button.add_theme_stylebox_override("normal",_box(base,MINT if newcomer else BORDER))
    if newcomer:
        practice_button.grab_focus()
        footnote.text="第一次玩？按 T 跟练。也可直接开始计时或漫游。"

func _make_practice() -> void:
    lesson_card=_card(hud,-259,24,518,106,0.5)
    lesson_label=_label(lesson_card,"",17,7,201,22,12,AMBER)
    lesson_shortcuts=_label(lesson_card,"R  重试     N  跳过     ESC  暂停",229,7,269,22,12,SILVER)
    lesson_shortcuts.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    lesson_title=_label(lesson_card,"",16,29,486,32,21)
    lesson_hint=_label(lesson_card,"",16,62,486,28,15,PAPER)
    lesson_progress=_dial(lesson_card,"bar",16,96,486,3)
    lesson_card.hide()
    lesson_result=Control.new()
    _root_frame(lesson_result,canvas,"LessonComplete")
    _wash(lesson_result)
    var card := _card(lesson_result,48,-146,442,292,0,0.5)
    lesson_score=_label(card,"",23,16,395,25,13,MINT)
    lesson_message=_label(card,"",22,42,398,47,26)
    lesson_takeaway=_label(card,"",23,94,398,50,15,SILVER)
    lesson_takeaway.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    continue_button=_button(card,"",23,160,396,45,true)
    continue_button.pressed.connect(func(): next_lesson_requested.emit())
    var retry := _button(card,"再练一次   /   R",23,219,191,43)
    retry.pressed.connect(func(): retry_lesson_requested.emit())
    var leave := _button(card,"返回主菜单  /  ESC",225,219,194,43)
    leave.pressed.connect(func(): menu_requested.emit())
    lesson_result.hide()

func set_training(active: bool) -> void:
    training=active
    lesson_card.visible=training
    race_info.visible=not training
    controls_footer.text=("%s  视角    F1  手册    F4  设置" % Bindings.caption("view")) if training else "TAB  地图    F1  手册    ESC  暂停"
    action_panel.position.y=142.0 if training else 110.0
    if training:
        guide_timer=0.0
        coach_text.hide()
        action_panel.hide()
        traversal_hint.hide()
        hint_text.text=""

func update_training(step: int,total: int,title: String,hint: String,speed: float,state: String,first: bool) -> void:
    lesson_label.text="新手训练    %02d / %02d" % [step+1,total]
    lesson_title.text=title
    lesson_hint.text=hint
    var fraction := float(step+1) / float(total)
    if not is_equal_approx(lesson_progress.value,fraction):
        lesson_progress.value=fraction
        lesson_progress.queue_redraw()
    var frac := clampf(speed/12.0,0.0,1.0)
    if roundi(speed_bar.value*20.0)!=roundi(frac*20.0):
        speed_bar.value=frac
        speed_bar.queue_redraw()
    speed_text.text="%.1f" % speed
    posture_text.text=_motion(state)
    view_text.text="第一人称" if first else "第三人称"

func show_lesson_done(step: int,total: int,title: String,note: String,done: int) -> void:
    active_mode="lesson_done"
    hud.hide()
    lesson_result.show()
    lesson_result.modulate.a=0.0
    create_tween().tween_property(lesson_result,"modulate:a",1.0,0.16)
    var final := step+1==total
    lesson_score.text="训练结束    /    掌握 %d 项，共 %d 项" % [done,total] if final else "新手训练   /   第 %02d 节通过" % (step+1)
    lesson_message.text="全部练习完成" if final and done==total else title
    lesson_takeaway.text=note
    continue_button.text="开始计时挑战     /     ENTER" if final else "下一节     /     ENTER"
    continue_button.grab_focus()

func refresh_key_help() -> void:
    var w := Bindings.caption("forward")
    var a := Bindings.caption("left")
    var d := Bindings.caption("right")
    var move := " / ".join([w,a,Bindings.caption("back"),d])
    var sprint := Bindings.caption("sprint")
    var leap := Bindings.caption("jump")
    var crouch := Bindings.caption("crouch")
    var grab := Bindings.caption("grab")
    var view := Bindings.caption("view")
    var retry := Bindings.caption("restart")
    var gear := Bindings.caption("gear")
    var nav: Node = get_parent().get("player")
    var toggle := true
    if is_instance_valid(nav) and nav.has_method("get_comfort"):
        toggle = bool(nav.call("get_comfort").get("toggle_sprint",true))
    if is_instance_valid(menu_shortcuts):
        menu_shortcuts.text="%s   移动   /   %s  跳跃   /   %s  视角" % [move,leap,view]
    if is_instance_valid(lesson_shortcuts):
        lesson_shortcuts.text="%s  重试     N  跳过     ESC  暂停" % retry
    if is_instance_valid(coach_text) and not free_mode:
        coach_text.text="%s 疾跑   ·   %s 跳跃   ·   TAB 地图   ·   F1 查看动作" % [sprint,leap]
    if training and is_instance_valid(controls_footer):
        controls_footer.text="%s  视角    F1  手册    F4  设置" % view
    if handbook_keys.size()<13: return
    if _advanced_detail.size() == 6:
        _advanced_detail[0].text="空中按 %s 俯冲。翻滚后半段按 %s 接跳。\n此时松开再按住 %s，可改接滑铲。" % [Bindings.caption("dive"),leap,crouch]
        _advanced_detail[1].text="用 %s 滑过低障碍，出横梁后按 %s。\n先确认头顶有足够空间。" % [crouch,leap]
        _advanced_detail[2].text="滑铲或翻滚收身时轻按 %s，接低台撑跃。\n撑跃后半段重新按住 %s，落台接滑。" % [grab,crouch]
        _advanced_detail[3].text="挂稳后，按住 %s 再按 %s 朝身后蹬出。\n先看好背后的落脚点。" % [Bindings.caption("back"),leap]
        _advanced_detail[4].text="沿墙加速起跳，再按 %s 蹬离。\n保持前进并朝另一面墙移动，可再蹬一次。" % leap
        _advanced_detail[5].text="宽缝提前按住 %s 蓄力再松开。\n有空踏芯时，快到最高点或下落时按 %s。" % [Bindings.caption("precision"),gear]
    var lesson := [
        [move,"移动，鼠标环顾"],
        [sprint,"点按切换疾跑和普通跑动" if toggle else "按住疾跑；松开减速"],
        [leap,"跳跃、攀上；翻越末段再按可接跳"],
        [crouch+" / "+Bindings.caption("crouch",1),"滑铲；落地前翻滚；悬挂时松手"],
        [grab+" / "+crouch+"+"+grab,"抓边、撑跃；悬边可反身挂下"],
        [a+" / "+d,"悬挂时沿屋檐横移"],
        [sprint+" + "+leap,"沿墙加速起跳；再跳可蹬离"],
        [Bindings.caption("precision"),"按住蓄力，松开后向前远跳"],
        [Bindings.caption("dive"),"空中俯身快速下落，落地翻滚"],
        [gear,"战役使用道具；城区计时开关残影"],
        [view+" / "+retry,"切换视角  /  回到检查点"],
        ["TAB / F2","城区地图  /  隐藏界面"],
        ["F4 / K","打开设置后按 K 更改按键"]
    ]
    var story_help := get_parent().has_method("story_active") and bool(get_parent().call("story_active"))
    if story_help:
        lesson[9]=[gear,"机械护腕：朝前方可落脚处牵引"]
        lesson[11]=["TAB / F2","剧情手记与目标  /  隐藏界面"]
        lesson[12]=["ENTER","推进对白；到目标附近可互动"]
        if _advanced_detail.size()==6:
            _advanced_detail[5].text="可滑翔路段，腾空后按住 %s 展翼。\n面对可着陆处按 %s 牵引，再选落点。" % [leap,gear]
    for i in lesson.size():
        handbook_keys[i].text=lesson[i][0]
        handbook_values[i].text=lesson[i][1]
