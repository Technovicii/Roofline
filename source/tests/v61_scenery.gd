extends SceneTree
## Noninteractive contract: seven imported Blender vistas, stable lighting,
## preserved route markers, low-budget rendering, and reduced-motion updates.
## This deliberately does not replace a keyboard traversal.
const LOOK = preload("res://game/windstory/look.gd")
const ATMOS = preload("res://game/visual_atmosphere.gd")
const CASES := [
	["oldtown",0,0,"Drift_Courier"],
	["silverline",3,2,"Free_Turbine"],
	["glasssea",8,3,"Moon_Fragments"],
	["observatory",10,3,"Peak_Gondola"],
	["relay",7,4,"Relay_Array"],
	["shipyard",11,7,"Lighthouse_Glint"],
	["northbank",9,9,"Signal_Wheel"]
]
var checks:=0
var failures:=0

func _initialize(): _run.call_deferred()
func _ok(ok: bool, name: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",name)

func _snapshot(place: Node3D) -> Dictionary:
	var found:={}
	for child: Node3D in place.find_children("*","Node3D",true,false):
		if str(child.name).begins_with("COL_"):
			found[child.get_instance_id()]=child.global_transform
	return found

func _run() -> void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var sky=ATMOS.install(scene)
	for sample in CASES:
		var key:=str(sample[0])
		var art:=load("res://assets/v6/districts/%s.glb"%key) as PackedScene
		var place:=art.instantiate() as Node3D
		scene.add_child(place)
		sky.set_chapter_profile(sample[1])
		var before:=_snapshot(place)
		LOOK.apply(sky,sample[2],key)
		LOOK.dress(place,key,sample[2],sky)
		var keeper=place.get_node_or_null("LongExposure")
		_ok(keeper!=null,key+" has authored scenery")
		if keeper==null:
			place.free()
			continue
		_ok(not before.is_empty() and before==_snapshot(place),key+" no changes to collision markers")
		_ok(keeper.find_children("*","CollisionObject3D",true,false).is_empty(),key+" no extra collision bodies")
		_ok(keeper.find_children("*","CollisionShape3D",true,false).is_empty(),key+" no extra collision shapes")
		_ok(keeper.find_child(str(sample[3])+"*",true,false)!=null,key+" signature landmark")
		var stable:={}
		for prop: Node in place.get_children():
			if prop is MeshInstance3D: stable[prop.get_instance_id()]=prop.transform
		LOOK.dress(place,key,sample[2],sky)
		_ok(keeper.get_child_count()==1 and place.get_node("LongExposure")==keeper,key+" one mounted collection")
		var unchanged:=true
		for prop: Node in place.get_children():
			if prop is MeshInstance3D and stable.get(prop.get_instance_id())!=prop.transform: unchanged=false
		_ok(unchanged,key+" no drift on repeat visits")
		var unlit:=true
		var rigs:=keeper.find_children("*","MeshInstance3D",true,false) as Array
		for prop in rigs:
			if prop.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: unlit=false
		_ok(unlit and rigs.size()>3,key+" no new CSM casters")
		var t:float=keeper.elapsed
		keeper._process(.08)
		_ok(keeper.elapsed>t,key+" advances at normal quality")
		sky.set_reduced_motion(true)
		t=keeper.elapsed
		keeper._process(.08)
		_ok(t==keeper.elapsed,key+" quiet mode freezes motion")
		sky.set_reduced_motion(false)
		sky.set_low_spec(true)
		LOOK.apply(sky,sample[2],key)
		keeper._process(.08)
		_ok(t==keeper.elapsed,key+" economy mode freezes animation")
		_ok(keeper.clouds.all(func(m):return not m.visible),key+" no economy weather overdraw")
		sky.set_low_spec(false)
		LOOK.apply(sky,sample[2],key)
		keeper._process(.08)
		_ok(keeper.elapsed>t and keeper.clouds.all(func(m):return m.visible),key+" restored motion and mist")
		_ok(before==_snapshot(place),key+" marker transforms survived quality changes")
		print("SCENERY ",key," batches=",rigs.size()," markers=",before.size())
		place.free()
	scene.free()
	await process_frame
	print("V61_SCENERY ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
