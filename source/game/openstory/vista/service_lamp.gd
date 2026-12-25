extends RefCounted
## A small amber pool over each verified landing. These have no marker,
## physics or trigger. No fixture if the matching supporting shape is absent.
## Industrial Wall Lamp: Kuutti Siitonen / Poly Haven (CC0), adapted for
## opaque Compatibility rendering. See docs/CINEMA-SERVICE-LAMP.json.
const PATH:="res://assets/cinema/service_lamp/IndustrialWallLamp.gltf"
# Wall mount (rear centre), target on the actual deck, useful reach in metres.
const LOCATIONS:=[
	[],
	[[Vector3(-61.4833,4.785,-108.440),Vector3(-62.12,3.10,-109.36),3.19],
	 [Vector3(-57.7100,6.981,-108.440),Vector3(-58.04,5.33,-109.41),3.14]],
	[[Vector3(30.874,3.58,-42.106),Vector3(31.59,1.30,-42.80),3.92],
	 [Vector3(34.874,5.76,-42.106),Vector3(34.78,3.18,-42.86),4.10]]
]
static func _bearing(stage:Node3D,area:int,slot:int,target:Vector3)->bool:
	# The harbor and the station install independent named supports.
	var shape:CollisionShape3D
	if area==1:
		shape=stage.get_node_or_null("HarborFreightWall/Girder%d"%(slot+1)) as CollisionShape3D
	else:
		var solid:=stage.get_node_or_null("DistrictCollision")
		if not solid:return false
		var key:String=["RainCabinet","RunnerBeam"][slot]
		for n in solid.get_children():
			if n is CollisionShape3D and n.get_meta(&"cinema_station_bearing","")==key:
				shape=n
				break
	if not shape or shape.disabled or not shape.shape is BoxShape3D:return false
	var local:=shape.to_local(stage.to_global(target))
	var half:Vector3=shape.shape.size*.5
	return absf(local.x)<half.x-.16 and absf(local.z)<half.z-.16 and absf(local.y-half.y)<.014

# Keep the node budget constant even if the very first entry is in
# economy. Mesh slots are empty and unlit until a normal tier is selected.
static func fit(stage:Node3D,parent:Node3D,area:int,economy:bool)->void:
	if area==0:return
	var posts:=parent.get_node_or_null("MaintenanceCages") as Node3D
	if not posts:
		posts=Node3D.new()
		posts.name="MaintenanceCages"
		parent.add_child(posts)
		_install(stage,posts,area)
	if posts.get_child_count()==0 or economy or posts.has_meta(&"lit"):return
	var file:=load(PATH) as PackedScene
	if not file:return
	var original:=file.instantiate() as Node3D
	if not original:return
	var bracket:=original.find_child("Bracket",true,false) as MeshInstance3D
	if original is MeshInstance3D:bracket=original
	if bracket and bracket.mesh:
		for copy:MeshInstance3D in posts.find_children("Bracket","MeshInstance3D",true,false):
			copy.mesh=bracket.mesh
			for i in bracket.mesh.get_surface_count():
				var material:=bracket.get_surface_override_material(i)
				if material:copy.set_surface_override_material(i,material)
		posts.set_meta(&"lit",true)
		for pool:SpotLight3D in posts.find_children("Pool*","SpotLight3D",true,false):pool.visible=true
	original.free()

static func _install(stage:Node3D,posts:Node3D,area:int)->void:
	for index in LOCATIONS[area].size():
		var at:Array=LOCATIONS[area][index]
		if not _bearing(stage,area,index,at[1]):continue
		var base:=Node3D.new()
		base.name="Cage%d"%(index+1)
		posts.add_child(base)
		base.rotation.y=PI
		base.position=at[0]
		var cage:=MeshInstance3D.new()
		cage.name="Bracket"
		cage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cage.visibility_range_end=46.
		cage.visibility_range_end_margin=6.
		base.add_child(cage)
		var light:=SpotLight3D.new()
		light.visible=false
		light.name="Pool%d"%(index+1)
		posts.add_child(light)
		light.position=at[0]+Vector3(0.,-.031,-.211)
		light.basis=Basis.looking_at(at[1]-light.position,Vector3.UP)
		light.light_color=Color("ffce97") if area==1 else Color("ffd699")
		light.light_energy=1.14 if area==1 else 1.68
		light.light_specular=.37
		light.shadow_enabled=false
		light.spot_range=at[2]
		light.spot_angle=37.
		light.spot_attenuation=.87
		light.distance_fade_enabled=true
		light.distance_fade_begin=17.
		light.distance_fade_length=8.
