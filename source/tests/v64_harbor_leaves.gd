extends "res://tests/v64_harbor_sounding.gd"
## Small landing plate off the north fish market. Each approach starts from
## a surveyed deck, and only the input stream changes during the attempt.
const Leaves=preload("res://game/openstory/harbor_leaves.gd")
const TWIN=Vector3(46.92,-.364,-118.93)
const TOWER=Vector3(117.,14.2,-149.71)
const CRANE=Vector3(120.62,19.,-115.19)

func _status(label:String,mask:int):
	var vane=s.get_node("TwinLeaf")
	var lit=0
	var raised=0
	for i in 2:
		if vane._fires[i].visible:lit|=1<<i
		if absf(vane._foils[i].rotation.x)>.8:raised|=1<<i
	check(lit==mask and raised==mask and vane.lifted==mask,label+" leaves "+str(vane.lifted)+" backing "+str(lit)+" wings "+str(raised))
	check(not vane.is_physics_processing(),label+" sleeps when still")

func _flight(title:String,start:Vector3,delay:float,free_at:float,fold_at:float,trim:float,expect:int):
	clear()
	var vane=s.get_node("TwinLeaf")
	var quiet:bool=s.get_parent().reduced
	var direct=((TWIN-start)*Vector3(1,0,1)).normalized()
	if absf(trim)>.01:direct=direct.rotated(Vector3.UP,deg_to_rad(trim))
	var prior:int=vane.lifted
	p.respawn(start+Vector3.UP*.043,direct)
	await frames(15)
	check(p.is_on_floor() and p.position.distance_to(start)<.18,title+" grounded at start")
	var jump:=false
	var air:=false
	var landing:=-1
	var high:=0.
	var actuation:=-1
	var first:=Vector3.ZERO
	var length:float=(TWIN-start).dot(direct)
	hit(KEY_W,true)
	hit(KEY_SHIFT,true)
	for tick in 711:
		await physics_frame
		var pos=p.position
		if pos.y< -1.51:break
		var along:float=(pos-start).dot(direct)
		if along>=delay and not jump:
			jump=true
			first=pos
			hit(KEY_SPACE,true)
		if p.glide.active:
			air=true
			high=maxf(high,p.glide.distance)
		if air and along>=free_at:
			hit(KEY_W,false)
		if length-along<fold_at:
			hit(KEY_W,true)
			hit(KEY_SPACE,false)
		if air and p.is_on_floor():
			landing=tick
			break
	clear()
	for tick in 59:
		await physics_frame
		if actuation<0 and vane._opening!=0:actuation=tick
	check(air,title+" real glide %.2fm"%high+" from "+str(first))
	if expect!=prior:
		check(landing>=0 and p.is_on_floor() and Leaves.on_timber(p.position),title+" landed at "+str(p.position))
		check(quiet==(actuation<0),title+" actuator obeys reduced motion")
	elif prior==expect:
		check(actuation==-1,title+" no animation")
	_status(title,expect)

func run():
	check(Leaves.bearing(TOWER)==0 and Leaves.bearing(CRANE)==1,"Pilot bearings")
	check(Leaves.bearing(Vector3(106.,15.,-123.))<0,"Not every rooftop counts")
	check(not Leaves.on_timber(Vector3(46.92,-.359,-112.7)),"Ramp is not the timber landing")
	await setup(false)
	_status("Initially still",0)
	await reach("Approach by foot",Vector3(46.92,0,-106.),TWIN,[],false)
	_status("A walk does not raise leaves",0)
	await _flight("Overflight",CRANE,8.17,23.56,-12.,0.,0)
	await _flight("Missed to port",TOWER,7.46,50.19,-9.,-5.,0)
	await _flight("Lighthouse",TOWER,7.46,50.19,-9.,0.,1)
	await _flight("Lighthouse again",TOWER,7.46,50.19,-9.,0.,1)
	await _flight("Crane",CRANE,8.17,23.56,7.25,0.,3)
	clear()
	var host=s.get_parent()
	host.queue_free()
	await frames(3)
	await setup(true)
	_status("A fresh visit starts from rest",0)
	await _flight("Crane angled",CRANE,8.17,23.56,6.1,-4.,2)
	await _flight("Lighthouse angled",TOWER,7.46,50.19,-9.,4.,3)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
