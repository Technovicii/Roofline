extends Node3D
## The mechanical chapters share one physics clock, advanced by Director only
## in active play. No timers, time-scale overrides, or sleeping tweens can
## advance a gate while the pause / chapter / comfort screen is on top.
const U := Vector3.UP
var shutters: Array[Dictionary] = []
var breaks: Array[Dictionary] = []
var rotors: Array[Dictionary] = []
var warning := 0.0
var _clock := 0.0
var _box_mesh := BoxMesh.new()
var _lime: Material
var _amber: Material
var _ember: Material

func _ink(color:String, glow:float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.emission_enabled=true
	m.emission=Color(color)
	m.emission_energy_multiplier=glow
	return m

func _ready() -> void:
	_lime = _ink("6dffe1", 1.8)
	_amber = _ink("ffae43", 1.5)
	_ember = _ink("ff4642", 2.0)

func _bar(parent:Node3D, at:Vector3, size:Vector3, coating:Material, angle:=0.) -> MeshInstance3D:
	var child := MeshInstance3D.new()
	child.mesh = _box_mesh
	child.material_override = coating
	child.position = at
	child.rotation.z = angle
	child.scale = size
	child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(child)
	return child

func _solid(parent:CollisionObject3D, size:Vector3, at:Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position = at
	parent.add_child(collider)

func shutter(kit, at:Vector3, d:Vector3, w:float) -> void:
	var basis := Basis.looking_at(d,U)
	var right := d.cross(U)
	var item := AnimatableBody3D.new()
	item.name = "Escapement%d"%shutters.size()
	item.sync_to_physics = false
	item.transform=Transform3D(basis,at+U*1.18)
	add_child(item)
	_solid(item,Vector3(w+.04,2.75,1.18),U*1.375)
	_bar(item,U*1.375,Vector3(w,2.75,1.18),kit.mats.hull)
	_bar(item,Vector3(0,.12,.61),Vector3(w-.16,.23,.052),kit.mats.ink)
	var strip := _bar(item,Vector3(0,.118,.648),Vector3(w-.32,.107,.032),_amber)
	for j in 6:
		_bar(item,Vector3(0,.92+.24*j,.61),Vector3(w-.33,.158,.11),kit.mats.brass)
	# A collapsing chevron indicates that crouching is always viable.
	for j:float in [-1.,1.]:
		_bar(item,Vector3(j*.238,.53,.62),Vector3(.59,.075,.067),kit.mats.cream,j*.52)
		var support := at+right*(w*.5+.02)*j
		kit.box(support+U*2.89,Vector3(.34,5.78,1.69),"hull",true,basis)
		kit.box(support+U*2.89-d*.86,Vector3(.154,5.74,.1),"brass",false,basis)
		kit.box(support+U*2.55-d*.92,Vector3(.053,4.71,.05),"edge",false,basis,false)
		for h in 11:
			kit.box(support+U*(.4+h*.46)-d*.939,Vector3(.30,.053,.041),"brass",false,basis,false)
	kit.box(at+U*4.82,Vector3(w+.62,2.,1.95),"slate",true,basis)
	kit.box(at+U*5.85,Vector3(w+.97,.22,2.15),"brass",false,basis)
	kit.sign_at(at+U*4.29-d*1.04,d,"绿灯直行    /    黄灯滑铲",w+.38,.72,"cream","ink",.0068)
	for j in 3: kit.arrow(at-d*(1.53+j*.87)+U*.049,d,"trail",.86)
	shutters.append({"body":item,"at":at,"dir":d,"w":w,"strip":strip,"base":1.18,
		"phase":float(shutters.size())*1.58,"freq":1.4+.14*shutters.size()})

func brittle(kit, at:Vector3, d:Vector3, w:float, length:float, ttl:float) -> void:
	# A physical red deck at a gap; it never moves until it has released.
	# This matters for standing, platform momentum and the anchor veto.
	var base:=StaticBody3D.new()
	base.name="RedPlate%d"%breaks.size()
	base.transform=Transform3D(Basis.looking_at(d,U),at)
	add_child(base)
	base.add_to_group("breakaway")
	_solid(base,Vector3(w,.38,length),-U*.19)
	var skin:=Node3D.new()
	base.add_child(skin)
	_bar(skin,-U*.19,Vector3(w,.38,length),kit.mats.red)
	var line:=_bar(skin,Vector3(0,-.23,length*.5+.012),Vector3(w-.1,.08,.033),_ember)
	var segments:Array[MeshInstance3D]=[]
	for j in 8:
		var point:=Vector3(0,.007,(.5-(j+.5)/8.)*length)
		_bar(skin,point,Vector3(w-.24,.012,length/8.-.055),kit.mats.slate)
		for side:float in [-1.,1.]:
			var lamp:=_bar(skin,point+Vector3(w*.438*side,.019,0),Vector3(.11,.044,length/8.-.134),_amber)
			segments.append(lamp)
			var stripe:=_bar(skin,point+Vector3(w*.215*side,.021,0),Vector3(w*.35,.016,.118),kit.mats.red)
			stripe.rotation.y=-side*.40
	_bar(skin,Vector3(0,.028,-length*.5+.092),Vector3(w-.045,.032,.166),_amber)
	breaks.append({"body":base,"skin":skin,"line":line,"lamps":segments,"at":at,"dir":d,
		"w":w,"length":length,"ttl":ttl,"time":-1.,"gone":false})

func reset_breaks() -> void:
	warning=0.
	for slot in breaks:
		slot.body.collision_layer=1
		slot.skin.transform=Transform3D.IDENTITY
		slot.skin.show()
		slot.time=-1.
		slot.gone=false
		for bar in slot.lamps: bar.material_override=_amber

func step_runner(player:CharacterBody3D,dt:float) -> void:
	var reduced:bool=player.get("_reduced_motion")
	var pos:=player.global_position
	_clock+=dt
	warning=0.
	for s in shutters:
		var delta:Vector3=pos-s.at
		var local_z:float=absf(delta.dot(s.dir))
		var side:Vector3=s.dir.cross(U)
		var phase:float=_clock*s.freq+s.phase
		var rise:=smoothstep(-.62,.62,sin(phase))
		var target:=1.18+1.66*rise
		# Pressure interlock: never close on a player already in the doorway.
		# Getting stuck outside a closed gate cannot freeze the gate shut.
		var inside:bool=local_z<1.18 and absf(delta.dot(side))<s.w*.5+.34 and delta.y<2.95 and delta.y>-.85
		if inside: target=maxf(target,s.base)
		s.base=move_toward(s.base,target,dt*3.26)
		s.body.position=s.at+U*s.base
		s.strip.material_override=_lime if s.base>=1.97 else _amber
	for tile in breaks:
		var delta:Vector3=pos-tile.at
		var on_it:bool=absf(delta.y)<.086 and absf(delta.dot(tile.dir))<=tile.length*.5+.05 and absf(delta.dot(tile.dir.cross(U)))<=tile.w*.5+.13
		if tile.time<0.:
			if not (on_it and player.is_on_floor()): continue
			tile.time=0.
		tile.time+=dt
		var age:float=tile.time-tile.ttl
		if age<0.:
			var n:=minf(1.,tile.time/tile.ttl)
			if on_it: warning=n
			for j in tile.lamps.size():
				if j<ceili(n*8.)*2: tile.lamps[j].material_override=_ember
			if not reduced:
				tile.skin.position.y=-.025*absf(sin(n*31.))*n
		else:
			if not tile.gone:
				tile.gone=true
				tile.body.collision_layer=0
			if age>=1.12:
				tile.skin.hide()
			else:
				tile.skin.position.y=-13.*age*age
				if not reduced: tile.skin.rotation.x=-age*.63
	if reduced: return
	for rotor in rotors:
		var amount:float=_clock*rotor.speed+rotor.offset
		if rotor.arc>0.: amount=sin(amount)*float(rotor.arc)
		rotor.node.basis=rotor.orientation*Basis(Vector3.BACK,amount)

func rotor(at:Vector3, orientation:Basis, speed:float, arc:=0., offset:=0.) -> Node3D:
	var pivot:=Node3D.new()
	pivot.transform=Transform3D(orientation,at)
	add_child(pivot)
	rotors.append({"node":pivot,"orientation":orientation,"speed":speed,"arc":arc,"offset":offset})
	return pivot
