extends RefCounted
## Mechanical rotation and the hanging trolley avoid gameplay collision.
class Rotor extends Node3D:
	var rate := 0.48
	func _process(dt:float)->void:
		rotate_object_local(Vector3.FORWARD,rate*dt)

class Trolley extends Node3D:
	var a:Vector3
	var b:Vector3
	var t := 0.0
	func _process(dt:float)->void:
		t += dt
		position=a.lerp(b,.5-.485*cos(t*.158+1.32))
		rotation.z = .032*sin(t*1.38)

static func fluid(k,center:Vector3,size:Vector3,fall:bool=false,river:bool=false) -> void:
	var key := "cascade" if fall else "water"
	if not k.mats.has(key):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://game/campaign/rift_flow.gdshader")
		m.set_shader_parameter("cascade",fall)
		m.set_shader_parameter("canyon",river)
		k.mats[key]=m
	k.box(center,size,key,false,Basis.IDENTITY,false)

static func fan(k,center:Vector3,direction:Vector3,radius:float,bearing:float) -> void:
	var up:=Vector3.UP
	var right:=direction.cross(up)
	k.pipe(center+direction*.17,center+direction*.55,radius*2.01,"ink",24)
	k.ring(center,right,up,radius*1.02,.36,"steel",36)
	k.ring(center-direction*.05,right,up,radius*.88,.066,"lamp",38)
	for i in 9:
		var x:=i*TAU/9
		var dest:=center+(right*sin(x)+up*cos(x))*radius
		k.pipe(dest-direction*.25,dest+direction*.23,.17,"rust",8,false)
	var rotor := Rotor.new()
	rotor.rate=bearing
	rotor.transform=Transform3D(Basis.looking_at(direction,Vector3.UP),center)
	k.stage.add_child(rotor)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=k.models.box
	batch.instance_count=12
	for i in 12:
		var tilt:=TAU*i/12
		var offset:=Basis(Vector3.BACK,tilt)
		var spin:=offset*Basis(Vector3.BACK,.24)*Basis(Vector3.UP,.27)
		batch.set_instance_transform(i,Transform3D(spin*Basis.from_scale(Vector3(.21*radius,.58*radius,.075)),offset*Vector3(0,.49*radius,.09)))
	var rotor_blades:=MultiMeshInstance3D.new()
	rotor_blades.multimesh=batch
	rotor_blades.material_override=k.mats.bare
	rotor_blades.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(rotor_blades)
	k.pipe(center-direction*.47,center+direction*.10,radius*.54,"rust",16)
	k.pipe(center-direction*.64,center-direction*.42,radius*.29,"dark",16)
	for i in 8:
		var t:=TAU*i/8
		var outer:=right*cos(t)+up*sin(t)
		k.pipe(center+outer*radius*.25-direction*.43,center+outer*radius-direction*.43,.056,"dark",8,false)
