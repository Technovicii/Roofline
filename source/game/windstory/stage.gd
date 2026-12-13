extends Node3D
## One district is resident at a time. Collision extents are authored by
## Blender empties (full width/height/depth), in the same file as the art.
## No fallback meshes are generated if an exported scene is incomplete.
const DISTRICTS := ["oldtown","silverline","glasssea","observatory","relay","shipyard","northbank"]
const DISTRICT_TEXT := ["回湾旧城","银线商区","南栈玻璃海","白岭天文台","中央联络站","钢铁森林","北岸高地"]
const CAST := preload("res://game/v6_cast.gd")
const CABLE := "res://assets/v6/skins/cable.glb"
const WINGS := "res://game/v6_wings.gd"

var d
var p
var camera := Camera3D.new()
var location := -1
var place: Node3D
var cast := {}
var props := {}
var gears := []
var hero: Node3D
var seats: Node3D
var bodies: Array[AABB] = []
var lens := Vector3.ZERO
var shot := Vector3.ZERO
var drift := 0.0
var train: Node3D
var train_origin := Vector3.ZERO
var train_clock := -1.0
var train_out := false
var wings
var cable: Node3D
var tug := 0.
var reel := 0.
var anchor := Vector3.ZERO
var soaring := false
var hang := 0.
var age := 0.
var fog_at_start := 0.
var sun_at_start := 0.
var key_light := OmniLight3D.new()
var dawn_art := []
var dawn_shapes := []
var retract_art := []
var retract_shapes := []
var bridge_down := false
var train_depart_start := 0.

func setup(owner_director) -> void:
	d = owner_director
	p = d.game.player
	camera.near = .045
	camera.far = 870.
	add_child(camera)
	key_light.light_color = Color("ffe1c3")
	key_light.omni_range = 4.3
	key_light.light_energy = .78
	key_light.light_specular = .28
	key_light.omni_attenuation = .72
	key_light.hide()
	add_child(key_light)
	if ResourceLoader.exists(WINGS) and p.visual.get("spine") != null:
		wings = load(WINGS).new()
		p.visual.spine.add_child(wings)
	if ResourceLoader.exists(CABLE):
		cable = load(CABLE).instantiate()
		cable.hide()
		add_child(cable)

func clear_tools() -> void:
	if p.visual.has_method("set_tether"): p.visual.set_tether(Vector3.ZERO)
	tug = 0.
	reel = 0.
	hang = 0.
	if is_instance_valid(cable): cable.hide()
	_set_wings(false)
	if is_instance_valid(wings) and wings.has_method("stow"): wings.stow()

func set_memory(value: bool) -> void:
	if p.visual.has_method("set_memory_skin"): p.visual.set_memory_skin(value)

func shutdown() -> void:
	clear_tools()
	if is_instance_valid(wings):
		wings.get_parent().remove_child(wings)
		wings.queue_free()
	set_memory(false)

func swap(id: int) -> bool:
	clear_tools()
	hero = null
	key_light.hide()
	cast.clear()
	props.clear()
	if is_instance_valid(seats):
		remove_child(seats)
		seats.queue_free()
	seats = Node3D.new()
	add_child(seats)
	if id!=location:
		if is_instance_valid(place):
			remove_child(place)
			place.queue_free()
		location = -1
		train = null
		bodies.clear()
		gears.clear()
		dawn_art.clear()
		dawn_shapes.clear()
		retract_art.clear()
		retract_shapes.clear()
		var file := "res://assets/v6/districts/%s.glb" % DISTRICTS[id]
		if not ResourceLoader.exists(file): return false
		var packed := load(file) as PackedScene
		if not packed: return false
		place = packed.instantiate() as Node3D
		add_child(place)
		var body := StaticBody3D.new()
		place.add_child(body)
		for marker in place.find_children("COL_*","Node3D",true,false):
			var pos: Vector3 = marker.global_position
			var extent: Vector3 = marker.global_basis.get_scale().abs()
			if extent.x<=0. or extent.y<=0. or extent.z<=0.: continue
			var shape := BoxShape3D.new()
			shape.size = extent
			var collision := CollisionShape3D.new()
			collision.shape = shape
			collision.name = marker.name
			body.add_child(collision)
			collision.global_position = pos
			bodies.append(AABB(pos-extent*.5,extent))
			if "Retract" in str(marker.name): retract_shapes.append(collision)
			if "DawnBridge" in str(marker.name): dawn_shapes.append(collision)
		if bodies.is_empty(): return false
		location = id
		if id==4:
			dawn_art = place.find_children("*DawnBridge*","MeshInstance3D",true,false)
			retract_art = place.find_children("*Retract*","MeshInstance3D",true,false)
		if id==0: gears = place.find_children("TideWheel*","Node3D",true,false)
		if id in [0,6]:
			train = place.find_child("GhostTrain*" if id==0 else "Departure*",true,false) as Node3D
			if train: train_origin = train.position
	set_bridge(id==4 and d.chapter==7 and d.part==1)
	for node in dawn_art: node.visible = d.chapter==8
	for node in dawn_shapes: node.disabled = d.chapter!=8
	if train:
		train.visible = id==6
		train.position = train_origin
	train_clock = -1.
	train_out = false
	age = 0.
	return true

