extends Control
## Shared world coordinates: x = east, z = south. No route graph: the
## annotations are a second layer over the districts' real collision survey.
signal target_chosen(id: String, world: Vector3)
const Spatial = preload("res://game/openstory/atlas_spatial.gd")
const FONT = preload("res://assets/ui-font.otf")
enum FloorView { ALL, STREET, HEIGHT }
const HIGH_DECK := 4.6
const LAND := Color("#263b42")
const WATER := Color("#0d2b3f")
const PAPER := Color("#cde3e6")
const PINS := {"pin":"#ffd08f","via":"#8ed9fe","other":"#ffc988","goal":"#ffe0a4","trial":"#89f1ba","client":"#b9dfcb","actor":"#8bbd9f","job":"#9ddbba","place":"#b5d0ce","mail":"#dbadff"}
const MARKET := [
	["water",-180,-139,180,-108,"北水巷"],["water",-180,110,180,131,"南水巷"],
	["water",-128,-108,-111,110,""],["water",111,-108,128,110,""],
	["park",-178,-102,-133,6,"西岛花圃"],["court",134,-61,178,64,"东岛"],
	["yard",-111,-93,1,108,"旧钟街"],["court",40,-98,94,-40,"蓝染坊"],
	["park",-170,141,-126,173,"听风坡"],["yard",-90,139,-4,178,"南岸"]]
const PublicWalks:=preload("res://game/openstory/public_walks.gd")
var bounds := Vector2(72.,72.)
var _public_walks:Array[Rect2]=[]
var _charted_extension:=Rect2()

func _chart_rect()->Rect2:
	return PublicWalks.legacy_rect(bounds) if _public_walks.is_empty() else _charted_extension

func _chart_clamp(at:Vector2)->Vector2:
	return PublicWalks.clamp_to_chart(at,bounds,_public_walks)
var terrain: Array[Dictionary] = []
var spatial
var pins: Array[Dictionary] = []
var regions := []
var winds: Array[Vector2] = []
var player := Vector3.ZERO
var yaw := 0.
var accent := Color("#e9ba85")
var zoom := 1.
var floor_view := FloorView.ALL
var pan := Vector2.ZERO
var _drag := false
var _start := Vector2.ZERO
var _slid := false
var _hits: Array[Dictionary] = []
var _text_rects: Array[Rect2] = []
var _cursor := Vector2.INF
var _hot := ""
var key_position := Vector2.INF
var _plate: StyleBoxFlat
var _selected: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(_keyboard_focus)
	focus_exited.connect(_end_hover)
	clip_contents = true
	resized.connect(_viewport_resized)
	mouse_exited.connect(_end_hover)
	get_window().focus_exited.connect(_clear_pointer_capture)
	_plate = StyleBoxFlat.new()
	_plate.bg_color = Color("#091720e0")
	_plate.set_corner_radius_all(5)
	_selected = _plate.duplicate()
	_selected.bg_color = Color("#17232bf6")
	_selected.set_border_width_all(1)
	_selected.border_color = Color("#d4b788b2")

func survey(st) -> void:
	bounds = st.bounds
	_public_walks = PublicWalks.review(st)
	_charted_extension = PublicWalks.page_rect(bounds,_public_walks)
	# The physical footprints are authored once during Stage.mount(). Keep
	# their index with that stage, not with a particular sheet of paper.
	# Dictionary values are still shared with the stage for live reveal flags.
	const CACHE := &"v64_atlas_static_survey"
	var stamp: Dictionary = st.get_meta(CACHE,{})
	if stamp.is_empty() or stamp.count!=st.atlas.size():
		var sorted: Array[Dictionary] = []
		sorted.assign(st.atlas)
		sorted.sort_custom(func(a,b): return float(a.level)<float(b.level))
		var index = Spatial.new()
		index.build(sorted)
		var script_ref := load("res://game/openstory/%s.gd"%["market","harbor","station"][st.location]) as Script
		stamp = {"terrain":sorted,"spatial":index,"count":sorted.size(),"regions":script_ref.get_script_constant_map().get("ATLAS_REGIONS", MARKET if st.location==0 else [])}
		st.set_meta(CACHE,stamp)
	terrain = stamp.terrain
	spatial = stamp.spatial
	regions = stamp.regions
	winds.clear()
	for lift in st.get_tree().get_nodes_in_group(&"v64_lift"):
		if not st.is_ancestor_of(lift) or lift is not Node3D or not lift.is_visible_in_tree(): continue
		var pos: Vector3 = lift.global_position
		winds.append(Vector2(pos.x,pos.z))
	queue_redraw()

