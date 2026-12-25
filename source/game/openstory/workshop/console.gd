extends Control
## Full keyboard and mouse parity, including undo, exit and independent
## confirmation. Uses the host's pause/overlay lifecycle, not a new camera.
signal dismissed(success: bool)
signal operated(slot:int,values:Array,done:bool,playing:int)
var compact:=false
const Mechanism = preload("res://game/openstory/workshop/engine.gd")
const FACE = preload("res://assets/ui-font.otf")
const GOLD := Color("#f4bc76")
const TURQ := Color("#84e7cd")
const PAPER := Color("#f7f3e9")
const FINE := Color("#a7bec7")
const DIM := Color("#557280")
const DARK := Color("#091923")
const BASE := Vector2(872,548)
const BACK:=Rect2(38,460,119,48)
const UNDO:=Rect2(170,460,158,48)
const RESET:=Rect2(341,460,136,48)
const LISTEN:=Rect2(490,460,140,48)
const SEND:=Rect2(649,460,185,48)
var model: Mechanism
var pointer:=Vector2.INF
var leaving:=false
var playing:=-1
var timer:=0.
var _sound: AudioStreamPlayer
var still:=false
var _previous:Array=[]
var blend:=1.
var _sounds:Dictionary={}

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	_sound=AudioStreamPlayer.new()
	_sound.volume_db=-13.
	add_child(_sound)
	resized.connect(queue_redraw)
	if model.kind==3: _play_sequence()

func _timbre(freq:int,length:int) -> void:
	var id:=Vector2i(freq,length)
	if not _sounds.has(id):
		var clip:=AudioStreamWAV.new()
		clip.mix_rate=22050
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		var data:=PackedByteArray()
		var n:=roundi(22.05*length)
		data.resize(n*2)
		for j in n:
			var time:=j/22050.
			var t:=TAU*time*freq
			var envelope:=minf(1.,time*85.)*minf(1.,(n-j)/720.)
			var sample:=sin(t)*.76+sin(t*2.003)*.12+sin(t*3.006)*.075
			data.encode_s16(j*2,int(21300.*sample*envelope))
		clip.data=data
		_sounds[id]=clip
	_sound.stream=_sounds[id]
	_sound.play()

func _play_sequence() -> void:
	playing=0
	timer=0.
	_tick_sequence()

func _tick_sequence() -> void:
	if playing>=Mechanism.TAPS.size():playing=-1
	else:
		var long:bool=Mechanism.TAPS[playing]==1
		_timbre(247,400 if long else 130)
		timer=.57 if long else .30
	operated.emit(model.kind,model.values,false,playing)
	queue_redraw()

func _process(dt:float) -> void:
	if leaving:return
	if playing>=0:
		timer-=dt
		if timer<=0.:
			playing+=1
			_tick_sequence()
	if blend<1.:
		blend=minf(1.,blend+dt*5.5)
		queue_redraw()

func origin() -> Vector2:
	if compact:return Vector2((size.x-BASE.x)*.5,size.y-535.)
	return (size-BASE)*.5

func _slab(rect:Rect2,fill:Color,edge:Color,radius:=8) -> void:
	var skin:=StyleBoxFlat.new()
	skin.set_corner_radius_all(radius)
	skin.set_border_width_all(1)
	skin.bg_color=fill
	skin.border_color=edge
	draw_style_box(skin,rect)

