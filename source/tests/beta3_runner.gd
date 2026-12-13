extends SceneTree
## Production wardrobe smoke check. Verify actual imported indices, pivot coverage,
## rigs sharing meshes, isolated cloth animation and first-person replacement.
const Runner = preload("res://game/runner.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_suite")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)
	else:
		print("PASS ", what)

func _frames(n: int) -> void:
	for _i in n: await physics_frame

func _tap(k: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func _suite() -> void:
	var game = load("res://main.tscn").instantiate()
	game._save_file = "user://wardrobe-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _frames(2)
	var rider = game.player.visual
	_check(rider.set_skin("kite"),"legacy costume can still be selected in V6")
	_check(game.phase=="menu" and rider.built,"menu built player")
	var mannequin = Runner.TIDEGLASS.instantiate()
	var source = mannequin.find_children("*", "MeshInstance3D", true, false)
	var panels := {}
	var total := 0
	_check(source.size()==17 and Runner._wardrobe.size()==17,"all 17 Blender objects present")
	for limb in source:
		var m: ArrayMesh = Runner._wardrobe[limb.name]
		var indices := 0
		for j in limb.mesh.get_surface_count():
			indices += limb.mesh.surface_get_array_index_len(j)
		var skin = rider.find_child(limb.name,true,false).get_node("Garment")
		var exact: bool = skin.mesh==m and m.get_surface_count()==1 and m.surface_get_array_index_len(0)==indices
		_check(exact and m.resource_name.begins_with("Tideglass_"),str(limb.name)+" bound to editable-model geometry")
		var arr := m.surface_get_arrays(0)
		total += int(indices/3.)
		for uv in arr[Mesh.ARRAY_TEX_UV2]:
			panels[roundi(uv.y)]=true
	mannequin.free()
	print("KITEGLB triangles=",total," panels=",panels.keys())
	_check(total>13000 and total<=17896,"geometry budget and nonempty shells")
	var functional := true
	for k in [2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23]:
		functional = functional and panels.has(k)
	_check(functional,"buttons, grip, pack, visor, foil, strap and watch IDs survived import")
	var echo:=Runner.new()
	root.add_child(echo)
	_check(echo.bag.get_node("Garment").mesh==rider.bag.get_node("Garment").mesh and echo._rig_fabric!=rider._rig_fabric,"replays share geometry but own animation uniforms")
	echo.queue_free()
	_tap(KEY_F9)
	await _frames(2)
	_check(game.escape.active and game.phase=="escape_select","F9 shows runner briefing")
	_tap(KEY_ENTER)
	await _frames(10)
	_check(game.phase=="play" and game.player.avatar_pivot.visible and game.player._skins.size()==17,"playable 17-part runner")
	_tap(KEY_V)
	await _frames(5)
	_check(not game.player.avatar_pivot.visible and game.player._skins.size()==4,"V hides full body and binds four hand parts")
	for skin in game.player._skins:
		_check(skin.mesh.resource_name.begins_with("Tideglass_"),"first-person "+skin.mesh.resource_name)
	_tap(KEY_V)
	await _frames(5)
	_check(game.player.avatar_pivot.visible and game.player._skins.size()==17,"V restores full model")
	print("BETA3_RUNNER ",checks-failures,"/",checks)
	quit(1 if failures>0 else 0)
