extends SceneTree
## The observation wraps authored copy without moving the camera, clipping
## the close hints or reserving a full-width overlay over the skyline.
const View = preload("res://game/openstory/viewfinder.gd")
const NOTES := [
	["盐楼天井","数一数，这片屋顶要绕几道弯才能回到染布廊？"],
	["纸燕挑台","三只燕子追着一道海风，线头却系在同一根木柱上。"],
	["西厂旧脊","铆在红铁皮上的风杯还在转。对岸的风吹到这儿了。"],
	["街景记忆：铜轨与一屋海风","早船带走一船花。再看远一点，从窑顶朝西看，听风台的纸鸢比钟楼还高。此时站着看，先不赶路。"],
]
var n := 0
var fails := 0

func _initialize() -> void: _run.call_deferred()

func check(ok: bool, what: String) -> void:
	n+=1
	if not ok:
		fails+=1
		push_error(what)

func _inside(block: TextParagraph, width: float, total: int) -> bool:
	var end := 0
	for i in block.get_line_count():
		var extent := block.get_line_size(i)
		if extent.x>width+1.1: return false
		end = int(block.get_line_range(i).y)
	return end==total

func _button(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key)

func _run() -> void:
	for extent in [Vector2(400,240),Vector2(640,360),Vector2(800,450),Vector2(1366,768),Vector2(1920,1080),Vector2(1366,576)]:
		for words in NOTES:
			var l := View._layout_for(extent,words[0],words[1])
			var frame := Rect2(Vector2.ZERO,extent)
			var a: Rect2 = l.feature
			var b: Rect2 = l.tray
			check(frame.encloses(a) and frame.encloses(b) and not a.intersects(b) and a.position.y>b.end.y+18.,"Two edge plates with middle free %s"%str(extent))
			check(_inside(l.heading,a.size.x-l.inset*2.,str(words[0]).length()),"Heading clipped %s: %s"%[str(extent),words[0]])
			check(_inside(l.body,a.size.x-l.inset*2.,str(words[1]).length()),"Copy clipped %s: %s"%[str(extent),words[1]])
			var help: String = View.GUIDE_SHORT if extent.x<760. else View.GUIDE_FULL
			check(_inside(l.help,b.size.x-l.inset*2.,help.length()),"Controls clipped %s"%str(extent))
			check(l.heading.get_size().y+l.body.get_size().y+45. <= a.size.y and l.help.get_size().y+17.<=b.size.y,"Vertical typesetting measured %s"%str(extent))
	for physical in [640.,800.,1024.,1366.,1920.]:
		var logical := Vector2(1280.,720.)
		var ratio: float = physical/logical.x
		var l := View._layout_for(logical,NOTES[3][0],NOTES[3][1],ratio)
		var a: Rect2 = l.feature
		var b: Rect2 = l.tray
		check(float(l.body_px)*ratio>=13. and float(l.controls_px)*ratio>=12.5,"Readable after real viewport scaling to %d px"%physical)
		check(b.end.y+18.<a.position.y and Rect2(Vector2.ZERO,logical).encloses(a) and Rect2(Vector2.ZERO,logical).encloses(b),"Scaled copy still leaves open view")
		check(_inside(l.body,a.size.x-l.inset*2.,str(NOTES[3][1]).length()),"Scaled copy fully reaches last character")
	check(View._layout_for(Vector2(80,90),"","").is_empty(),"Minimized windows may omit plates safely")
	for entry in [[&"mute",KEY_M],[&"fullscreen",KEY_F11],[&"grab",KEY_E]]:
		if not InputMap.has_action(entry[0]):
			InputMap.add_action(entry[0])
			var e := InputEventKey.new()
			e.physical_keycode = entry[1]
			InputMap.action_add_event(entry[0],e)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(7.2,3.3,-1.4)
	var original := camera.position
	var panel := View.new()
	panel.camera = camera
	panel.title = NOTES[0][0]
	panel.note = NOTES[0][1]
	panel.still = true
	panel.home_fov = 40.
	root.add_child(panel)
	panel.size = Vector2(800.,450.)
	await process_frame
	var before := panel._plate_layout
	_button(KEY_EQUAL)
	panel._process(.03)
	check(camera.fov<40. and camera.position==original,"Zoom does not dolly or move the eye")
	_button(KEY_KP_SUBTRACT)
	panel._process(.03)
	check(is_equal_approx(camera.fov,40.),"Numpad reverses a zoom step")
	_button(KEY_KP_ADD)
	_button(KEY_R)
	panel._process(.03)
	check(is_equal_approx(camera.fov,40.),"Recenter returns to authored focal length")
	check(is_same(before,panel._plate_layout),"No text shaping on pan, zoom or recenter")
	_button(KEY_H)
	check(panel.secrets,"H hides both plates")
	_button(KEY_H)
	check(not panel.secrets,"H restores both plates")
	panel.size = Vector2(640.,360.)
	check(not is_same(before,panel._plate_layout) and panel._plate_layout.help.get_line_count()==2,"Changing window width wraps control hints")
	_button(KEY_ESCAPE)
	check(panel.closed,"Escape exits observation")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.queue_free()
	camera.queue_free()
	await process_frame
	print("V64_VIEWFINDER checks=%d failures=%d"%[n,fails])
	quit(1 if fails else 0)
