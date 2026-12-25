extends "res://tests/v64_harbor_sounding.gd"
## Independent 0.408 m gangways in both directions plus lower street.
const W:=-47.17
const E:=-43.91
const G=Vector3(-50.1,5.,19.4)
const I=Vector3(-46.,6.89,11.84)
const J=Vector3(-46.1,7.743,3.6)
const TOP:=6.89
const TOE:=4.29
func plank(t:float,z:float,y:float)->Vector3:return Vector3(t,y,z)
func crossbeam(x:float,off:float,speed:bool,down:bool)->void:
	var lane:=x+off
	var a:=plank(lane,5.45,TOE)
	var b:=plank(lane,11.21,TOP)
	var src:=b if down else a
	var end:=a if down else b
	var toward:Vector3=(end-src)*Vector3(1.,0.,1.)
	var d:=toward.normalized()
	p.respawn(src+Vector3.UP*.055,d)
	await frames(6)
	var first:Vector3=p.position
	hit(KEY_W,true)
	if speed:hit(KEY_SHIFT,true)
	var last=""
	var held:=0
	for tick in 172:
		await physics_frame
		var rem=(end-p.position).dot(d)
		if tick==4:hit(KEY_SHIFT,false)
		if trace and (p.state!=last or tick%7==0): print(tick," ",p.state," ",p.position)
		last=p.state
		if p.is_on_floor():held+=1
		if rem<=.026 or p.position.y<2.7:break
	clear()
	await frames(12)
	var success:=first.distance_to(src)<.18 and p.is_on_floor() and absf(p.position.y-end.y)<.1 and p.position.distance_to(end)<1.37
	check(success,"Beam %.2f off %.2f Sprint:%s down:%s begin:"%[x,off,str(speed),str(down)]+str(first)+" end: "+str(p.position)+" floor: "+str(held))
func run():
	var args=OS.get_cmdline_user_args()
	trace="trace" in args
	await setup(false)
	p.action_performed.connect(act)
	await frames(4)
	for x in [W,E]:
		for off in ([0.] if trace else [0.,.115,-.115,.18,-.18]):
			for speed in [false,true]:
				for flip in [false,true]:
					await crossbeam(x,off,speed,flip)
	# The two narrow braces are NOT a continuous floor.
	var gap:=ray(Vector3(-45.5,7.,7.74),Vector3(-45.5,1.,7.74))
	check(gap.is_empty(),"No phantom floor spanning the two braces")
	await reach("Street preserved",Vector3(-47.24,0.,7.84),Vector3(-41.,0.,7.84),[],false)
	for k in [1.1,1.7,2.24]:
		await reach("Tray %.2f"%k,G,I,[k],true)
		await reach("Roof %.2f"%k,I,J,[k],true)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
