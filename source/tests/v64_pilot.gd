extends SceneTree
## Integration fixtures. Select a settled checkpoint only at the start of a
## scenario, then drive the live capsule through the game's real controls.
const Keys = preload("res://game/keybindings.gd")
var errors := 0
var checks := 0
var game
var p
var story
var opengl := false
var args := OS.get_cmdline_user_args()
var record: Array[String] = []

func ticks(n: int) -> void:
	for i in n: await physics_frame

func key(code: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code)
	key(code,false)
	await ticks(5)

func release() -> void:
	for k in Keys.DEFAULTS: key(k,false)

func check(ok: bool,label: String) -> bool:
	checks += 1
	if not ok: errors += 1
	print("PASS " if ok else "FAIL ",label," @ ",p.position," ",p.state," ",story.flow)
	return ok

func launch_game() -> void:
	opengl = DisplayServer.get_name()!="headless"
	if opengl: RenderingServer.render_loop_enabled = false
	game = load("res://main.tscn").instantiate()
	game.set("_save_file","user://v64-pilot-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await ticks(9)
	story = game.story
	p = game.player
	p.action_performed.connect(func(event):record.append(event))
	await tap(KEY_F5)
	check(story.flow=="shelf","F5 opens the shelf")
	p.set_comfort({"toggle_sprint":false})

func visit(index: int) -> bool:
	release()
	story.travel(index)
	for _i in 500:
		if story.flow!="loading":break
		await process_frame
	await ticks(24)
	if story.flow=="dialog":await tap(KEY_ESCAPE)
	return check(story.flow=="play" and story.current==index and p.glide.enabled and is_instance_valid(story.stage),"district %d ready"%index)

func ready_at(at: Vector3,dir: Vector3) -> void:
	release()
	p.respawn(at+Vector3.UP*.075,dir)
	await ticks(17)
	record.clear()

func turn(goal: float, max_degrees := 6.) -> bool:
	var delta := clampf(angle_difference(p.yaw,goal),-deg_to_rad(max_degrees),deg_to_rad(max_degrees))
	if absf(delta)<.001:return true
	if opengl:
		var ev := InputEventMouseMotion.new()
		ev.screen_relative = Vector2(-delta/p.sensitivity,0.)
		ev.relative = ev.screen_relative
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	else:
		# Headless display has no captured pointer. Apply the same angular
		# delta to yaw only; movement still comes from bound keys.
		p.yaw = wrapf(p.yaw+delta,-PI,PI)
		p.aim.rotation.y = p.yaw
	return false

func photo(id: String) -> void:
	if not opengl or not "photos" in args:return
	RenderingServer.force_draw(false,1./60.)
	var frame := root.get_texture().get_image()
	if frame!=null: frame.save_jpg("user://v64-%s.jpg"%id,.97)

func saved_result(field: String, expected: int) -> bool:
	# Reload using the actual deserializer without changing this character's state.
	var f := ConfigFile.new()
	if story.path.is_empty() or f.load(story.path)!=OK: return false
	var fresh := preload("res://game/openstory/harbor_trials.gd").new()
	fresh.load_state(f)
	if field=="flight":return fresh.record_cm == expected and expected>0
	return fresh.street.rooftop_ms == expected and expected>0

func report(id: String) -> void:
	release()
	# When the X11 integration tests suspended drawing, allow one real
	# menu frame to retire district render resources before freeing the app.
	# This is test-only; there is no delay in the player's exit path.
	if opengl and not RenderingServer.render_loop_enabled:
		game.call("_show_menu")
		await ticks(6)
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
	print("V64_",id," ",checks-errors,"/",checks)
	game.queue_free()
	await ticks(6)
	if opengl: RenderingServer.render_loop_enabled = true
	await create_timer(.52).timeout
	quit(1 if errors else 0)