func set_bridge(retracted: bool) -> void:
	bridge_down = retracted and not retract_shapes.is_empty() and not retract_art.is_empty()
	for asset in retract_art: asset.visible = not bridge_down
	for marker in retract_shapes: marker.disabled = bridge_down

func grade(id: int, district_chapter := -1) -> void:
	var w = d.game.world
	w.set_chapter_profile(id)
	# Profile 8 retains the game's imported night sky and distant aurora;
	# don't let its moonlit fill crush the costume silhouette on the salt pan.
	if id==8 and location==2:
		w.environment.fog_light_color = Color("ca89be")
		w.environment.fog_density = .0044
		w.sun.light_color = Color("f5b891")
		w.sun.light_energy = 1.09
		w.environment.ambient_light_color = Color("bdc0f5")
		w.environment.ambient_light_energy = .61
	elif id in [7,11,8]:
		w.environment.ambient_light_energy += .12

	preload("res://game/windstory/look.gd").apply(w,d.chapter if district_chapter<0 else district_chapter,DISTRICTS[location])
	fog_at_start = w.environment.fog_density
	sun_at_start = w.sun.light_energy

func actor(key: int, id: String, x: float, dist: float) -> Node3D:
	if id.is_empty(): return null
	var n := CAST.make(id)
	seats.add_child(n)
	if n.get_child_count()==0: n.set_process(false)
	n.position = Vector3(x,.01,-dist)
	n.rotation.y = PI - signf(x)*.41
	cast[key] = n
	return n

func set_hands(value: bool) -> void:
	var hands := p.camera.get_node_or_null("CourierHands") as Node3D
	if is_instance_valid(hands): hands.visible = value and p.first_person

func settle() -> void:
	key_light.hide()
	talk(false)

func talk(on: bool) -> void:
	if is_instance_valid(hero): hero.call("speak",on)

func cut(eye: Vector3, target: Vector3, fov: float) -> void:
	set_hands(false)
	shot = eye
	lens = target
	camera.fov = fov
	camera.position = eye
	camera.look_at(target)
	camera.make_current()
	drift = 0.

func cover() -> void:
	p.avatar_pivot.show()
	cut(Vector3(-1.6,1.76,3.93),Vector3(-3.62,1.12,-9.8),49.)

func title() -> void:
	p.avatar_pivot.show()
	cut(Vector3(-3.2,2.66,3.3)+p.position,Vector3(3.1,.59,-7.8)+p.position,50.)

func scene(index: int) -> void:
	settle()
	hero = cast.get(index)
	if not is_instance_valid(hero):
		p.avatar_pivot.show()
		cut(Vector3(1.83,1.72,3.5)+p.position,p.position+Vector3(-1.,.34,-5.3),48.)
		return
	# The virtual camera is just inside the audience circle. Shoot past
	# the runner's shoulder even if the player arrived facing backwards.
	p.avatar_pivot.hide()
	var h: float = hero.get("height_m")
	var pos: Vector3 = hero.position
	var side := signf(pos.x)
	var duo: bool = (d.chapter==6 and index==1) or (d.chapter==7 and index==2)
	var wide: bool = d.chapter==5 and index==2
	key_light.position = pos + Vector3(-side*.45,h+.47,1.42)
	key_light.light_energy = .98 if d.chapter in [5,7,8] else .72
	key_light.show()
	if wide:
		if hero.has_method("wave"): hero.call("wave",true)
		cut(pos+Vector3(3.7,1.56,3.6),pos+Vector3(-1.05,.79,.28),42.)
		if train:
			train.visible = true
			train.position = train_origin + Vector3.BACK*43.
			train_clock = 0.
	elif duo:
		cut(pos+Vector3(-1.66*side,1.58,2.75),pos+Vector3(.65*side,.95,0.),37.)
	else:
		cut(pos+Vector3(-1.18*side,h-.11,1.85),pos+Vector3(.16*side,h-.48,.05),35.)
	talk(true)

func depart() -> void:
	if train:
		train.visible = true
		train_out = true
		train_depart_start = train.position.z-train_origin.z
		train_clock = 0.