func _say(words:String,x:float,y:float,px:int,tint:=PAPER,width:float=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(FACE,Vector2(x,y),words,align,width,px,tint)
func _center(words:String,x:float,y:float,px:int,tint:=PAPER) -> void:
	_say(words,x-135.,y,px,tint,270,HORIZONTAL_ALIGNMENT_CENTER)

func _key(box:Rect2,caption:String,chosen:=false,ready_state:=false) -> void:
	var hot:=box.has_point(pointer)
	_slab(box,TURQ if ready_state else (Color("#314a52") if hot else (Color("#3c3531") if chosen else Color("#1d313e"))),PAPER if hot else (GOLD if chosen else (TURQ if ready_state else Color("#456270"))),7)
	_say(caption,box.position.x,box.position.y+31,17,DARK if ready_state else (GOLD if chosen else PAPER),box.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	if chosen:draw_line(box.position+Vector2(21,3),Vector2(box.end.x-21,box.position.y+3),GOLD,2.2,true)

func _socket(i:int) -> Rect2:
	var span:=792./model.count()
	return Rect2(40.+i*span+5.,329,span-10.,46.)

func _bench() -> void:
	# Keep the real sightline intact. Handles and scales move on the installed
	# machine, both in first person and from the ordinary shoulder rig.
	var n:=model.kind
	var green:=model.valid()
	var pos:=origin()
	var header:=Vector2(pos.x+16,19)
	draw_set_transform(header)
	_slab(Rect2(0,0,840,89 if n==0 else 147),Color("#0b202cee"),Color("#657d80"),13)
	_say(Mechanism.TITLES[n],20,34,22,GOLD)
	_say(Mechanism.PURPOSES[n],142,34,17,PAPER)
	_say(Mechanism.RULES[n],20,68,17,PAPER)
	_say("F1    查看大图",655,33,15,FINE,165,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(pos)
	var top:=276. if n==0 else 318.
	_slab(Rect2(16,top,840,525.-top),Color("#0a202cee"),Color("#657d80"),13)
	# The low roof dials sit below the normal eye line. Keep the lower
	# edge clear of their hands by grouping readings near the title.
	if n!=0:draw_set_transform(Vector2(pos.x,header.y-189.))
	if n==1:
		for j in 3:
			var x:=172.+264.*j
			var amount:=float(model.values[j])
			if blend<1.:amount=_smooth(_previous[j],amount)
			var limit:int=Mechanism.LIMIT[j]
			var extent:=184.*amount/limit
			_center("%d / %d    桶"%[model.values[j],limit],x,294,18,GOLD if model.source==j else PAPER)
			draw_line(Vector2(x-92.,311.),Vector2(x+92.,311.),DIM,6.,true)
			if amount>0.:draw_line(Vector2(x-92.,311.),Vector2(x-92.+extent,311.),TURQ,5.,true)
			if j<2:
				var target:=x-92.+184.*4/limit
				draw_line(Vector2(target,302),Vector2(target,320),GOLD,2.,true)
	elif n==2:
		for j in 2:
			var x:=239.+394.*j
			var value:=float(model.values[j])
			if blend<1.:value=_smooth(_previous[j],value)
			_center("%d kg   ×   %d m"%[j+2,model.values[j]],x,292,18,PAPER)
			draw_line(Vector2(x-122.,312.),Vector2(x+122.,312.),DIM,4.)
			for i in 5:
				var at:=x-122.+61.*i
				draw_line(Vector2(at,305.),Vector2(at,319.),FINE,1.5)
			draw_circle(Vector2(x-122.+61.*(value-1.),312.),7.,GOLD if model.selected==j else TURQ,true,-1.,true)
		_center("%d / 16"%model.moment(),436,306,20,TURQ if green else GOLD)
	elif n==3:
		for row in 2:
			var y:=287.+row*23.
			_say(["来信","回信"][row],50,y+7.,15,FINE)
			var sequence:Array=Mechanism.TAPS if row==0 else model.values
			for j in 7:
				var center:=Vector2(166.+95.*j,y)
				var tint:=GOLD if row==0 else TURQ
				if row==0 and playing==j:draw_circle(center,11.,Color(tint,.29),true,-1.,true)
				if j>=sequence.size():draw_circle(center,3.,DIM,true,-1.,true)
				elif sequence[j]==0:draw_circle(center,5.,tint,true,-1.,true)
				else:draw_line(center-Vector2(19,0),center+Vector2(19,0),tint,6.,true)
	elif n==0:
		var pair:=model.loads()
		_say("左盘    %d 两"%pair.x,54,311,20,PAPER)
		_say("右盘    %d 两"%pair.y,630,311,20,PAPER,191,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(260,301),Vector2(612,301),DIM,2.)
		draw_line(Vector2(436,291),Vector2(436,311),TURQ,2.)
		draw_circle(Vector2(436.+9.*(pair.y-pair.x),301),6.,TURQ if green else GOLD,true,-1.,true)
	else:
		for j in 2:
			_center(("西钟" if j==0 else "东钟")+"    21:%02d"%model.values[j],239.+394*j,310,21,TURQ if model.values[j]==20 else PAPER)

	draw_set_transform(pos)

func _draw() -> void:
	if not model:return
	var n:=model.kind
	var green:=model.valid()
	if compact:_bench()
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#04121d9e"))
		draw_set_transform(origin())
		_slab(Rect2(-5,8,881,549),Color("#010c147f"),Color("#010c1448"),22)
		_slab(Rect2(Vector2.ZERO,BASE),Color("#102732"),Color("#758583"),17)
		_slab(Rect2(6,6,860,536),Color("#122631"),Color("#2e454f"),13)
		for x in [21.,851.]:
			for y in [21.,527.]:
				var p:=Vector2(x,y)
				draw_circle(p,5.3,DARK,true,-1.,true)
				draw_circle(p,4.,DIM,true,-1.,true)
				draw_line(p+Vector2(-2,2),p+Vector2(2,-2),DARK,1.3,true)
		_say(["铃市","旧港","云台站"][n>>1]+"   /   街坊小事     %02d"%[n+1],39,40,15,GOLD)
		_say(Mechanism.TITLES[n],38,83,32)
		_say(Mechanism.PURPOSES[n],196,80,20,FINE)
		var lamp:=Vector2(747,69)
		draw_circle(lamp,9.,Color(TURQ if green else GOLD,.14),true,-1.,true)
		draw_circle(lamp,5.,TURQ if green else GOLD,true,-1.,true)
		_say("就绪" if green else "操作中",765,75,17,TURQ if green else GOLD)
		_say(Mechanism.RULES[n],40,117,18,PAPER)
		var rect:=Rect2(38,139,796,176)
		_slab(rect,Color("#091c27"),Color("#385463"),10)
		for j in 18:
			for k in 4: draw_circle(Vector2(61+j*44,157+k*46),.9,Color("#25404c"))
		match n:
			0: _balance()
			1: _water()
			2: _lift()
			3: _horn()
			4: _rail()
			5: _times()
		if n!=4:_say("F1  返回现场",529,39,15,FINE)
	var buttons:=model.buttons()
	for i in model.count():
		_key(_socket(i),buttons[i],model.selected==i,model.source==i)
	_say(model.feedback(),42,411,17,TURQ if green else (GOLD if model.notice!="" else FINE))
	var help:="← →  选择    ↑ ↓  调节"
	if n in [1,3,4]:help="← →  选择    空格  操作"
	_say(help,566,411,16,FINE,265,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(39,433),Vector2(834,433),Color("#37505b"),1.5)
	_key(BACK,"暂离   Esc")
	_key(UNDO,"退一步   Z")
	_key(RESET,"重来   R")
	if n==3:_key(LISTEN,"重听   T")
	_key(SEND,Mechanism.FINISH[n]+"    Enter",false,green)

func _smooth(prev:float,next:float) -> float:
	return lerpf(prev,next,smoothstep(0.,1.,blend))

func _balance() -> void:
	var load_pair:=model.loads()
	var delta:=float(load_pair.x-load_pair.y)
	if blend<1.:
		var prev:=7.
		for j in 3:prev-=float(_previous[j]*Mechanism.MASS[j])
		delta=_smooth(prev,delta)
	var pivot:=Vector2(436,201)
	draw_line(Vector2(436,289),pivot,GOLD,7.,true)
	draw_line(Vector2(388,289),Vector2(484,289),GOLD,6.,true)
	for i in 21:
		var a:=Vector2.UP.rotated((i-10)*.044)
		draw_line(pivot+a*50.,pivot+a*(41. if i%5==0 else 46.),TURQ if i==10 else DIM,2.,true)
	draw_line(pivot,pivot+Vector2.UP.rotated(-clampf(delta*.05,-.44,.44))*49.,PAPER,3.,true)
	var incline:=clampf(delta*4.,-26.,26.)
	draw_line(pivot+Vector2(-191,incline),pivot+Vector2(191,-incline),GOLD,4.,true)
	draw_circle(pivot,9.,GOLD,true,-1.,true)
	draw_circle(pivot,5.,DARK,true,-1.,true)
	for i in 2:
		var side:=2*i-1
		var tip:=pivot+Vector2(191.*side,-incline*side)
		for k in [-1,1]:draw_line(tip,tip+Vector2(63*k,57),FINE,1.6,true)
		draw_line(tip+Vector2(-63,57),tip+Vector2(63,57),GOLD,3.,true)
		draw_arc(tip+Vector2(0,-23),102.,.90,PI-.90,32,GOLD,2.,true)
		_center("%d 两"%load_pair[i],tip.x,tip.y+45,18,TURQ if model.valid() else PAPER)
		_center("茶叶" if i==0 else "配重",tip.x,tip.y-15,16,FINE)

func _water() -> void:
	for j in 3:
		var x:=172.+264.*j
		var body:=Rect2(x-71,169,142,120)
		var cap:int=Mechanism.LIMIT[j]
		_slab(body,Color("#122e3e"),GOLD if j==model.selected else FINE,5)
		var amt:=float(model.values[j])
		if blend<1.:amt=_smooth(_previous[j],amt)
		var level:=amt*13.
		if level>0.:
			draw_rect(Rect2(x-66,284.-level,132,level),Color("#217f96"))
			draw_line(Vector2(x-66,284.-level),Vector2(x+66,284.-level),TURQ,2.,true)
		for k in range(1,9):
			var shade:=GOLD if k==4 and j<2 else (DIM if k>cap else FINE)
			draw_line(Vector2(x-69,284-k*13),Vector2(x-54,284-k*13),shade,2.,true)
		_center("%d / %d"%[model.values[j],cap],x,238,24)
		if model.source==j:_center("出水",x,161,15,GOLD)
		if j<2:
			draw_line(Vector2(x+72,232),Vector2(x+192,232),DIM,3.)
			_center("4",x+132,220,15,GOLD)

func _lift() -> void:
	for j in 2:
		var y:=190.+70.*j
		_say(["2 kg","3 kg"][j],78,y+6,18,GOLD if j==model.selected else FINE)
		draw_line(Vector2(156,y),Vector2(503,y),DIM,5.)
		for k in 5:
			var x:=170.+78.*k
			draw_line(Vector2(x,y-8),Vector2(x,y+8),FINE,2.)
			_center(str(k+1),x,y+29,15,FINE)
		var v:=float(model.values[j])
		if blend<1.:v=_smooth(_previous[j],v)
		var center:=170.+78.*(v-1)
		_slab(Rect2(center-21,y-15,42,30),GOLD if j==model.selected else FINE,PAPER,5)
		for k in [-1,0,1]:draw_line(Vector2(center+k*8,y-8),Vector2(center+k*8,y+8),DARK,1.8,true)
	_center("合计  /  目标",672,195,17,FINE)
	_center("%d / 16"%model.moment(),672,245,34,TURQ if model.valid() else PAPER)
	_center("kg·m",672,281,16,GOLD)

func _horn() -> void:
	for row in 2:
		var y:=191.+69.*row
		_say(["来信","回信"][row],79,y+6,19,FINE)
		var sequence:Array=Mechanism.TAPS if row==0 else model.values
		for i in 7:
			var p:=Vector2(188.+92.*i,y)
			_slab(Rect2(p-Vector2(37,23),Vector2(74,46)),Color("#18333d"),GOLD if row==0 and playing==i else Color("#2d4d59"),8)
			if i>=sequence.size():continue
			var tint:=GOLD if row==0 else (TURQ if sequence[i]==Mechanism.TAPS[i] else Color("#ff967f"))
			if sequence[i]==0:draw_circle(p,7.,tint,true,-1.,true)
			else:draw_line(p-Vector2(21,0),p+Vector2(21,0),tint,10.,true)

func _rail() -> void:
	var letters:=["A","B","C"]
	var colors:=[GOLD,TURQ,Color("#bfb4f4")]
	var rows:=[0,1,2]
	for j in 3:
		var height:=174.+j*53.
		_center(letters[j],77,height+6,19,colors[j])
		var target:int=Mechanism.END_TRACKS[j]
		_center(letters[target],797,height+6,19,colors[target])
	for i in 4:
		var left:=104.+i*166.
		var right:=left+166.
		if model.selected==i:draw_rect(Rect2(left,154,166,146),Color(GOLD,.05))
		var next:=rows.duplicate()
		var b:=i%2
		if model.values[i]:
			next[b]=rows[b+1]
			next[b+1]=rows[b]
		for j in 3:
			var y:=174.+j*53.
			var end:=174.+next.find(rows[j])*53.
			var path:=PackedVector2Array([Vector2(left,y),Vector2(left+27,y),Vector2(right-27,end),Vector2(right,end)])
			draw_polyline(path,DARK,9.,true)
			draw_polyline(path,colors[rows[j]],3.4,true)
			if j in [b,b+1]:draw_circle(Vector2(left+27,y),4.,PAPER,true,-1.,true)
		rows=next

func _times() -> void:
	for i in 2:
		var p:=Vector2(197.+391.*i,226)
		draw_circle(p,71.,GOLD if model.selected==i else DIM,false,3.,true)
		draw_circle(p,67.,Color("#112b38"),true,-1.,true)
		for j in 60:
			var a:=Vector2.UP.rotated(j*TAU/60.)
			draw_line(p+a*62.,p+a*(54. if j%5==0 else 59.),PAPER if j%5==0 else DIM,1.6,true)
		draw_line(p,p+Vector2.UP.rotated((9.+float(model.values[i])/60.)*TAU/12.)*33.,FINE,5.,true)
		draw_line(p,p+Vector2.UP.rotated(float(model.values[i])*TAU/60.)*53.,GOLD,3.,true)
		draw_circle(p,5.,PAPER,true,-1.,true)
		_say("西钟" if i==0 else "东钟",p.x+93,215,17,FINE)
		_say("21:%02d"%model.values[i],p.x+91,252,27,TURQ if model.values[i]==Mechanism.CLOCK_TARGET else PAPER)

func _action(code:int) -> void:
	if leaving:return
	_previous=model.values.duplicate()
	blend=1.
	var pressed:=false
	playing=-1
	_sound.stop()
	match code:
		KEY_ESCAPE:
			leaving=true
			dismissed.emit(false)
			return
		KEY_ENTER,KEY_KP_ENTER:
			if model.submit():
				leaving=true
				dismissed.emit(true)
				return
			_timbre(131,100)
		KEY_LEFT,KEY_RIGHT:
			model.selected=posmod(model.selected+(1 if code==KEY_RIGHT else -1),model.count())
		KEY_SPACE,KEY_UP,KEY_DOWN:
			model.change(model.selected,-1 if code==KEY_DOWN else 1)
			pressed=true
		KEY_Z,KEY_BACKSPACE:model.undo()
		KEY_R:
			model.reset()
			model.notice="已重置。"
		KEY_F1:
			if model.kind!=4:compact=not compact
		KEY_T:
			if model.kind==3:_play_sequence()
	operated.emit(model.kind,model.values,false,playing)
	if _previous!=model.values and not still:blend=0.
	if pressed and model.kind==3 and _previous!=model.values:
		_timbre(294,130 if model.selected==0 else 400)
	elif pressed:_timbre(784 if model.valid() else 420,75)
	queue_redraw()

func _input(e:InputEvent) -> void:
	if leaving or not is_visible_in_tree() or not e is InputEventKey:return
	var code:int=e.keycode if e.keycode!=KEY_NONE else e.physical_keycode
	if code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_UP,KEY_DOWN,KEY_Z,KEY_BACKSPACE,KEY_R,KEY_T,KEY_F1]:return
	get_viewport().set_input_as_handled()
	if e.pressed and not e.echo:_action(code)

func _gui_input(e:InputEvent) -> void:
	if leaving or not e is InputEventMouse:return
	pointer=e.position-origin()
	var slot:=-1
	for j in model.count():
		if _socket(j).has_point(pointer):slot=j
	var code:=KEY_NONE
	if slot>=0:code=KEY_SPACE
	elif BACK.has_point(pointer):code=KEY_ESCAPE
	elif UNDO.has_point(pointer):code=KEY_Z
	elif RESET.has_point(pointer):code=KEY_R
	elif SEND.has_point(pointer):code=KEY_ENTER
	elif model.kind==3 and LISTEN.has_point(pointer):code=KEY_T
	elif model.kind!=4:
		var toggle:=Rect2(origin()+Vector2(515,16),Vector2(195,38))
		if compact:toggle=Rect2(origin().x+667.,28.,170.,43.)
		if toggle.has_point(e.position):code=KEY_F1
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if code!=KEY_NONE else CURSOR_ARROW
	queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		accept_event()
		if slot>=0:
			model.selected=slot
			_action(KEY_DOWN if e.button_index==MOUSE_BUTTON_RIGHT else KEY_UP)
		elif code!=KEY_NONE and e.button_index==MOUSE_BUTTON_LEFT:_action(code)