func choose_floor(value: int) -> void:
	floor_view = clampi(value, FloorView.ALL, FloorView.HEIGHT)
	_hot = ""
	queue_redraw()

func layer_matches(y: float) -> bool:
	match floor_view:
		FloorView.STREET: return y < HIGH_DECK
		FloorView.HEIGHT: return y >= HIGH_DECK
	return true

func fit() -> float:
	var surveyed:=_chart_rect().size
	return maxf(.001,minf((size.x-46.)/surveyed.x,(size.y-45.)/surveyed.y))*zoom
func project(q: Vector2) -> Vector2: return size*.5+(q-pan-_chart_rect().get_center())*fit()
func unproject(q: Vector2) -> Vector2: return (q-size*.5)/fit()+pan+_chart_rect().get_center()
func constrain() -> void:
	var limit := _chart_rect().size*.5*(1.-1./zoom)
	pan = pan.clamp(-limit,limit)
	queue_redraw()

func zoom_at(q: Vector2, amount: float) -> void:
	var anchor := unproject(q)
	zoom = clampf(zoom*amount,1.,5.5)
	pan += anchor-unproject(q)
	constrain()

func _lookup(q: Vector2) -> Dictionary:
	for item in _hits:
		if item.box.has_point(q): return item.pin
	return {}

func _end_hover() -> void:
	_hot = ""
	_cursor = Vector2.INF
	queue_redraw()

func _viewport_resized() -> void:
	if has_focus() and key_position.is_finite(): _reveal_key_position()
	else: queue_redraw()

func _clear_pointer_capture() -> void:
	# A button release can arrive in another application following Alt+Tab.
	# Returning to the paper map must not drag it or place an accidental pin.
	_drag = false
	_slid = false
	_end_hover()

func toggle_keyboard() -> void:
	if has_focus():
		release_focus()
		return
	grab_focus()

func center_player() -> void:
	center_on(player)

func center_on(world: Vector3) -> void:
	if not world.is_finite(): return
	var at := _chart_clamp(Vector2(world.x,world.z))
	key_position = at
	pan = at-_chart_rect().get_center()
	_hot = ""
	constrain()

func _keyboard_focus() -> void:
	# Preserve the keyboard's world point across marking and zoom. First
	# activation starts at the player, or shows them if the map was panned away.
	if not key_position.is_finite():
		key_position = _chart_clamp(Vector2(player.x,player.z))
	_reveal_key_position()

func _reveal_key_position() -> void:
	var margin := Vector2(minf(48.,size.x*.15),minf(32.,size.y*.15))
	var cursor := project(key_position)
	pan += (cursor-cursor.clamp(margin,size-margin))/fit()
	constrain()
	_hot = ""
	queue_redraw()

func _mark_pixel(pixel: Vector2, fallback: Vector2) -> void:
	var choice := _lookup(pixel)
	if not choice.is_empty():
		target_chosen.emit(str(choice.id),choice.position)
	elif fallback==_chart_clamp(fallback):
		target_chosen.emit("@pin",Vector3(fallback.x,player.y,fallback.y))

func _keyboard(e: InputEventKey) -> void:
	if not has_focus() or not e.pressed or e.ctrl_pressed or e.alt_pressed or e.meta_pressed: return
	var k := e.keycode if e.keycode!=0 else e.physical_keycode
	var step := Vector2.ZERO
	match k:
		KEY_UP: step = Vector2.UP
		KEY_DOWN: step = Vector2.DOWN
		KEY_LEFT: step = Vector2.LEFT
		KEY_RIGHT: step = Vector2.RIGHT
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: zoom_at(project(key_position),1.28)
		KEY_MINUS, KEY_KP_SUBTRACT: zoom_at(project(key_position),1./1.28)
		KEY_HOME:
			zoom = 1.
			pan = Vector2.ZERO
			key_position = _chart_clamp(Vector2(player.x,player.z))
		KEY_END:
			center_player()
			accept_event()
			return
		KEY_ENTER, KEY_KP_ENTER:
			accept_event()
			if not e.echo: _mark_pixel(project(key_position),key_position)
			return
		_: return
	key_position = _chart_clamp(key_position+step*(24. if e.shift_pressed else 7.)/fit())
	_reveal_key_position()
	accept_event()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventKey:
		_keyboard(e)
	elif e is InputEventMouseButton:
		if e.pressed and has_focus(): release_focus()
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed: zoom_at(e.position,1.28 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.28)
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					zoom = 1.
					pan = Vector2.ZERO
					_drag = false
					queue_redraw()
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					_start = e.position
					_slid = false
					_drag = true
				elif _drag:
					_drag = false
					if _slid: return
					_mark_pixel(e.position,unproject(e.position))
		if is_inside_tree(): accept_event()
	elif e is InputEventMouseMotion:
		_cursor = e.position
		if _drag:
			if not _slid and _cursor.distance_to(_start)>4.: _slid = true
			if _slid:
				pan -= e.relative/fit()
				constrain()
		var next := str(_lookup(_cursor).get("id",""))
		if _hot!=next:
			_hot = next
			queue_redraw()
		mouse_default_cursor_shape = CURSOR_DRAG if _drag else (CURSOR_POINTING_HAND if _hot!="" else CURSOR_CROSS)