func _process(dt: float) -> void:
	if not d.active or d.game.phase in ["guide","pause"]: return
	for gear in gears:
		gear.rotate_z((-.073 if gear.name=="TideWheelR" else .073)*dt)
	if train_clock>=0. and is_instance_valid(train):
		train_clock += dt
		var t := clampf(train_clock/(3.5 if train_out else 2.5),0.,1.)
		var k := lerpf(train_depart_start,-74.,t*t) if train_out else 43.*(1.-t)*(1.-t)
		train.position = train_origin + Vector3.BACK*k
	if camera.current and not p._reduced_motion and d.flow not in ["journal","pause"]:
		drift += dt
		camera.position = shot+Vector3(sin(drift*.21)*.12,.035*sin(drift*.45),-.15*sin(drift*.17))
		camera.look_at(lens)
	if tug>0. and is_instance_valid(cable):
		var source: Node3D = p.visual.wrists[0].get_node_or_null("Garment")
		var origin: Vector3 = source.global_position if source else p.visual.wrists[0].global_position
		if p.first_person:
			origin = p.camera.to_global(Vector3(-.18,-.17,-.35))
		var dir := anchor-origin
		if dir.length_squared()>.02 and absf(dir.normalized().y)<.99:
			cable.transform = Transform3D(Basis.looking_at(dir).scaled_local(Vector3(1.,1.,dir.length())),origin)
			cable.show()
		else: cable.hide()

func _set_wings(value: bool) -> void:
	if soaring==value: return
	soaring = value
	if is_instance_valid(wings): wings.set_deployed(value)

func pull() -> bool:
	# Only attach the line to real, marked landing surfaces. The capsule
	# remains in charge of every contact, including the takeoff ceiling.
	if reel>0. or p.state not in ["walk","run","idle","sprint","jump","fall"]: return false
	if p.position.y < -3.7 or p.test_move(p.global_transform,Vector3.UP*.41): return false
	var v: Vector3 = p._forward()
	var probe := PhysicsRayQueryParameters3D.new()
	probe.exclude = [p.get_rid()]
	var distances := [17.,15.,13.,11.5,8.] if bridge_down else [11.5,9.6,7.6,6.2]
	for reach in distances:
		var ahead: Vector3 = p.position+v*reach
		probe.from = Vector3(ahead.x,3.6,ahead.z)
		probe.to = Vector3(ahead.x,-1.,ahead.z)
		var contact: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(probe)
		if contact.is_empty(): continue
		anchor = contact.position
		if anchor.y>2.4: continue
		p.velocity = v*11.95+Vector3.UP*(7.8 if p.is_on_floor() else 6.15)
		if p.is_on_floor(): p._jump_buffer = .14
		else: p._grace = 0.
		tug = .37
		if p.visual.has_method("set_tether"): p.visual.set_tether(anchor)
		reel = 2.8
		d.game.sound.play_event("gear_used")
		return true
	return false

func drive(dt: float, ice: bool, storm: bool) -> void:
	age += dt
	reel = maxf(reel-dt,0.)
	if tug>0. and tug<=dt and p.visual.has_method("set_tether"): p.visual.set_tether(Vector3.ZERO)
	tug = maxf(tug-dt,0.)
	if tug<=0. and is_instance_valid(cable): cable.hide()
	if p.is_on_floor(): hang = 0.
	var fly: bool = p.state in ["jump","fall"] and p.velocity.y<0. and p.velocity.y>-14.0 and not p.is_on_floor() and hang<1.22 and Input.is_action_pressed("jump")
	_set_wings(fly)
	if fly:
		hang += dt
		p.velocity.y = maxf(p.velocity.y,-.90)
		var v: Vector3 = p._forward()
		if Input.is_action_pressed("forward") and p.velocity.dot(v)<10.9: p.velocity += v*dt*3.
	# Glass reduces coasting deceleration but does not affect a deliberate
	# reversal, crouch, or precision landing. No momentum persists into pause.
	if ice and p.is_on_floor() and p.state in ["run","walk","sprint","idle"]:
		var v := Vector3(p.velocity.x,0.,p.velocity.z)
		if v.length()>1.2 and p._drive_axis().is_zero_approx():
			p.velocity += v.normalized()*(33.*dt)
		elif v.length()>7.8 and p.sprint_enabled() and v.dot(p._forward())>7.:
			p._carry_window = maxf(p._carry_window,.06)
			if v.length()<11.6: p.velocity += v.normalized()*(9.*dt)
	if storm:
		var wet := smoothstep(0.,175.,-p.position.z)
		var surge := .07*cos(age*.59) if not p._reduced_motion else 0.
		d.game.world.environment.fog_density = fog_at_start*(1.+.35*wet+surge)
		d.game.world.sun.light_energy = sun_at_start*(1.-.17*wet-surge*.4)
	if storm and p.state in ["sprint","jump","fall"] and not p.is_on_wall():
		var front := smoothstep(0.,80.,-p.position.z)
		p.velocity.x += (sin(age*1.97)+.55*sin(age*.83))*dt*front*2.35
