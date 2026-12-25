extends "res://tests/v64_glide_eye.gd"
## Toggle V or Reduce Motion immediately before, within and after the press.
## Track the visible first-person intervals, not the intentional view cuts.
var drifted:=false
var dist:=0.
var flip:=0.
var latched:=false
var again:=false
var cancel:=false
var at:=0
var folded:=false
var shifted:=false
func changer()->void:
	for i in 189:
		await physics_frame
		if not latched and p.position.x>=dist:
			latched=true
			at=i
			if cancel:
				p.set_comfort({"reduced_motion":true})
				shifted=true
			else:
				key(KEY_V)
				key(KEY_V,false)
		if latched and p.position.x>=flip and not again and i>at+1:
			again=true
			if cancel:
				p.set_comfort({"reduced_motion":false})
				shifted=false
			else:
				key(KEY_V)
				key(KEY_V,false)
			break
func audit(dt:float)->void:
	if not p.first_person:
		folded=true
		previous=Vector3.INF
		return
	if shifted and absf(p.camera.fov-p._first_fov)>.001:
		drifted=true
	super.audit(dt)
func run() -> void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	if await visit(0):
		for phase in [[134.1,136.9],[136.7,137.8],[137.,138.39],[137.9,138.41],[138.,139.41],[138.7,139.7],[140.43,141.07],[140.72,141.28]]:
			dist=phase[0]
			flip=phase[1]
			for off in [false,true]:
				cancel=off
				latched=false
				again=false
				folded=false
				drifted=false
				print("SWITCH ",phase," ",cancel)
				changer()
				await press(127.20,13,95,.29)
				check(latched and again and p.first_person and (folded!=cancel) and not drifted,"toggle delivered and fixed FOV honored")
	head.queue_free()
	await report("GLIDE_TOGGLE")
