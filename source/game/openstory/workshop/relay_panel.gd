extends "res://game/openstory/workshop/console.gd"
## The same bottom controls, key handling and audio feel as the six street
## mechanisms. Never take over the player's camera during the repair.
signal synced
const Circuit=preload("res://game/openstory/workshop/relay_state.gd")
var unit:Circuit
var tick:=0.
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	_sound=AudioStreamPlayer.new()
	_sound.volume_db=-14.
	add_child(_sound)
	resized.connect(queue_redraw)
	if still:unit.manual=true
	unit.still=still
func _process(dt:float)->void:
	if leaving or unit.kind!=1 or unit.manual or unit.valid():return
	tick+=dt
	if tick>=.34:
		tick=0.
		unit.hand=posmod(unit.hand+1,12)
		if unit.nearby():unit.message=""
		synced.emit()
		queue_redraw()
func origin()->Vector2:
	return Vector2((size.x-872.)*.5,size.y-535.)
func socket_box(i:int)->Rect2:
	if unit.kind==0:return Rect2(42+i*159,329,151,47)
	if unit.kind==1:return Rect2(42+i*264,329,257,47)
	return Rect2(191+(i%3)*166,283+(i/3)*53,158,46)
func _draw()->void:
	if not unit:return
	var pos:=origin()
	draw_set_transform(Vector2(pos.x,19.))
	_slab(Rect2(16,0,840,127),Color("#0b202cee"),Color("#657d80"),13)
	_say(Circuit.TITLES[unit.kind],36,34,22,GOLD)
	_say(Circuit.TASKS[unit.kind],164,34,18,PAPER)
	_say(Circuit.STEPS[unit.kind],36,66,17,PAPER)
	if unit.kind==0:
		_say("街面信号",36,102,16,FINE)
		for j in 5:
			_center("%d    %s"%[j+1,"开" if Circuit.GOAL[0][j] else "关"],201+137*j,102,18,GOLD if j%2==0 else FINE)
	elif unit.kind==1:
		_say("街面潮表     先锁 3 或 4，再锁 8 或 9。",36,102,17,GOLD)
		_say("← →   手动逐格         空格   锁定",543,102,16,FINE)
	else:
		_say("配线图        1     2     3     /     4     5     空",36,102,17,GOLD)
		_say("←  ↑  ↓  →     移动空位",621,102,16,FINE)
	draw_set_transform(pos)
	var top:=315. if unit.kind==0 else 266.
	_slab(Rect2(16,top,840,525.-top),Color("#0a202cf0"),Color("#657d80"),13)
	if unit.kind==0:
		for i in 5:
			_key(socket_box(i),"%d    %s"%[i+1,"开" if unit.values[i] else "关"],unit.selected==i,unit.values[i]==1)
	elif unit.kind==1:
		for i in 12:
			var n:=unit.values.size()
			var aim:bool=n<2 and i+1 in [Circuit.GOAL[1][n],Circuit.GOAL[1][n]+1]
			var active:=i==unit.hand
			var x:=73.+66.*i
			_slab(Rect2(x-26,278,52,36),TURQ if active else (Color("#694627") if aim else BASE_TINT),GOLD if aim else DIM,5)
			_center(str(i+1),x,302,16,DARK if active else (GOLD if aim else PAPER))
		for i in 3:_key(socket_box(i),["←   退一格","锁定   空格","进一格   →"][i],false,i==1 and unit.nearby())
	else:
		for i in 6:
			if unit.values[i]==0:
				_slab(socket_box(i),Color("#081820"),GOLD,6)
				_center("空",socket_box(i).get_center().x,socket_box(i).get_center().y+6.,17,GOLD)
			else:_key(socket_box(i),str(unit.values[i]),false,unit.values[i]==Circuit.GOAL[2][i])
	_say(unit.note(),42,414,17,TURQ if unit.valid() else (GOLD if unit.message!="" else FINE))
	draw_line(Vector2(39,433),Vector2(834,433),Color("#37505b"),1.5)
	_key(BACK,"暂离   Esc")
	_key(UNDO,"退一步   Z")
	_key(RESET,"重来   R")
	_key(SEND,Circuit.SEND[unit.kind]+"    Enter",false,unit.valid())
const BASE_TINT:=Color("#223a46")
func _action(code:int)->void:
	if leaving:return
	unit.message=""
	match code:
		KEY_ESCAPE:
			leaving=true
			dismissed.emit(false)
			return
		KEY_ENTER,KEY_KP_ENTER:
			if unit.valid():
				leaving=true
				dismissed.emit(true)
				return
			unit.message="还没对准。请核对上方的街面信号。"
		KEY_R:
			unit.reset()
			unit.message="已重置。"
		KEY_Z,KEY_BACKSPACE:unit.undo()
		_:
			var direct:=code-10000 if code>=10000 and code<10006 else -1
			var delta:=-1 if code==KEY_LEFT else 1
			if unit.kind==0:
				if code in [KEY_LEFT,KEY_RIGHT]:unit.selected=posmod(unit.selected+delta,5)
				else:unit.apply(direct if direct>=0 else unit.selected)
			elif unit.kind==1:
				if code in [KEY_LEFT,KEY_RIGHT]:unit.step(delta)
				elif direct in [0,2]:unit.step(direct-1)
				else:unit.apply(0)
			else:
				if direct>=0:unit.apply(direct)
				else:
					var gap:=unit.values.find(0)
					var diff:int={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-3,KEY_DOWN:3}.get(code,0)
					if diff!=0 and gap+diff>=0 and gap+diff<6:unit.apply(gap+diff)
	_timbre(760 if unit.valid() else (197 if unit.message!="" else 410),79)
	synced.emit()
	queue_redraw()
func _gui_input(e:InputEvent)->void:
	if leaving or not e is InputEventMouse:return
	pointer=e.position-origin()
	var code:=0
	for i in [5,3,6][unit.kind]:
		if socket_box(i).has_point(pointer):code=10000+i
	if BACK.has_point(pointer):code=KEY_ESCAPE
	if UNDO.has_point(pointer):code=KEY_Z
	if RESET.has_point(pointer):code=KEY_R
	if SEND.has_point(pointer):code=KEY_ENTER
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if code else CURSOR_ARROW
	queue_redraw()
	if code and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		_action(code)
func _input(e:InputEvent)->void:
	if leaving or not is_visible_in_tree() or not e is InputEventKey:return
	var code:int=e.keycode if e.keycode!=KEY_NONE else e.physical_keycode
	if code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_Z,KEY_R,KEY_BACKSPACE,KEY_SPACE]:return
	get_viewport().set_input_as_handled()
	if e.pressed and not e.echo:_action(code)
