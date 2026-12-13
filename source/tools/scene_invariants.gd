extends SceneTree
## Run in V4.1 and V4.2 with identical Godot version and compare the resulting JSON.
## Add --with-demo2 to include chapters 10–12 for Beta compatibility.
## Asset/art-only changes should not affect a single field in this manifest.
const IDS := ["quay","glass","sluice","gorge","summit","station","foundry","harborwind","nightarray"]

func _initialize() -> void:
	call_deferred("_capture")

func _colliders(host: Node) -> Array[String]:
	var records: Array[String] = []
	_collect(host, records)
	records.sort()
	return records

func _collect(n: Node, result: Array[String]) -> void:
	if n is CollisionShape3D and n.shape:
		var body := n.get_parent() as CollisionObject3D
		var s: Shape3D = n.shape
		var data: Array = [s.get_class(), str(n.global_transform), n.disabled]
		if body:
			data.append(body.get_class())
			data.append(body.collision_layer)
			data.append(body.collision_mask)
		for prop in ["size","radius","height","length","points","faces","distance","normal","map_width","map_depth","map_data","slips_on_slope"]:
			if prop in s:
				data.append([prop,str(s.get(prop))])
		result.append(JSON.stringify(data))
	for child in n.get_children():
		_collect(child, result)

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass output filename after --")
		quit(1);return
	var shapes := {}
	var roads := {}
	var city := load("res://game/city.gd").new() as Node3D
	root.add_child(city)
	city.call("build")
	shapes["city"] = _colliders(city)
	roads["city"] = [city.get("spawn_point"), city.get("courses"), city.get("pickups")]
	city.free()
	var ids := IDS.duplicate()
	if "--with-demo2" in args:
		ids.append_array(["solaris","bellforge","stormspire"])
	for id in ids:
		var stage := Node3D.new()
		root.add_child(stage)
		var data: Dictionary = load("res://game/campaign/"+id+".gd").build(stage)
		var gameplay := {}
		for field in ["spawn","look","gates","route","death_y","secrets","gear","par","moves"]:
			if data.has(field): gameplay[field] = data[field]
		roads[id] = gameplay
		shapes[id] = _colliders(stage)
		stage.free()
	var out := FileAccess.open(args[0],FileAccess.WRITE)
	if out == null:
		printerr("Cannot create output ", args[0])
		quit(1);return
	out.store_string(JSON.stringify({"colliders":shapes,"gameplay":roads}, "", true))
	out.close()
	print("Manifest: ", ids.size(), " maps, ", shapes.city.size(), " city colliders")
	quit()
