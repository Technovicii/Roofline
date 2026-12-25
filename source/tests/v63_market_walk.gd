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
var stopping:=1.5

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

func leg(goal:Vector3, jump:float=-99.,grab:float=-99.,slide:float=-99.)->bool:
	var first:Vector3=p.position
	var direction:=goal-first;direction.y=0.
	var length:=direction.length()
	direction=direction.normalized()
	p.yaw=atan2(-direction.x,-direction.z)
	key(KEY_W,true);key(KEY_SHIFT,true)
	var jumped:=false
	var lock:=0
	for i in 500:
		await physics_frame
		var foot:Vector3=p.position
		var left:= (goal-foot).dot(direction)
		var on_floor: bool=p.is_on_floor()
		if trace and i%10==0:print(i, " FOOT ",foot,"→",goal," ", p.state, " left=",left," ",p.velocity)
		if absf(goal.y-foot.y)<.24 and left<stopping and left> -1.6 and on_floor:
			clear()
			await tick(17)
			return p.position.distance_to(goal)<2.
		if left< -2.1 or foot.y<-.5:break
		if not jumped and jump>0 and left<jump and on_floor:
			jumped=true;lock=2
		if p.state=="hang" and i%10==0: lock=2
		key(KEY_E,grab>0 and left<grab)
		key(KEY_C,slide>0 and left<slide)
		key(KEY_SPACE,lock>0)
		lock-=1
	clear()
	return false

func _test()->void:
	trace="trace" in OS.get_cmdline_user_args()
	Keys.install(Keys.DEFAULTS)
	w=Stage.new()
	root.add_child(w)
	w.build(0,preload("res://game/openstory/cases.gd").districts()[0])
	p=Player.new();root.add_child(p);p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(func(a):actions[a]=actions.get(a,0)+1)
	await tick(4)
	print("District: ",w.anchors," collider count=", w._static.get_child_count())
	for id in w.anchors:
		var pt:Vector3=w.anchors[id]
		await start(pt,Vector3.FORWARD)
		check(p.is_on_floor() and p.position.distance_to(pt)<.2,"Anchor "+id)
	await start(Vector3(22,0,-1),Vector3.FORWARD)
	check(await leg(Vector3(22,5.9,-22)),"Ledger ramp")
	check(await leg(w.anchors.task_a,12.2),"Ledger East 4.3m")
	await start(Vector3(0,0,2),Vector3.FORWARD)
	check(await leg(w.anchors.task_b,13.0,4.2),"Bell steps 3.5 + 2.02 pull-up")
	await start(Vector3(-20,0,2),Vector3.BACK)
	check(await leg(Vector3(-20,5.4,14.5)),"Valve ramp")
	check(await leg(Vector3(-40,5.65,14.5)),"Valve walk bridge")
	check(await leg(w.anchors.optional_a,-99,4.2),"Valve pull-up")
	await start(Vector3(-22,0,-1),Vector3.FORWARD)
	check(await leg(Vector3(-22,5.9,-21)),"Garden ramp")
	check(await leg(w.anchors.optional_b,12.9),"Garden West")
	await start(Vector3(23,0,1),Vector3.BACK)
	check(await leg(Vector3(23,5.95,22)),"Silk ramp")
	check(await leg(w.anchors.optional2_a,13.78,5.2),"Parasol 5.0 + 1.9 pull-up")
	await start(Vector3(-19,0,2),Vector3.BACK)
	check(await leg(w.anchors.optional2_b,12.2),"Noodles 4.2")
	await start(Vector3(41,0,11),Vector3.FORWARD)
	check(await leg(Vector3(41,6.2,-22),12.05),"Ledger alternate from south")
	await start(Vector3(42,0,60),Vector3.FORWARD)
	check(await leg(w.anchors.optional2_a,12.9,4.25),"Parasol alternate from south")
	await start(Vector3(-40,6,-5),Vector3.FORWARD)
	check(await leg(w.anchors.optional_b,10.98),"Greenhouse alternate from south")
	await start(Vector3(-40,5.65,12),Vector3.FORWARD)
	check(await leg(Vector3(-40,5.8,4)),"Service bridge")
	await start(Vector3(0,0,8),Vector3.BACK)
	check(await leg(w.anchors.exit),"Station across plaza")
	await start(w.anchors.spawn,w.spawn_heading)
	check(await leg(w.anchors.coordinator),"Approach Xu Yao from the shipped spawn")
	await start(Vector3(-20.5,0,1),Vector3.FORWARD)
	check(await leg(Vector3(-20.5,5.9,-21)),"Sun loft: west ascent")
	check(await leg(Vector3(-20.5,6.,-37),10.94),"Sun loft: west crossing")
	check(await leg(Vector3(-27.,6.,-37)),"Sun loft: find north edge")
	stopping=1.02
	check(await leg(Vector3(-27.,6.44,-51.5),7.29),"Sun loft: long jump")
	check(await leg(Vector3(-27.,8.34,-55.5),-99,3.65),"Sun loft: climb first setback")
	check(await leg(w.anchors.lookout,-99,5.69),"Sun loft: climb both lips")
	stopping=1.5
	await start(Vector3(-40,7.35,20),Vector3.FORWARD)
	check(await leg(Vector3(-40,6,-5)),"Go straight from water tower to west roof")
	check(await leg(w.anchors.optional_b,10.98),"Cross from west roof to greenhouse")
	await start(Vector3(22,5.9,-22),Vector3.LEFT)
	check(await leg(Vector3(22,5.9,-20)),"Turn to arcade")
	check(await leg(Vector3(0,5.8,-20)),"Arcade, upper-level shortcut")
	check(await leg(w.anchors.task_b,13.0,4.2),"Arcade into bell terrace")
	await start(Vector3(-20,5.4,20),Vector3.RIGHT)
	check(await leg(Vector3(18,5.95,20),21.17,7.6),"Cross the southern span and hurdle")
	w.apply_results([4,4,4]);await tick(3)
	for k in range(3):
		check(w.outcomes[k].size()>=4,"Reveals "+str(k))
	for row in [[Vector3(7.5,6,-40),Vector3(25,6.6,-40)],[Vector3(-42,6.4,-26),Vector3(-42,6.8,-42)],[Vector3(-18,5.8,39),Vector3(-18,5.4,54)]]:
		await start(row[0],row[1]-row[0]);check(await leg(row[1]),"Repair bridge "+str(row))
	print("TOTAL ",total-failures,"/",total)
	quit(1 if failures>0 else 0)
