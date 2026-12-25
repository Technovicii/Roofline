extends "res://game/openstory/workshop/console.gd"
## Same keyboard/mouse, undo/restart and paused original camera as workbenches.
## This job-face leaves a gap above the controls so the original prop and lamps
## still show in the scene; F1 is a larger diagram, not a different puzzle.
var town:=""
var site:=""
var information:Dictionary={}
var overview:=false

func _ready()->void:
	super._ready()

func _draw()->void:
	if not model:return
	var scale_ui:=minf(1.,minf(size.x/890.,size.y/541.))
	# Parent input hit tests expect this console's local coordinates. At
	# the normal minimum 960x540 design a tiny 0.998 factor isn't needed.
	scale_ui=1. if scale_ui>.985 else scale_ui
	var pos:Vector2=(size-BASE*scale_ui)*.5
	if not overview and size.y>=540.:
		pos.y=size.y-528.
	var ready:bool=model.valid()
	draw_set_transform(pos,0.,Vector2.ONE*scale_ui)
	_slab(Rect2(16,2,840,128),Color("#0b202cee"),Color("#657d80"),13)
	_say("%s   /   现场交接    %s"%[town,site],36,28,17,GOLD)
	_say(str(information.title),36,61,25,PAPER)
	_say("F1   %s"%("看现场" if overview else "看大图"),669,61,16,FINE,150,HORIZONTAL_ALIGNMENT_RIGHT)
	_say(str(information.clue),36,92,18,PAPER)
	_say(str(information.hint),36,115,15,FINE)
	var kit_id:int=int(information.get("kit",-1))
	if overview or kit_id>=0:
		draw_rect(Rect2(28,140,816,173),Color("#0a202ceb"))
		match kit_id:
			1: _water()
			3: _horn()
			4: _rail()
			_: _rows(0)
	else:
		# The old survey apparatus stays visible in the middle of the view.
		for i in 3:
			var light:=Vector2(642+i*39,302)
			draw_circle(light,7.,TURQ if model.call("signal_levels")[i] else GOLD,true,-1.,true)

	_slab(Rect2(16,319,840,208),Color("#0b202cf2"),Color("#657d80"),13)
	var controls:Array=model.buttons()
	for i in model.count():
		_key(_socket(i),controls[i],model.selected==i,model.source==i)
	_say(model.feedback(),40,411,17,TURQ if ready else (GOLD if model.notice!="" else FINE))
	var help:="← → 选项  ↑ ↓ 调节"
	if kit_id in [1,3,4] or information.has("sequence"):help="← → 选项  空格 操作"
	_say(help,581,436,15,FINE,248,HORIZONTAL_ALIGNMENT_RIGHT)
	_key(BACK,"暂离   Esc")
	_key(UNDO,"退一步   Z")
	_key(RESET,"重置   R")
	if kit_id==3:_key(LISTEN,"重听   T")
	_key(SEND,str(information.send)+"    Enter",false,ready)

func _rows(_unused:int)->void:
	var seq:=information.has("sequence")
	for i in 3:
		var x:=43.+264.*i
		var is_set:bool=model.call("signal_levels")[i]
		_slab(Rect2(x,157,245,135),Color("#122c35"),TURQ if is_set else DIM,11)
		_say("0%d"%[i+1],x+13,179,15,GOLD)
		if seq:
			var placeholder:Variant=model.values[i] if i<model.values.size() else null
			_say("待操作" if placeholder==null else str(information.sequence[placeholder]),x+15,226,23,PAPER)
		else:
			_say(str(information.items[i]),x+15,213,19,FINE)
			_say(str(information.choices[i][model.values[i]]),x+15,260,30,TURQ if is_set else PAPER)
		draw_circle(Vector2(x+220,178),6.,TURQ if is_set else GOLD,true,-1.,true)

func _action(code:int)->void:
	if code==KEY_F1:
		overview=not overview
		queue_redraw()
		return
	super._action(code)

func _gui_input(e:InputEvent)->void:
	if leaving or not e is InputEventMouse:return
	var scale_ui:=minf(1.,minf(size.x/890.,size.y/541.))
	scale_ui=1. if scale_ui>.985 else scale_ui
	var top:Vector2=(size-BASE*scale_ui)*.5
	if not overview and size.y>=540.:top.y=size.y-528.
	var uv:Vector2=(e.position-top)/scale_ui
	pointer=uv
	var at:=-1
	for i in model.count():
		if _socket(i).has_point(uv):at=i
	var code:=KEY_NONE
	if at>=0:code=KEY_UP
	elif BACK.has_point(uv):code=KEY_ESCAPE
	elif UNDO.has_point(uv):code=KEY_Z
	elif RESET.has_point(uv):code=KEY_R
	elif SEND.has_point(uv):code=KEY_ENTER
	elif LISTEN.has_point(uv) and model.kind==3:code=KEY_T
	elif Rect2(665,34,183,43).has_point(uv):code=KEY_F1
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if code!=KEY_NONE else CURSOR_ARROW
	queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and code!=KEY_NONE:
		accept_event()
		if at>=0:
			model.selected=at
			_action(KEY_DOWN if e.button_index==MOUSE_BUTTON_RIGHT else KEY_UP)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			_action(code)
