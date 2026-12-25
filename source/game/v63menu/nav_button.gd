extends Button
## Retain native focus, pointer capture, activation, and the accessible button
## label. Only the ink moves; the real hit target stays fixed during animation.
const FONT := preload("res://assets/ui-font.otf")
const PAPER := Color("f7f4e9")
const LIGHT := Color("c4d1ce")
const PEACH := Color("ffc47e")
const INK := Color("14252b")
const MINT := Color("9ae2d5")
const RULE := Color(0.77,0.85,0.81,0.18)

var kind := ""
var key := ""
var number := ""
var note := ""
var symbol := ""
var motion_allowed: Callable
var _over := 0.0
var _entered := false
var _motion: Tween
var _postcard: Texture2D
var _postcard_fade: GradientTexture2D

func setup(title: String, style: String, hotkey: String, detail: String, index: String, icon: String, allow: Callable) -> void:
	text = title
	accessibility_name = "剧情模式 · " + title if style=="hero" else title
	accessibility_description = (detail+"  "+hotkey).strip_edges()
	kind = style
	key = hotkey
	number = index
	note = detail
	symbol = icon
	motion_allowed = allow
	if kind=="hero":
		const SHOT := "res://assets/v64/portraits/cover-run.jpg"
		if ResourceLoader.exists(SHOT): _postcard=load(SHOT) as Texture2D
		_postcard_fade=GradientTexture2D.new()
		var fade := Gradient.new()
		fade.offsets=PackedFloat32Array([0.,.28,1.])
		fade.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.94),Color(1,1,1,0)])
		_postcard_fade.gradient=fade
		_postcard_fade.width=192
		_postcard_fade.height=2
		_postcard_fade.fill_to=Vector2.RIGHT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	clip_text = true
	# Text and focus are re-drawn below with the original label, index and key.
	# Hidden native ink avoids double text while keeping Button semantics in place.
	var empty := StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,empty)
	for state in ["font_color","font_hover_color","font_focus_color","font_hover_pressed_color","font_pressed_color","font_disabled_color","font_outline_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	add_theme_font_size_override("font_size",13)
	mouse_entered.connect(_set_entered.bind(true))
	mouse_exited.connect(_set_entered.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)
	visibility_changed.connect(_reset_if_hidden)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _reset_if_hidden() -> void:
	if not is_visible_in_tree():
		if _motion and _motion.is_valid(): _motion.kill()
		_entered = false
		_over = 0.0
	else:
		_refresh()

func _set_entered(value: bool) -> void:
	_entered = value
	_refresh()

func _refresh() -> void:
	if _motion and _motion.is_valid(): _motion.kill()
	var dest := 1.0 if _entered else (0.68 if has_focus() else 0.0)
	if not is_visible_in_tree() or is_equal_approx(_over,dest) or not motion_allowed.is_valid() or not motion_allowed.call():
		_ink(dest)
		return
	queue_redraw()
	_motion = create_tween()
	_motion.tween_method(_ink,_over,dest,0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _ink(amount: float) -> void:
	_over = amount
	queue_redraw()

func _words(caption: String, x: float, y: float, px: int, tint: Color, w: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var base := roundf(y + (FONT.get_ascent(px) - FONT.get_descent(px)) * 0.5)
	draw_string(FONT, Vector2(roundf(x),base),caption,align,w,px,tint)

func _keycap(x: float, mid: float, w: float, bright := false) -> void:
	var outer := Rect2(x,mid-12,w,24)
	if bright:
		draw_rect(outer, INK)
	else:
		draw_rect(outer,Color(0.025,0.065,0.08,0.36))
		draw_rect(outer, Color(LIGHT,0.29 + 0.44 * _over),false,1.0)
	_words(key,x,mid,13,PAPER,w,HORIZONTAL_ALIGNMENT_CENTER)

func _path(points: Array, color: Color, thickness := 1.5) -> void:
	var buf := PackedVector2Array()
	for i in range(0,points.size(),2):
		buf.append(Vector2(points[i],points[i+1]))
	draw_polyline(buf,color,thickness,true)

func _icon(center: Vector2, color: Color) -> void:
	draw_set_transform(center)
	match symbol:
		"clock":
			draw_arc(Vector2(0,1),7,0,TAU,26,color,1.5,true)
			_path([-3,-9,3,-9],color)
			_path([0,-7,0,-9],color)
			_path([0,1,3,-2],color)
			_path([5,-4,7,-6],color)
		"roam":
			draw_arc(Vector2.ZERO,8,0,TAU,26,color,1.5,true)
			_path([-4,4,-1,-1,4,-4,1,1,-4,4],color)
		"learn":
			_path([-8,6,-2,-5,1,1,5,-7,9,1],color,1.8)
			_path([0,5,5,-4],color)
		"coat":
			_path([-4,-7,-8,-4,-10,1,-6,2,-5,0,-5,8,5,8,5,0,6,2,10,1,8,-4,4,-7],color)
			_path([-4,-7,-1,-4,1,-4,4,-7],color)
		"handbook":
			_path([-8,-6,-4,-6,0,-4,4,-6,8,-6,8,6,4,6,0,8,-4,6,-8,6,-8,-6],color)
			_path([0,-4,0,8],color)
		"settings":
			for j in 3:
				var bx := -3 if j==1 else 3
				var by := 5 * (j-1)
				draw_line(Vector2(-8,by),Vector2(bx-2,by),color,1.4,true)
				draw_line(Vector2(bx+2,by),Vector2(8,by),color,1.4,true)
				draw_circle(Vector2(bx,by),1.8,color,false,1.3,true)
		"leave":
			_path([1,-7,-7,-7,-7,7,1,7],color)
			_path([-2,0,8,0],color)
			_path([4,-4,8,0,4,4],color)
		"prev":
			_path([2,-5,-3,0,2,5],color,2.0)
		"next":
			_path([-2,-5,3,0,-2,5],color,2.0)
	draw_set_transform(Vector2.ZERO)

func _skyline() -> void:
	# Three silhouettes, a suspended cable and a setting sun. Constructed only
	# for the title ticket, not a second 3-D scene, texture or postprocess.
	var sun := Vector2(283,52-_over*4)
	draw_circle(sun,35,Color("ffe4ac"),true,-1,true)
	draw_circle(sun,42,Color("fff1cc70"),false,1.0,true)
	draw_circle(sun,48,Color("fff1cc52"),false,1.0,true)
	var far := Color("e69a5d")
	draw_colored_polygon(PackedVector2Array([
		Vector2(190,108),Vector2(190,93),Vector2(210,93),Vector2(210,83),
		Vector2(224,83),Vector2(224,89),Vector2(235,89),Vector2(235,62),
		Vector2(250,62),Vector2(250,78),Vector2(261,78),Vector2(261,68),
		Vector2(275,68),Vector2(275,82),Vector2(294,82),Vector2(294,52),
		Vector2(309,52),Vector2(309,66),Vector2(336,66),Vector2(336,79),
		Vector2(365,79),Vector2(365,57),Vector2(size.x,57),Vector2(size.x,108)
	]),far)
	# Bell tower and headframe. Thin lift wires sag, rather than crossing
	# through the key cap or the text.
	var mid := Color("ba7954")
	draw_rect(Rect2(249,52,13,56),mid)
	draw_rect(Rect2(246,49,19,5),mid)
	draw_rect(Rect2(249,44,13,4),mid)
	draw_line(Vector2(255,44),Vector2(255,28),mid,1.2,true)
	draw_rect(Rect2(252,54,7,7),Color("ffe4ac"))
	_path([226,85,241,87,270,83,307,68,322,54],mid,1.0)
	_path([310,107,319,51,324,51,334,107],mid,2.2)
	_path([313,86,330,86,317,68,326,68,313,86],mid,1.4)
	_path([304,52,342,52,323,42,304,52],mid,2.0)
	draw_line(Vector2(342,52),Vector2(342,78),mid,1.2,true)
	var near := Color("744e46")
	draw_colored_polygon(PackedVector2Array([
		Vector2(163,108),Vector2(184,104),Vector2(211,104),Vector2(211,98),
		Vector2(234,98),Vector2(234,87),Vector2(246,87),Vector2(246,94),
		Vector2(266,94),Vector2(266,81),Vector2(282,81),Vector2(282,92),
		Vector2(303,92),Vector2(303,99),Vector2(332,99),Vector2(332,80),
		Vector2(355,80),Vector2(355,73),Vector2(371,73),Vector2(371,88),
		Vector2(size.x,88),Vector2(size.x,108)
	]),near)
	_path([268,42,272,40,276,42,280,39,284,40],near,1.4)
	_path([284,32,288,31,291,33,295,30,298,30],near,1.1)
	for col in 3:
		for row in 2:
			draw_rect(Rect2(336+col*5,84+row*6,2,3),Color("f3b476"))
		draw_rect(Rect2(269+col*4,85,2,3),Color("f3b476"))

func _draw() -> void:
	var shift := roundf(_over*4)
	var focus := has_focus()
	var down := is_pressed()
	var ink := PAPER.lerp(PEACH, _over)
	var mid := size.y * 0.5
	var bounds := Rect2(Vector2.ZERO,size)
	match kind:
		"hero":
			var paper := Color("e7a065") if down else PEACH.lerp(Color("ffd697"),_over)
			draw_rect(bounds,paper)
			if _postcard!=null:
				# Actual game frame. Keep the note area on matte stock and let
				# the right half show the runner, bridge and clock tower.
				var pic := Rect2(155,0,size.x-155,size.y)
				draw_texture_rect_region(_postcard,pic,Rect2(136+8*_over,0.,450.,200.),Color("#fff6ec"))
				draw_texture_rect(_postcard_fade,Rect2(pic.position,Vector2(109.,size.y)),false,paper)
				draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),Color("#623c3060"))
			else:
				_skyline()
			_words(number+"   /   剧情模式",18+shift,20,14,INK)
			_words(text,17+shift,53,31,INK)
			_words(note,18+shift,86,14,INK)
			_keycap(size.x-55,25,41,true)
		"mode":
			if _over>0 or down:
				draw_rect(bounds,Color(0.35,0.48,0.51,0.3 if down else 0.22*_over))
			draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),RULE)
			_words(number,16+shift,mid,14,PEACH)
			_words(text,55+shift,mid,21,ink)
			_words(note,167+shift,mid,14,LIGHT)
			_keycap(size.x-55,mid,41)
		"trial","utility":
			var plate := (kind=="trial")
			if plate or _over>0.0 or down:
				draw_rect(bounds,Color(0.08,0.15,0.17,0.7 if plate else 0.0).lerp(Color("283f43"),1.0 if down else _over))
			if plate:
				draw_rect(bounds,Color(LIGHT,0.27),false,1.0)
			var accent := MINT if symbol=="learn" else ink
			var px := 16 if plate else 15
			var width := 27 + FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			if not key.is_empty(): width += 9 + FONT.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			var x := roundf((size.x-width)*0.5)
			_icon(Vector2(x+9,mid),accent if plate else LIGHT.lerp(PEACH,_over))
			_words(text,x+27,mid,px,accent)
			if not key.is_empty(): _words(key,x+width-30,mid+1,13,LIGHT,30,HORIZONTAL_ALIGNMENT_RIGHT)
		"swap":
			if _over>0.0: draw_rect(bounds,Color(0.35,0.48,0.51,_over*.28))
			var left := symbol=="prev"
			_icon(Vector2(10 if left else size.x-10,mid),ink)
			_words(key,20 if left else 1,mid,14,LIGHT,21,HORIZONTAL_ALIGNMENT_CENTER)
		"map":
			if _over>0.0: draw_rect(bounds,Color(0.35,0.48,0.51,_over*.28))
			_words(text,7,mid,15,ink)
			_keycap(size.x-47,mid,41)
	if focus:
		# Explicit shape and contrast: focus is not solely a hue change.
		var border := PAPER if kind=="hero" else MINT
		var inset := 2.0 if kind=="hero" else 0.0
		draw_rect(bounds.grow(inset),border,false,1.5)
		if kind=="hero": draw_rect(bounds.grow(-2),INK,false,1.5)
		else: draw_rect(Rect2(0,0,3,size.y),border)
