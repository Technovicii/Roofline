extends "res://tests/v64_harbor_sounding.gd"
## Every attempt begins on surveyed geometry. Only key input during the
## flight. ±1 m flare-window samples for a return or a forward transfer.
const WEST:=Vector3(-81.85,3.716,66.6)
const SQUARE:=Vector3(8.94,1.445,-26.95)
const C:=Vector3(-102.1,9.143,79.1)
const D:=Vector3(-50.1,5.1,46.9)
const F:=Vector3(-11.1,3.5,-20.1)
const A:=Vector3(35.4,5.6,-33.9)
func _rise(start:Vector3,end:Vector3,peak:float,rem:float,tag:String):
	clear()
	var d:Vector3=((end-start)*Vector3(1.,0.,1.)).normalized()
	p.respawn(start+Vector3.UP*.046,d)
	await frames(9)
	var source:Vector3=p.position
	var high:=source.y
	var airborne:=false
	var moving:=false
	var folded:=false
	var landed:=false
	hit(KEY_SPACE,true)
	for tick in 510:
		await physics_frame
		var at:Vector3=p.position
		var gap:float=(end-at).dot(d)
		if p.glide.hovering:airborne=true
		high=maxf(high,at.y)
		if not moving and at.y>=peak:
			hit(KEY_W,true)
			moving=true
		if moving and not folded and gap<=rem:
			hit(KEY_SPACE,false)
			folded=true
		if at.y< -1. or gap< -2.12:break
		if moving and p.is_on_floor() and gap<1.21:landed=true;break
	clear()
	await frames(20)
	var ok:bool=airborne and moving and landed and p.position.distance_to(end)<2.25
	check(ok and source.distance_to(start)<.2,tag+" lift %.1f, fold %.1f, peak %.1f "%[peak,rem,high]+str(p.position))
# This is a real grab: without E the same approach bounces off the side.
# Releasing the glide input and tapping Space again is a separate edge.
func _apron(z:float,fold:float,grab:bool):
	var start:Vector3=s.anchors.task_a
	var d:=Vector3(C.x-start.x,0.,z-start.z).normalized()
	clear()
	p.respawn(start+Vector3.UP*.065,d)
	await frames(7)
	var caught:=-1
	var rose:=false
	var air:=false
	var stood:=false
	hit(KEY_SHIFT,true)
	hit(KEY_W,true)
	for tick in 335:
		await physics_frame
		var u:float=(p.position-start).dot(d)
		if tick==5:hit(KEY_SHIFT,false)
		if u>5.65:
			hit(KEY_E,grab)
			hit(KEY_SPACE,(u<fold and caught<0) or (caught>=0 and tick-caught in [9,10]))
		if caught<0 and p.state=="hang":caught=tick
		rose=rose or p.state=="climb"
		air=air or p.glide.active
		if p.position.y<6.2:break
		if p.is_on_floor() and absf(p.position.y-C.y)<.1 and p.position.x> -108.38:
			stood=true
			break
	clear()
	var ok:bool=(stood and rose and caught>=0) if grab else (not stood and not rose and caught<0 and p.position.y<6.2)
	check(air and ok,"Oblique climb z %.1f fold %.2f E %s "%[z,fold,str(grab)]+str(p.position))
func _facade():
	var count:=0
	var aligned:=true
	for n in s.find_children("COL_*_Dwelling","CollisionShape3D",true,false):
		var panel:CollisionShape3D=n
		var roof_name:="COL_%d_Roof"%(int(str(n.name).get_slice("_",1))-1)
		var roof:CollisionShape3D=panel.get_parent().get_node_or_null(roof_name)
		if not roof:aligned=false;continue
		var overhang:Vector3=roof.shape.size-panel.shape.size
		aligned=aligned and absf(overhang.x)<.005 and absf(overhang.z)<.005
		count+=1
	check(count==12 and aligned,"Twelve load-bearing facades follow the rooftop seam")
	for z in [75.,79.,82.,84.]:
		for fold in [26.,27.5,28.34]:
			await _apron(z,fold,true)
		await _apron(z,27.5,false)
func run():
	await setup(false)
	p.action_performed.connect(act)
	var slots:=s.get_tree().get_nodes_in_group(&"v64_lift")
	check(slots.size()==3,"West cliff and two independent wind wells")
	for i in slots.size():
		for j in range(i):
			var a:Vector3=slots[i].global_position
			var b:Vector3=slots[j].global_position
			var planar:=Vector2(a.x-b.x,a.z-b.z).length()
			check(planar>float(slots[i].get_meta("radius"))+float(slots[j].get_meta("radius")),"Disjoint mouths")
	for j in [.38,.86,1.32]:
		await reach("LowWest %.2f"%j,Vector3(-86.3,0,60.33),WEST,[j])
		await reach("LowSquare %.2f"%j,Vector3(8.94,0,-20.03),SQUARE,[j])
	for i in [0.,1.,2.]:
		await _rise(WEST,C,13.6,7.1+i,"WC")
		await _rise(WEST,D,13.6,8.3+i,"WD")
		await _rise(SQUARE,F,12.8,10.9+i,"SF")
		await _rise(SQUARE,A,12.8,8.9+i,"SA")
	await _facade()
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
