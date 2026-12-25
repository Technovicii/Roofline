extends Node3D
## The north local does not intersect the playable map. A separate
## protected lift hoists medicine. The east boarding cabin has real physics.
var stock: Node3D
var following: Node3D
var freight: Node3D
var powered: Node3D
var locked: Node3D
var drums: Array[Node3D] = []
var inbound: Node3D
var clock: Node3D
var cups: Node3D
var starlight: Node3D
var lanterns: Array[Node3D] = []
var director: Node
var elapsed := 0.0
var lift_time := 0.0

func bind(w: Node3D, ring:Node3D) -> void:
	# Only the non-contact local, hands and decorations tick when the viewfinder
	# pauses SceneTree. Dispatch deadlines and physics stay paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	following = stock.duplicate(0) as Node3D
	following.name = "NightReturn"
	add_child(following)
	if w.get_parent() and w.get_parent().has_method("travel"): director = w.get_parent()
	var pivots: Dictionary = {}
	for n: Node3D in ring.find_children("Moving_*","Node3D",true,false):
		n.set_meta("v64_mutable",true)
		if str(n.name).begins_with("Moving_RedLamp"):
			lanterns.append(n)
		else:
			pivots[str(n.name)] = n
	if pivots.has("Moving_HotMeal"):
		var meal:=preload("res://game/openstory/station_meals.gd").new()
		meal.place(w,pivots)
	for side in ["East","West"]:
		if not pivots.has("Moving_"+side+"Wait") or not pivots.has("Moving_"+side+"In"):continue
		var clockwork:=preload("res://game/openstory/station_clockin.gd").new()
		clockwork.place(w,pivots,side)
	for i in 2:
		var drum:Node3D = pivots.get("Moving_Laundry%d"%i)
		if drum: drums.append(drum)
	inbound = pivots.get("Moving_Inbound")
	for index in range(1,12):
		var shade:Node3D = pivots.get("Moving_Shore%02d"%index)
		var light:Node3D = pivots.get("Moving_Inlay%02d"%index)
		if shade and light:
			light.reparent(shade,true)
			lanterns.append(shade)
			w.outcome(0,light)
	clock = pivots.get("Moving_Sweep")
	cups = pivots.get("Moving_Cups")
	starlight = pivots.get("Moving_Starlight")
	freight = pivots.get("Moving_Freight")
	powered = pivots.get("Moving_Powered")
	locked = pivots.get("Moving_Locked")
	if powered!=null:
		w.outcome(0,powered)
		powered.visibility_changed.connect(_power_changed)
		_power_changed()
		if pivots.has("Moving_Deck"):
			var car := preload("res://game/openstory/station_hoist.gd").new()
			car.install(w,pivots.Moving_Deck,powered)
	_animate(0.)

func _power_changed() -> void:
	lift_time = 0.
	if is_instance_valid(locked): locked.visible = not powered.visible
	if is_instance_valid(freight): freight.position.y = 0.

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if director and director.get("flow")=="viewfinder":
		_animate(dt)
	elif not get_tree().paused and (not director or director.get("flow")=="play"):
		_animate(dt)

func _animate(dt:float) -> void:
	elapsed = fmod(elapsed+dt,3600.)
	if is_instance_valid(stock):
		# Same-direction local service with 315 m headway. Avoid reversing on
		# a short viaduct, and leave the two outer express tracks free.
		var phase := fmod(elapsed+20.,36.)
		stock.position.x = -315.+17.5*phase
		following.position = Vector3(-315.+17.5*fmod(phase+18.,36.),16.,-228.)
		if is_instance_valid(inbound):
			# The lamp comes on just ahead of the local's nose appearing
			# from the mountain and clears once the last coach passes.
			var local_x := maxf(stock.position.x,following.position.x)
			var flag := local_x<196.
			if inbound.visible!=flag: inbound.visible = flag
	# The cut-paper car takes 18 seconds, exactly one scene for every
	# train interval. Its reset is occluded by the outer velvet wings.
	if is_instance_valid(starlight):
		var still:bool=director and director.has_method("reduce_motion") and director.call("reduce_motion")
		starlight.position.x=-95. if still else -100.46+10.92*fmod(elapsed+11.,18.)/18.
	if is_instance_valid(cups):
		cups.rotation.y = elapsed*(TAU*1133./3600.)+.347*sin(elapsed*TAU*294./3600.)
	if is_instance_valid(clock):
		clock.rotation.z = -1.214-elapsed*TAU/60.
	if is_instance_valid(freight) and is_instance_valid(powered) and powered.visible:
		var wide := not director or not director.has_method("reduce_motion") or not bool(director.call("reduce_motion"))
		for i in drums.size():
			drums[i].rotation.x = wrapf(drums[i].rotation.x+dt*(1. if i==0 else -1.)*(1.64 if wide else .35),-PI,PI)
		lift_time = fmod(lift_time+dt,18.)
		var up := smoothstep(.28,5.03,lift_time)
		var down := smoothstep(10.1,14.9,lift_time)
		freight.position.y = (up-down)*3.574
	for j in lanterns.size():
		var shade := lanterns[j]
		shade.rotation.z = sin(1.84*elapsed+j*1.324)*.067+sin(.82*elapsed+j)*.031
		shade.rotation.x = sin(2.02*elapsed+j*1.334)*.033
