extends SceneTree
## Headless structural tests. Optional GL run verifies GPU instance bounds too.
const City:=preload("res://game/city.gd")
const Shop:=preload("res://game/v7_works/catalogue.gd")
const Rivets:=preload("res://game/v7_works/rivets.gd")
const Roof:=preload("res://game/escape/roof.gd")
const Route:=preload("res://game/escape/route.gd")
const Book:=preload("res://game/campaign/chronicle.gd")
var errs:=0
var checks:=0
var native:=false

func _initialize() -> void:
	_test.call_deferred()

func _check(ok:bool,msg:String) -> void:
	checks+=1
	if not ok:
		errs+=1
		if errs<15: printerr("FAIL ",msg)

func _all_shapes(parent:Node3D) -> Array:
	var result:Array=[]
	for shape:CollisionShape3D in parent.find_children("*","CollisionShape3D",true,false):
		var body:=shape.get_parent() as CollisionObject3D
		var item:=[shape.get_instance_id(),shape.transform,shape.global_transform,shape.disabled,shape.shape,body.collision_layer,body.collision_mask]
		if shape.shape is BoxShape3D: item.append(shape.shape.size)
		result.append(item)
	return result

func _catalogue() -> void:
	Shop.load_plates()
	var tris:=0
	var max_signal:=0.
	var min_metal:=10.
	var min_occ:=1.
	var max_occ:=0.
	_check(Shop.meshes.size()>=20,"GLB count")
	for key in Shop.meshes:
		var mesh:Mesh=Shop.meshes[key]
		_check(mesh.get_surface_count()==1 and mesh.get_aabb().has_volume(),str(key))
		var arrays:=mesh.surface_get_arrays(0)
		var n:int=arrays[Mesh.ARRAY_VERTEX].size()
		for field in [Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_NORMAL]:
			_check(arrays[field]!=null and arrays[field].size()==n,"paint/normal/UV "+str(key))
		_check(arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_TANGENT].size()==4*n,"tangent "+str(key))
		for c:Color in arrays[Mesh.ARRAY_COLOR]:
			min_occ=minf(min_occ,c.a)
			max_occ=maxf(max_occ,c.a)
		if arrays[Mesh.ARRAY_TEX_UV2]!=null:
			for pair:Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
				max_signal=maxf(max_signal,pair.y)
				min_metal=minf(min_metal,pair.y)
		tris+=arrays[Mesh.ARRAY_INDEX].size()/3
	_check(max_signal>2.30 and min_metal>=0. and min_metal<.05,"finish ranges")
	_check(min_occ>=.47 and min_occ<.52 and max_occ>.99,"BVH occlusion")
	print("BRAZEN_CONTACT ",min_occ," .. ",max_occ)
	print("BRAZEN_LIBRARY meshes=",Shop.meshes.size()," tris=",tris," finish=",min_metal," .. ",max_signal)

func _relay() -> void:
	var total:=0
	for i in Book.BOOK.size():
		var stage:=Node3D.new()
		root.add_child(stage)
		var src=load("res://game/campaign/%s.gd"%Book.BOOK[i].id)
		var data:Dictionary=src.build(stage)
		var before:=_all_shapes(stage)
		var copy:=data.duplicate(true)
		var unit:=Rivets.new()
		unit.chapter(stage,i)
		total+=before.size()
		_check(_all_shapes(stage)==before,"shape identity chapter %d"%(i+1))
		_check(copy==data,"route identity chapter %d"%(i+1))
		_check(not unit.counts.is_empty(),"trim registration chapter %d"%(i+1))
		unit.set_low_spec(true)
		_check(not unit._trim.visible,"chapter economy")
		unit.set_low_spec(false)
		_check(unit._trim.visible,"chapter normal")
		print("RELAY ",i+1," ",unit.counts," preserved=",before.size())
		stage.free()
	print("RELAY_SHAPES ",total)

func _escape(city:Node3D) -> void:
	var roof:=Roof.new()
	roof.init(Roof.materials(city),BoxMesh.new())
	root.add_child(roof)
	var nodes:=roof.get_child_count()
	var peak:=[0,0,0,0]
	var clearance:=100.
	var lanes:=0
	var skin:=roof.cutwater.press
	var patterns:={}
	for seed_n in [387602,720391,284419,966040]:
		for mode in [false,true]:
			for n in range(128):
				var plan:=Route.make(seed_n,n,mode)
				var copy:=plan.duplicate(true)
				patterns[plan.kind]=true
				roof.fill(plan,0.,seed_n)
				lanes+=1
				for field in ["floors","hurdles","events","zone","kind","a","b"]:
					_check(copy[field]==plan[field],"plan identity "+field)
				var expected:=0
				for f:Vector4 in plan.floors:
					if f.w>=5. and f.z-f.y>=2.3: expected+=2 if f.z-f.y>=16. else 1
				_check(skin.racks[1].multimesh.visible_instance_count==expected,"deck repeats")
				_check(skin.racks[0].multimesh.visible_instance_count==4,"building returns")
				for i in skin.racks.size():
					var mm:=skin.racks[i].multimesh
					peak[i]=maxi(peak[i],mm.visible_instance_count)
					_check(mm.visible_instance_count<=mm.instance_count,"pool budget")
					if native:
						for j in mm.visible_instance_count:
							var box:=mm.get_instance_transform(j)*mm.mesh.get_aabb()
							_check(mm.custom_aabb.grow(.03).encloses(box),"bounds %d:%d %s"%[i,j,box])
							if i in [0,3]:
								var gap:=minf(absf(box.position.x),absf(box.end.x))
								clearance=minf(clearance,gap)
								_check(gap>12.25,"wall gap: %.3f"%gap)
							if i==1:
								var covered:=false
								for f:Vector4 in plan.floors:
									if box.position.x>=f.x-f.w*.5 and box.end.x<=f.x+f.w*.5 and box.position.z>=-f.z and box.end.z<=-f.y:
										covered=true
								_check(covered and box.end.y<.008,"flush plate over real floor")
	_check(nodes==roof.get_child_count(),"no new children")
	roof.detail(city,true)
	for rack in skin.racks: _check(not rack.visible,"escape trim off")
	roof.detail(city,false)
	for rack in skin.racks: _check(rack.visible,"escape trim on")
	print("BRAZEN_STREAM slots=",lanes," types=",patterns.size()," peak=",peak," used=",nodes," -> ",roof.get_child_count()," clearance=",clearance if native else "GL only")
	roof.free()

func _test() -> void:
	native=DisplayServer.get_name()!="headless"
	_catalogue()
	var city:=City.new()
	root.add_child(city)
	city.build()
	var work:=city._press
	_check(city.find_children("*","CollisionShape3D",true,false).size()==7233,"city colliders")
	_check(work.find_children("*","CollisionShape3D",true,false).is_empty(),"zero collision additions")
	_check(work.counts.Arches+work.counts.Louvres==441*4,"all facades")
	_check(work.counts.Coping==441*8 and work.counts.Drain==441*4,"all corners")
	city.set_low_spec(true)
	_check(not work._trim.visible and work._core.visible,"city economy")
	city.set_low_spec(false)
	_check(work._trim.visible and work._core.visible,"city normal")
	print("BRAZEN_CITY ",work.counts," batches=",work._trim.get_child_count(),"+",work._core.get_child_count())
	_escape(city)
	city.free()
	_relay()
	print("BRAZEN_TESTS ",checks," failures=",errs)
	quit(1 if errs else 0)
