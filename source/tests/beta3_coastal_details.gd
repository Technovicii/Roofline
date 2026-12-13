extends SceneTree
const Stage = preload("res://game/campaign/drydock.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var island:=Node3D.new()
	root.add_child(island)
	var data:Dictionary = Stage.build(island)
	var cranes:=island.find_children("BlenderHarborHoist*","MeshInstance3D",true,false)
	var ok: bool =not cranes.is_empty() and data.gates.size()==14
	for crane: Node3D in cranes:
		var access:=INF
		for i in range(1,data.route.size()):
			var at:=crane.global_position * Vector3(1,0,1)
			access=minf(access,at.distance_to(Geometry3D.get_closest_point_to_segment(at,
				data.route[i-1]*Vector3(1,0,1),data.route[i]*Vector3(1,0,1))))
		ok = ok and access>=11.0 and crane.get_child_count()==0 and crane.get("mesh")!=null
		print("Blender mesh outside chapter route: ", snappedf(access,.01)," m")
	print("COASTAL ART ",cranes.size()," port cranes; ",data.gates.size()," existing gates")
	quit(0 if ok else 1)