func _terrain(center: Vector2, scale_px: float) -> void:
	var frame := Rect2(center-bounds*scale_px,bounds*scale_px*2)
	var area := Rect2(Vector2.ZERO,size)
	draw_rect(frame,LAND)
	for addition in _public_walks:
		draw_rect(Rect2(center+addition.position*scale_px,addition.size*scale_px),LAND)
	for r in regions:
		if r.size()<6: continue
		var region := Rect2(Vector2(r[1],r[2]),Vector2(r[3]-r[1],r[4]-r[2])).abs()
		var box := Rect2(center+region.position*scale_px,region.size*scale_px)
		if not area.intersects(box): continue
		var color: Color = {"water":WATER,"void":Color("#11222f"),"park":Color("#2c4844"),"court":Color("#324851"),"yard":Color("#2d4146"),"roof":Color("#3b545b"),"bridge":Color("#759599")}.get(r[0],LAND)
		draw_rect(box,color)
		if r[0]=="water":
			draw_rect(box,Color("#375766"),false,1.2)
			if scale_px>1.9:
				var row := int(box.position.y)+8
				# Start on the same dashed lattice, but visit only pixels
				# inside the viewport, even at maximum zoom.
				var first := row+maxi(0,ceili(-float(row)/20.))*20
				for iy in range(first,mini(int(box.end.y)-1,floori(size.y)+1),20):
					var col := int(box.position.x)+5+(iy%3)*5
					var left := col+maxi(0,ceili(-float(col)/39.))*39
					for ix in range(left,mini(int(box.end.x)-9,floori(size.x)+1),39):
						draw_line(Vector2(ix,iy),Vector2(ix+9,iy),Color("#88a6b22b"),1.)
	for i in range(-10,11):
		var n := 25.*i
		if absf(n)<bounds.x: draw_line(center+Vector2(n,-bounds.y)*scale_px,center+Vector2(n,bounds.y)*scale_px,Color("#abc7dc13"))
		if absf(n)<bounds.y: draw_line(center+Vector2(-bounds.x,n)*scale_px,center+Vector2(bounds.x,n)*scale_px,Color("#abc7dc13"))
	if terrain.is_empty(): return
	var world_area := Rect2(-center/scale_px,size/scale_px)
	var candidates: PackedInt32Array = spatial.all if zoom<2. else spatial.inside(world_area)
	for index in candidates:
		var shape: Dictionary = terrain[index]
		if not bool(shape.get("show",true)): continue
		var level: float = shape.level
		var box := Rect2(center+shape.a*scale_px,(shape.b-shape.a)*scale_px).abs()
		if not area.intersects(box): continue
		var active_layer := layer_matches(level)
		if not active_layer:
			if level>=HIGH_DECK and floor_view==FloorView.STREET and minf(box.size.x,box.size.y)>4.:
				draw_rect(box,Color("#a3bdb823"),false,1.)
			continue
		if shape.has("poly"):
			if zoom<1.25 and box.get_area()<10.: continue
			var path := PackedVector2Array()
			for point in shape.poly: path.append(center+point*scale_px)
			draw_colored_polygon(path,Color("#66cdab") if shape.kind=="restored" else Color("#839da0"))
			continue
		if level<-.35: continue
		var shorter := minf(box.size.x,box.size.y)/scale_px
		if level<.3:
			if shorter>13. or shorter<2.3: continue
			draw_rect(box,Color("#698387") if maxf(box.size.x,box.size.y)/scale_px>15. else Color("#314953"))
			continue
		if (zoom<1.5 and (shorter<3.3 or level<2.6)) or (zoom<2.3 and shorter<1.7): continue
		# Small rooftops should not compete with district names at atlas scale.
		if zoom<1.3 and level<9.5 and box.get_area()/(scale_px*scale_px)<175.: continue
		var tint := Color("#38525b").lerp(Color("#a0b6a4"),clampf((level-1.5)/23.,0.,1.))
		if zoom<1.5 and level<13.: tint = Color(tint,.52)
		draw_rect(box,tint)
		if zoom>1.7 or level>11.: draw_rect(box,tint.lightened(.12),false,1.)
	draw_rect(frame,Color("#688894"),false,1.15)
	for pos in winds:
		var q := center+pos*scale_px
		if not area.has_point(q) or floor_view==FloorView.STREET: continue
		draw_circle(q,5.6,Color("#2a655e"))
		draw_arc(q,4.,-PI*.5,PI,14,Color("#8ee1c0"),1.6,true)
		draw_circle(q,1.2,Color("#bcffdf"))

