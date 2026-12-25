extends SceneTree
const Stage = preload("res://game/openstory/stage.gd")
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
var w
var p
var failures:=0
var total:=0
var held:={}
var actions:={}
var trace:=false
var stopping:=1.12

func _initialize()->void:
	call_deferred("_test")

func check(b: bool, caption: String)->void:
	total+=1
	if not b:
		failures+=1
		print("FAIL ", caption, " ",p.position, " ",p.state, " ",p.velocity," ",actions)
	else:
		print("PASS ", caption," ",actions)

func tick(n:int)->void:
	for i in n: await physics_frame

func key(code: Key, down: bool)->void:
	if held.get(code,false)==down:return
	held[code]=down
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func clear()->void:
	for code in held.keys():key(code,false)

func start(first:Vector3,face:Vector3)->void:
	clear()
	p.respawn(first+Vector3.UP*.055,face)
	await tick(12)
	actions.clear()

## Independent leg coordinates are [east, north, height, jump@, grip@, fold@, slide@, stop@].
## Every transition, including the mandatory steep finish, uses the shipping player.
## No velocity/position writes between the start and the last row of a sequence.
func go(row:Array) -> bool:
	var goal:=Vector3(row[0], row[2], -row[1])
	var jump:=float(row[3]) if row.size()>3 else 0.
	var grip:=float(row[4]) if row.size()>4 else 0.
	var fold:=float(row[5]) if row.size()>5 else 0.
	var slide:=float(row[6]) if row.size()>6 else 0.
	var stop:=float(row[7]) if row.size()>7 else stopping
	var first:Vector3=p.position
	var direction:=goal-first;direction.y=0.
	direction=direction.normalized()
	p.yaw=atan2(-direction.x,-direction.z)
	key(KEY_W,true)
	if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
	var jumped:=false
	var lock:=0
	var hanging:=0
	var unfolded:=false
	for i in 800:
		await physics_frame
		var foot:Vector3=p.position
		var left:= (goal-foot).dot(direction)
		var on_floor:bool=p.is_on_floor()
		if trace and i%10==0:print(i," FOOT ",foot," → ",goal," ",p.state," left=",left," ",p.velocity)
		if absf(goal.y-foot.y)<.26 and left<stop and left> -2.4 and on_floor:
			clear()
			await tick(22)
			if trace:print("STOP ",p.position)
			return p.position.distance_to(goal)<2.42 and p.is_on_floor()
		if left< -2.6 or foot.y< -5.:break
		if not jumped and jump>0 and left<jump and on_floor:
			jumped=true;lock=2;unfolded=fold>0
		if p.state=="hang":
			hanging+=1;unfolded=false
			if hanging%12==0:lock=2
		else:hanging=0
		if jumped and i>10 and on_floor and lock<0:unfolded=false
		key(KEY_E,grip>0 and left<grip and p.state not in ["hang","climb","vault"])
		key(KEY_C,slide>0 and left<slide and left>slide-5.)
		key(KEY_SPACE,lock>0 or (unfolded and left>fold))
		lock-=1
	clear()
	return false

func run_legs(seq:Array,label:String) -> bool:
	var k:=0
	for row in seq:
		k+=1
		var ok:bool=await go(row)
		check(ok,"%s %d %s"%[label,k,row])
		if not ok:return false
	return true

func series(at:Vector3,rows:Array,label:String) -> void:
	await start(at,Vector3.FORWARD)
	await run_legs(rows,label)

