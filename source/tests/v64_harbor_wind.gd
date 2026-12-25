extends "res://tests/v64_harbor_sounding.gd"
## User changes Reduce Motion from the same paused tree as the real options
## panel. Inspect the authored pivots, not the frame clock or an FPS estimate.
var wind
func pose(index:int) -> Vector3:
	return wind._mounts[index].rotation

func option(b: bool)->void:
	paused=true
	await process_frame
	s.get_parent().reduced=b
	await process_frame
	paused=false
	await frames(2)

func run():
	await setup(false)
	wind=s.get_node("PortWind")
	var fixtures:=int(wind._mounts.size())
	check(wind._kites==3,"Three paper birds, one tether")
	check(fixtures==14,"Three tethers and eleven windsocks ("+str(fixtures)+")")
	check(wind.is_processing(),"Breeze runs in normal mode")
	var near:=Vector3(-153.,0.,29.)
	var far:=Vector3(117.,19.,-116.)
	p.respawn(near+Vector3.UP*.1,Vector3.FORWARD)
	await frames(22)
	var initial:=pose(0)
	var pos:Vector3=p.camera.global_position
	var basis:Basis=p.camera.global_basis
	await frames(70)
	check(initial.distance_to(pose(0))>.008,"Wind reached the kite orchard")
	check(pose(0).distance_to(pose(1))>.007 and pose(1).distance_to(pose(2))>.007,"Fabric responds at staggered phases")
	check(pos.distance_to(p.camera.global_position)<.06 and basis.is_equal_approx(p.camera.global_basis),"Breeze cannot move an idle camera")
	var immobile:=true
	for i in fixtures:
		var at:Vector3=wind._mounts[i].global_position
		if at.distance_squared_to(wind._anchors[i])>.00003:immobile=false
	check(immobile,"All pivot positions fixed")
	p.respawn(far+Vector3.UP*.03,Vector3.FORWARD)
	await frames(16)
	check((wind._active & 7)==0 and pose(0).is_zero_approx(),"West is still from crane")
	p.respawn(near+Vector3.UP*.1,Vector3.FORWARD)
	await frames(18)
	var before_quiet:=pose(0)
	await option(true)
	var frozen:=pose(0)
	check(not wind.is_processing(),"No polling while reduced")
	check(frozen.distance_to(before_quiet)<.012,"No resetting pop when gain is cut")
	p.respawn(far+Vector3.UP*.03,Vector3.FORWARD)
	await frames(23)
	check(frozen.is_equal_approx(pose(0)),"No motion at distance")
	p.respawn(near+Vector3.UP*.1,Vector3.FORWARD)
	await frames(21)
	check(frozen.is_equal_approx(pose(0)),"No motion up close")
	await option(false)
	check(wind.is_processing(),"Restart on resume")
	await frames(37)
	check(not frozen.is_equal_approx(pose(0)),"Responsive again")
	if fixtures>=14:
		var i:int=wind._mounts.find(wind._mounts[0].get_parent().find_child("Sleeve_02",true,false))
		check(i>=3,"West cliff has an articulated pennant")
		if i>=3:
			p.respawn(Vector3(-162,11.45,4),Vector3.LEFT)
			await frames(12)
			var wake:=0.
			var opened:=false
			var launched:=false
			var folded:=false
			var landed:=false
			hit(KEY_W,true)
			hit(KEY_SHIFT,true)
			for frame in 280:
				await physics_frame
				wake=maxf(wake,wind._wake[i].length())
				if not launched and p.position.x< -169.05:
					launched=true
					hit(KEY_SPACE,true)
				if p.glide.active:opened=true
				if not folded and p.position.x< -191.15:
					folded=true
					hit(KEY_SPACE,false)
				if opened and p.is_on_floor():landed=true;break
			clear()
			await frames(50)
			print("route ",opened," ",landed," ",p.position," ",p.glide.last_landing)
			check(opened and landed and absf(p.position.x+196.5)<2.,"Islet still reachable using the real input chain")
			check(wake>.11,"The passing glider pulls at a sleeve (%0.3f)"%wake)
			check(wind._wake[i].length()<.01,"Slipstream decays")
	var old=s.get_parent()
	old.queue_free()
	await frames(3)
	await setup(true)
	wind=s.get_node("PortWind")
	p.respawn(near+Vector3.UP*.1,Vector3.FORWARD)
	await frames(16)
	var parked:bool=not wind.is_processing()
	for i in wind._mounts.size():
		parked=parked and pose(i).is_zero_approx()
	check(parked,"Fresh visit with setting enabled binds no running motion")
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