func _room(r: Rect2) -> bool:
	if not Rect2(Vector2(4,4),size-Vector2(8,8)).encloses(r): return false
	for used in _text_rects:
		if r.intersects(used): return false
	return true

func _tag(tag: String, q: Vector2, tint: Color, font_size: int, strong: bool) -> Rect2:
	var w := ceilf(FONT.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+12.
	var h := font_size+9.
	var dx := 11.
	var candidates := [Vector2(dx,-h*.5),Vector2(-w-dx,-h*.5),Vector2(-w*.5,10),Vector2(-w*.5,-h-10),Vector2(dx,-h-5),Vector2(-w-dx,5)]
	# A selected point often sits between the player and a crowd of NPCs.
	# Reserve a clear external callout, not a strip of text across the arrow.
	if strong:
		for reach in [32.,57.,88.,124.,157.]:
			for row in [0,-1,1,-2,2]:
				var dy: float = -h*.5+row*(h+3.)
				candidates.append(Vector2(reach,dy))
				candidates.append(Vector2(-w-reach,dy))
	for shift in candidates:
		var rect := Rect2(q+shift,Vector2(w,h))
		if not _room(rect): continue
		_text_rects.append(rect.grow(1.))
		var to := q.clamp(rect.position+Vector2(1,1),rect.end-Vector2(1,1))
		if to.distance_squared_to(q)>18.*18.:
			var from := q+(to-q).normalized()*7.
			draw_line(from,to,Color("#132633"),3.1,true)
			draw_line(from,to,Color(tint,.91),1.4,true)
		draw_style_box(_selected if strong else _plate,rect)
		draw_string(FONT,rect.position+Vector2(6,font_size+2),tag,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)
		return rect
	return Rect2()

static func _label_priority(kind: String, hot: bool) -> int:
	match kind:
		"goal","pin": return 60+int(hot)
		"trial","via": return 50+int(hot)
		"other": return 42+int(hot)
	if hot: return 38
	if kind=="place": return 20
	return 10

static func _area_already_named(region: Rect2, label: String, named: Dictionary) -> bool:
	# Only suppress the area title when its own actual named pin drew a
	# readable label. An identically named place two blocks away is separate.
	if not named.has(label): return false
	var close := region.grow(9.)
	for p: Vector2 in named[label]:
		if close.has_point(p): return true
	return false

func _draw() -> void:
	_hits.clear()
	_text_rects.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0c1d26"))
	if size.x<50. or size.y<50.: return
	var factor := fit()
	var center := size*.5-(pan+_chart_rect().get_center())*factor
	_terrain(center,factor)
	var here := center+Vector2(player.x,player.z)*factor
	var frame := Rect2(Vector2.ZERO,size)
	_text_rects.append(Rect2(here-Vector2(12,12),Vector2(24,24)))
	_text_rects.append(Rect2(0,0,65,42))
	_text_rects.append(Rect2(0,size.y-45,120,45))
	var visible_pins: Array[Dictionary] = []
	for pin in pins:
		var at: Vector3 = pin.position
		var q := center+Vector2(at.x,at.z)*factor
		if not frame.has_point(q): continue
		var kind := str(pin.kind)
		var hot := _hot==str(pin.id) or (has_focus() and key_position.is_finite() and q.distance_to(project(key_position))<=7.)
		var main := kind in ["goal","pin","trial","other","via"]
		var other_level := not layer_matches(at.y)
		# Keep the selected destination interactive even on a different
		# layer. Peripheral pins can be found again by changing the switch.
		if other_level and not main: continue
		var tint := Color(PINS.get(kind,"#9cbdce"))
		if other_level and not hot: tint = Color(tint,.73)
		var radius := 10. if main else 6.
		var bounds_px := Rect2(q-Vector2.ONE*radius,Vector2.ONE*radius*2.)
		_text_rects.append(bounds_px)
		_hits.append({"box":bounds_px,"pin":pin,"priority":int(main)*3+int(not other_level)})
		var item := {"pin":pin,"at":q,"hot":hot,"main":main,"tint":tint,
			"other_level":other_level,"height":at.y}
		if hot: visible_pins.push_front(item)
		else: visible_pins.append(item)
	_hits.sort_custom(func(a: Dictionary,b: Dictionary): return int(a.priority)>int(b.priority))
	for i in range(visible_pins.size()-1,-1,-1):
		var item: Dictionary = visible_pins[i]
		var q: Vector2 = item.at
		var tint: Color = item.tint
		if item.main or item.hot: draw_circle(q,10.,Color(tint,.24),true,-1.,true)
		if item.main or item.pin.kind=="mail":
			var radius := 6. if item.main else 4.
			draw_colored_polygon(PackedVector2Array([q+Vector2.UP*radius,q+Vector2.RIGHT*radius,q+Vector2.DOWN*radius,q+Vector2.LEFT*radius]),tint)
		elif item.pin.kind=="place": draw_circle(q,4.,tint,false,1.5,true)
		else: draw_circle(q,3.7,tint,true,-1.,true)
	if frame.has_point(here):
		var f := Vector2(-sin(yaw),-cos(yaw))
		var side := f.orthogonal()
		draw_circle(here,10.,Color("#17415cda"),true,-1.,true)
		draw_colored_polygon(PackedVector2Array([here+f*8.,here-f*6.+side*5.8,here-f*3.,here-f*6.-side*5.8]),Color("#cbf8ff"))
	# Labels need a different paint order from icons. In a busy cluster no
	# incidental place should take the slot needed by the actual destination.
	visible_pins.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var pa := _label_priority(a.pin.kind,a.hot)
		var pb := _label_priority(b.pin.kind,b.hot)
		return pa>pb if pa!=pb else str(a.pin.id)<str(b.pin.id))
	var named := {}
	for item in visible_pins:
		if not item.main and not item.hot and item.pin.kind=="actor" and zoom<2.15: continue
		if item.pin.kind=="client" and zoom<1.5 and not item.hot: continue
		var font_size := 15 if item.main or item.hot else 13
		var title: String = item.pin.label
		if item.other_level and item.pin.kind!="pin":
			title += "  ↑" if float(item.height)>=HIGH_DECK else "  ↓"
		var rect := _tag(title,item.at,item.tint,font_size,item.main or item.hot)
		if rect.has_area():
			_hits.append({"box":rect,"pin":item.pin})
			if item.pin.kind in ["place","goal","trial","other"]:
				if not named.has(item.pin.label): named[item.pin.label] = []
				var anchor: Vector3 = item.pin.position
				named[item.pin.label].append(Vector2(anchor.x,anchor.z))
	# About one physical pixel; keeps passive names legible over a pale roof.
	var label_shadow := Vector2.ONE*clampf(get_viewport_rect().size.x / maxf(1.,get_window().size.x),1.,1.8)
	for r in regions:
		if r.size()<6 or r[5]=="": continue
		if r[0]=="roof" and (zoom<1.5 or floor_view==FloorView.STREET): continue
		var world_region := Rect2(Vector2(r[1],r[2]),Vector2(r[3]-r[1],r[4]-r[2])).abs()
		if _area_already_named(world_region,r[5],named): continue
		var pt := center+Vector2(.5*(r[1]+r[3]),.5*(r[2]+r[4]))*factor
		var dims := FONT.get_string_size(r[5],HORIZONTAL_ALIGNMENT_LEFT,-1,13)
		var rect := Rect2(pt-dims*.5,dims)
		if _room(rect):
			draw_string(FONT,rect.position+Vector2(0,14)+label_shadow,r[5],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#08151efa"))
			draw_string(FONT,rect.position+Vector2(0,14),r[5],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#93b2b7"))
			_text_rects.append(rect)
	draw_string(FONT,Vector2(15,27),"北 ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,15,PAPER)
	var metres := 50 if factor<2. else (20 if factor<5. else 10)
	var width := metres*factor
	draw_line(Vector2(16,size.y-16),Vector2(16+width,size.y-16),PAPER,2.)
	draw_string(FONT,Vector2(16,size.y-23),"%d m"%metres,HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)

	if has_focus() and key_position.is_finite():
		var cursor := project(key_position)
		draw_rect(frame.grow(-1.),Color("#95d7d991"),false,2.)
		draw_circle(cursor,10.,Color("#08151eee"),true,-1.,true)
		draw_circle(cursor,8.,Color("#cbf8ff"),false,1.5,true)
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(cursor+direction*5.,cursor+direction*12.,Color("#cbf8ff"),1.5,true)
