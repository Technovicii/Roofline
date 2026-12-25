extends Node3D
## The express, its indicator lights and the dispatcher's forecast always
## share one clock. Two lanes let a later train pass its returning partner.
const DWELL_AHEAD := 5.65
const WINDOW := 1.5
const FINISH := -2.5
const CROSSING := 95.
const SKYWALK := -235.55
const EXPRESS_HEIGHT := 23.
# From the Blender survey: 13.024 m coach pitch + 6.441 m headlight
# offset + .056 m front rim. Screen and score share the leading edge.
const NOSE := 19.521
var seconds := -99.
var serial := 0
var eastbound := false
var rolling: Array[Node3D] = []
var direction := [1,1]
var speeds := [0.,0.]
var beacon: Node3D
var standby: Node3D
var controller: Node

func setup(w:Node3D, stock:Node3D, art:Node3D) -> void:
	name = "SignalBox"
	w.add_child(self)
	if w.get_parent() and w.get_parent().has_method("travel"): controller = w.get_parent()
	w.set_meta("call_train",Callable(self,"request"))
	w.set_meta("station_train",Callable(self,"forecast"))
	beacon = art.find_child("Moving_BellClear",true,false) as Node3D
	standby = art.find_child("Moving_BellIdle",true,false) as Node3D
	if beacon: beacon.hide()
	for i in 2:
		var car := stock.duplicate(0) as Node3D
		car.name = "SignalLine%d"%i
		car.hide()
		add_child(car)
		rolling.append(car)

func request() -> bool:
	if seconds>=FINISH: return false
	seconds = DWELL_AHEAD
	var track := serial%2
	eastbound = track==1
	var sign_x := 1 if eastbound else -1
	direction[track] = sign_x
	speeds[track] = 51. if eastbound else 34.8
	var train := rolling[track]
	train.rotation.y = 0. if eastbound else PI
	train.position = Vector3(CROSSING-sign_x*(DWELL_AHEAD*speeds[track]+NOSE),EXPRESS_HEIGHT,SKYWALK-6.26*track)
	train.show()
	serial += 1
	return true

func forecast() -> Dictionary:
	return {"running":seconds>=FINISH,"direction":"西→东" if eastbound else "东→西","remaining":seconds}

func _process(dt:float) -> void:
	if serial==0 or not is_visible_in_tree(): return
	if controller and controller.get("flow")!="play": return
	seconds = maxf(seconds-dt,-30.)
	for i in 2:
		var car := rolling[i]
		if not car.visible: continue
		if i==(serial-1)%2:
			car.position.x = CROSSING-direction[i]*(seconds*speeds[i]+NOSE)
		else:
			car.position.x += direction[i]*speeds[i]*dt
		if direction[i]*car.position.x>320.: car.hide()
	var open := absf(seconds)<=WINDOW
	if beacon and beacon.visible!=open: beacon.visible = open
	if standby and standby.visible==open: standby.visible = not open
