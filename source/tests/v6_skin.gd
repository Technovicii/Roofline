extends SceneTree
## Godot 4.5.1 --headless --path . --fixed-fps 60 --script tests/v6_skin.gd
## Uses a distinct configuration and will not change the user's outfit.
const Runner = preload("res://game/runner.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("_run")
func _check(pass_condition: bool,what: String) -> void:
	checks += 1
	if not pass_condition:
		failures += 1
		printerr("FAIL ",what)
	else:
		print("PASS ",what)
func _frames(n: int) -> void:
	for _i in n: await process_frame
func _tap(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func _click(b: Control) -> void:
	var xy := b.get_global_transform_with_canvas() * (b.size*.5)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = xy
		e.global_position = xy
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
	await _frames(1)

func _mouse(at: Vector2,button: MouseButton,down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = button
	e.pressed = down
	root.push_input(e,true)

func _turn_studio(closet) -> void:
	var origin: Vector2 = closet.canvas.get_global_transform_with_canvas()*Vector2(850.,342.)
	var angle: float = closet._yaw_target
	_mouse(origin,MOUSE_BUTTON_LEFT,true)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(64.,0.)
	motion.position = origin+motion.relative
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	_mouse(motion.position,MOUSE_BUTTON_LEFT,false)
	_check(absf(angle-closet._yaw_target)>.1 and not closet._drag,"drag turns studio model and releases")
	_mouse(origin,MOUSE_BUTTON_WHEEL_UP,true)
	_mouse(origin,MOUSE_BUTTON_WHEEL_UP,false)
	_check(closet._zoom_target < 1.,"wheel zooms preview")
	_tap(KEY_R)
	_check(is_equal_approx(closet._zoom_target,1.) and is_equal_approx(closet._yaw_target,angle),"R restores camera without respawn")

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	game._save_file = "user://skin-qa-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _frames(3)
	var closet = game.wardrobe
	var rider = game.player.visual
	closet.save_path = "user://wear-qa-%d.cfg" % Time.get_ticks_usec()
	var original_selection: int = closet.equipped
	var track: int = game.course_index
	var pivot: Vector3 = game.player.global_position
	_check(closet.equipped in range(4) and rider.worn_skin == Runner.SUITS[original_selection],"restored equipped skin or safe default")
	_tap(KEY_F7)
	await _frames(2)
	_check(closet.active and game.phase == "menu" and not game.hud.visible and paused,"F7 opens exclusive studio")
	_turn_studio(closet)
	_tap(KEY_RIGHT)
	_tap(KEY_F9)
	_tap(KEY_F5)
	_tap(KEY_TAB)
	_tap(KEY_B)
	_tap(KEY_F10)
	_check(closet.active and game.phase=="menu" and game.course_index==track and closet.selection == (original_selection+1)%4,"modal navigation blocks underlying shortcuts")
	_tap(KEY_4)
	_check(closet.view==3 and not closet.running,"wrist inspection preset")
	_tap(KEY_SPACE)
	_check(closet.running and closet.view==0,"run preview resets close-up")
	_tap(KEY_ESCAPE)
	_check(not closet.active and game.hud.visible and rider.skin_id==Runner.SUITS[original_selection],"Esc cancels and restores")
	_check(not FileAccess.file_exists(closet.save_path),"no save on cancel")
	await _click(game.hud.wardrobe_button)
	_check(closet.active,"pointer opens wardrobe")
	if not closet.active: closet.open()
	await _click(closet._buttons[2])
	_check(closet.selection==2 and closet._preview.worn_skin=="summit","pointer selects model")
	await _click(closet._wear)
	_check(rider.worn_skin=="summit" and not closet.active,"pointer commits outfit")
	var cfg := ConfigFile.new()
	_check(cfg.load(closet.save_path)==OK and cfg.get_value("outfit","skin")=="summit","outfit written to separate local cfg")
	var other := preload("res://game/v6_wardrobe.gd").new()
	other.save_path = closet.save_path
	other.setup(game)
	_check(other.equipped==2,"fresh wardrobe reads selection")
	other.free()
	var bogus := ConfigFile.new()
	bogus.set_value("outfit","skin","not-a-costume")
	bogus.save(closet.save_path)
	other = preload("res://game/v6_wardrobe.gd").new()
	other.save_path = closet.save_path
	other.setup(game)
	_check(other.equipped==0 and rider.worn_skin=="ferry","unknown stored costume uses safe default")
	other.free()
	# Changing the rider directly does not change the active closet's index.
	cfg.save(closet.save_path)
	rider.set_skin("summit")
	var hinge = rider.elbows[0]
	var original: Array = rider._garments.duplicate()
	var vis := {}
	for id in ["ferry","foundry","summit","kite","school"]:
		if id == "school": rider.set_memory_skin(true)
		else: rider.set_skin(id)
		await _frames(2)
		_check(rider.worn_skin == id and rider._garments == original and hinge==rider.elbows[0],id+" retains contacts and interpolation leaves")
		var scene := (Runner.TIDEGLASS if id=="kite" else load("res://assets/v6/skins/"+id+".glb") as PackedScene)
		var mannequin := scene.instantiate()
		var pieces := mannequin.find_children("*","MeshInstance3D",true,false)
		var proper: bool = pieces.size()==17 and rider._fitted.size()==17
		var total := 0
		for q in pieces:
			var skin: MeshInstance3D = rider.find_child(q.name,true,false).get_node("Garment")
			var source_indices := 0
			for j in q.mesh.get_surface_count():
				source_indices += q.mesh.surface_get_array_index_len(j)
			total += floori(source_indices/3.)
			proper = proper and skin.mesh == rider._fitted[q.name] and skin.mesh.get_surface_count()==1 and skin.mesh.surface_get_array_index_len(0)==source_indices
		mannequin.free()
		_check(proper and total>15000,id+" GLB index count bound in 17 surfaces: "+str(total))
		vis[total] = true
	_check(vis.size()==5,"distinct geometry, not palette swaps")
	_check(rider.set_memory_skin(false) and rider.worn_skin=="kite","memory restores last selected outfit")
	_check(not rider.set_skin("invalid") and rider.worn_skin=="kite","unknown ID cannot load resources")
	_check(game.player.global_position.is_equal_approx(pivot),"preview never moved the player")
	for size in [Vector2i(1024,768),Vector2i(1680,720)]:
		root.size = size
		await _frames(1)
		_tap(KEY_F7)
		await _frames(2)
		var bb: Rect2 = closet.canvas.get_global_rect()
		var port := root.get_visible_rect()
		_check(bb.position.x>=-.01 and bb.position.y>=-.01 and bb.end.x<=port.end.x+.1 and bb.end.y<=port.end.y+.1,"studio fits "+str(size))
		await _click(closet._buttons[1])
		_check(closet.selection==1 and closet._preview.worn_skin=="foundry","mouse selection at "+str(size))
		_tap(KEY_ESCAPE)
		_check(not closet.active and closet._portrait.render_target_update_mode==SubViewport.UPDATE_DISABLED,"preview GPU sleeps on close")
	root.size=Vector2i(1280,720)
	await _frames(1)
	_tap(KEY_F7)
	closet._select(0)
	_tap(KEY_ENTER)
	_check(rider.skin_id=="ferry" and not closet.active,"Enter commits to live body")
	_tap(KEY_F9)
	await _frames(2)
	_tap(KEY_ENTER)
	await _frames(8)
	_check(game.phase=="play" and game.player._skins.size()==17,"chase uses 17 body proxies")
	_tap(KEY_V)
	await _frames(3)
	_check(game.player._skins.size()==4 and not game.player.avatar_pivot.visible,"first person hides body and shows four arm proxies")
	for id in Runner.SUITS:
		rider.set_skin(id)
		var match_ok := true
		for i in 2:
			match_ok = match_ok and rider._forearms[i].get_node("ViewGarment").mesh == rider._fitted[rider.elbows[i].name]
			match_ok = match_ok and rider._gloves[i].get_node("ViewGarment").mesh == rider._fitted[rider.wrists[i].name]
		_check(match_ok,id+" first person and body match")
	_tap(KEY_V)
	await _frames(3)
	_check(game.player._skins.size()==17 and game.player.avatar_pivot.visible,"third person restored")
	print("SKINS ",checks-failures,"/",checks)
	quit(1 if failures>0 else 0)