const THROUGH_MARKET:=[[1.66,-2,0],[8,0,0],[33,0,0],[35,-1.4,0],[48,-1.4,0],[65,0,0],[80,0,0],[80,14.8,0],[76.5,15,0]]
const BLUE_HALL:=[[80,15,0],[80,40,7.4],[75.5,40,7.4],[80,40,7.4],[80,59,8.15,14.8,0,0,6.5],[80,72,10.5,11.7,9],[80,78.5,12.4,0,5],[80,86,14.5,0,7]]
const BELL:=[[79.3,90.9,14.5],[74.25,98.38,16.8,8.37,6.11],[73.3,102.5,18.65,0,4.2],[71,106,20,0,4],[80,146,13.6,37.65,0,1],[80,157,16,6.0,4],[80,161,17.4,0,4]]
const SWALLOW:=[[53,66,0],[53,78,3],[53,81.3,5,0,4],[53,84.5,6.97,0,4],[59,81,8.98,6.63,5],[59,92,10.45,9.62,6],[58,97.2,12.4,0,5],[55.2,101,14.45,0,4.8],[55.2,103,14.45],[58.6,103,16.45,0,4],[62.8,103,18.5,0,4],[71,106,20,6.16,5],[80,146,13.6,37.65,0,1]]
const LAUNDRY:=[[80,15,0],[80,38,7.4],[86.2,38,7.4],[83,39,7.4],[82,58.5,8.15,14.46,0,0,6.5],[85.9,58.8,8.15],[98.2,59,7.25],[98.2,70,9.85,7.88,5.94],[96.3,71,9.85]]
const NO_WING:=[[80,141,0],[88,141,0],[99,141,0],[99.9,175,0],[105,177,0],[105,159,6.95],[105,143,7.85,12.9,6],[92,143,9.85,9.8,7],[92,146.5,9.85],[95.8,146.5,11.8,0,5],[95.8,158,11.75,7.88],[95.8,163,13.65,0,4],[95.8,168,15.65,0,4],[86.4,168,17.4,8.75,6.4],[87.7,161,17.4],[80,161,17.4]]
const TEA_BOAT:=[[64.5,138,-1.47,6.73,5.5],[64.5,141,0,0,3]]
const MILL_BOAT:=[[100,137.8,-.96,5.12,4.7],[100,141,0,0,4]]

func boot() -> void:
	trace="trace" in OS.get_cmdline_user_args()
	Keys.install(Keys.DEFAULTS)
	w=Stage.new()
	root.add_child(w)
	w.build(0,preload("res://game/openstory/cases.gd").districts()[0])
	p=Player.new();root.add_child(p);p.configure_glide(true)
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(func(a):actions[a]=actions.get(a,0)+1)
	await tick(4)
	print("Market collider count=",w._static.get_child_count())

func _test() -> void:
	await boot()
	var args:=OS.get_cmdline_user_args()
	if "all" in args or "anchor" in args or args.is_empty():
		for id in w.anchors:
			var pt:Vector3=w.anchors[id]
			await start(pt,Vector3.FORWARD)
			check(p.is_on_floor() and p.position.distance_to(pt)<.2,"Anchor "+id)
		check(w.find_child("MirrorQuay*",true,false)!=null,"Clustered model is loaded")
		var laundry:Array=w.find_children("Laundry_*","MeshInstance3D",true,false)
		check(laundry.size()==3,"All three laundry meshes found")
		if w.has_meta("market_laundry"):
			for i in range(8):
				w.get_meta("market_laundry").call(i)
				for cloth in laundry:
					var k:=int(cloth.name.get_slice("_",1))
					check(cloth.visible==((i&(1<<k))!=0),"Laundry %s at %s"%[k,i])
	if "all" in args or "main" in args or args.is_empty():
		await series(w.anchors.spawn,THROUGH_MARKET+BLUE_HALL+BELL,"Tea & Bell")
	if "all" in args or "trial" in args or args.is_empty():
		await series(w.anchors.visitor_1,SWALLOW,"Swallow")
		await series(w.anchors.visitor_0,LAUNDRY,"Dye")
	if "all" in args or "rescue" in args or args.is_empty():
		await series(Vector3(64.5,-2.91,-129),TEA_BOAT,"Tea lighter")
		await series(Vector3(100,-2.84,-128),MILL_BOAT,"Mill lighter")
		await series(Vector3(80,0,-110),NO_WING,"Alternative climb")
	print("MARKET_WALK ",total-failures,"/",total)
	quit(1 if failures>0 else 0)
