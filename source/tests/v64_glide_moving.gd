extends "res://tests/v64_glide.gd"
## The real east passenger lift script in isolation. Vary the time until the
## car leaves the upper floor; never promise a place that will not be there.
const Cabin = preload("res://game/openstory/station_hoist.gd")
var cabin
var lamp: Node3D
var lip: StaticBody3D
func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	cabin=Cabin.new()
	lamp=Node3D.new()
	platform.add_child(lamp)
	var art:=Node3D.new()
	platform.add_child(art)
	cabin.install(platform,art,lamp)
	cabin.pilot=p
	box(Vector3(7.82,-.5,17.),Vector3(10.,1.,36.))
	box(Vector3(7.82,5.1,49.),Vector3(9,1.,16.))
	lip = platform.get_child(-1) as StaticBody3D
	for offset in [.10,.9,1.25,1.65,1.8,2.2,2.5,3.,4.6]:
		await sweep(float(offset))
	release()
	p.configure_glide(false)
	platform.queue_free()
	await ticks(5)
	print("V64_GLIDE_MOVING %d/%d"%[checks-errors,checks])
	quit(0 if errors==0 else 1)

func sweep(start: float) -> void:
	release()
	lamp.hide()
	var z := 42.1
	lip.position.z=z+8.
	p.respawn(Vector3(7.82,5.66,z+7.55))
	await ticks(13)
	lamp.show()
	cabin.progress=1.
	cabin.upper=true
	cabin.dwell=6.-start
	cabin.position.y=3.6
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z<=z+.18:break
		await physics_frame
	key(KEY_SPACE)
	await ticks(4)
	var glimpses=0
	var mobile=0
	var ghost=0
	var grounded=0
	var last:=Vector3.ZERO
	var eta=0.
	var last_terrain:=Vector3.ZERO
	for i in 310:
		await physics_frame
		if p.is_on_floor():break
		var ring=p.glide.shadow
		if not ring.visible or ring._alpha<.20:continue
		glimpses+=1
		var foot: Vector3=ring.aim
		var hit=p._ray(foot+Vector3.UP*.09,foot-Vector3.UP*.09)
		if hit.is_empty():
			ghost+=1
			continue
		if hit.collider is AnimatableBody3D:
			mobile+=1
			last=foot
			eta=ring.eta
		else:
			grounded+=1
			last_terrain=foot
	var label := "%.2f s until departure / car %d / terrain %d / ghost %d"%[start,mobile,grounded,ghost]
	check(p.is_on_floor() and p.position.z<24.,label)
	if start<=1.80:
		check(mobile==0 and ghost==0 and p.position.y<.05,"no early cabin ring")
		check(grounded>30 and p.position.distance_to(last_terrain)<.32,"true street landing remains readable")
	elif start>=3.:
		check(p.position.y>3.55 and grounded==0,"actual landing on parked car")
		if cabin.has_method("safe_touchdown"):
			check(mobile>30 and eta>.10 and p.position.distance_to(last)<.34,"explicitly safe parked car")
	else:
		check(mobile==0 and ghost==0,"do not rely on just-departing support")
