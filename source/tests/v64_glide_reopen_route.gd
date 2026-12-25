extends "res://tests/v64_diner_flight.gd"
## Save an actual F4 profile, reload, F5 into the live station; hold a blade
## off for two physics steps in the vent. No transform or velocity overrides.
const REMAP := {KEY_W:KEY_I,KEY_S:KEY_K,KEY_SPACE:KEY_J,KEY_C:KEY_L,KEY_SHIFT:KEY_Z}
var trained := false
var caught := false

func key(code: Key, down := true) -> void:
	super.key(REMAP.get(code,code) if trained else code,down)

func click(page, at: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = page._panel.get_global_transform_with_canvas()*at
		root.push_input(e,true)

func change() -> void:
	var page = game.settings
	await tap(KEY_F4)
	click(page,page.KEY_TAB_RECT.get_center())
	for src in REMAP.keys():
		click(page,page._key_rect(Keys.DEFAULTS.find(src)).get_center())
		await tap(REMAP[src])
	click(page,page._footer(2).get_center())
	var cfg := ConfigFile.new()
	check(not page.is_open() and cfg.load(page._path)==OK and cfg.get_value("controls","positions",[])==page.keys,"save actual F4 controls")
	Keys.install(Keys.DEFAULTS)
	page._load_options()
	check(Keys.caption("jump")=="J" and Keys.caption("sprint")=="Z" and Keys.caption("crouch",1)=="L" and Keys.caption("forward")=="I" and Keys.caption("back")=="K","physical controls restored from disk")
	trained = true

func twitch() -> void:
	for i in 480:
		if p.position.z< -160.85 and p.glide.lifting:
			var start: Vector3 = p.position
			var before: float = p.velocity.y
			key(KEY_SPACE,false)
			await ticks(2)
			check(not p.glide.active and p.velocity.y<before,"manual pack removes lift at once")
			key(KEY_SPACE)
			await physics_frame
			caught = p.glide.active and p.glide.lifting
			print("WIND ",start," at ",before," - ",p.position," ",p.velocity)
			check(caught and p.velocity.y<=before+.05 and p.velocity.y>0.,"immediate recovery without extra lift")
			return
		await physics_frame

func interrupted() -> void:
	await ready_at(PLATFORM,Vector3.FORWARD)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z< -125.5:break
		await physics_frame
	key(KEY_SPACE)
	await ticks(54)
	key(KEY_S)
	await ticks(12)
	check(p.glide.braking and p.glide._trim_hold>.09,"sustained braking turn before loss of focus")
	var before: Vector3 = p.position
	var score: float = p.glide.distance
	root.focus_exited.emit()
	release()
	await ticks(501)
	check(paused and story.flow=="pause" and p.position.distance_to(before)<.001 and absf(p.glide.distance-score)<.0001,"focus signal pauses the airborne motor for 8 s")
	await tap(KEY_ESCAPE)
	check(not paused and not p.glide.active and p.glide._trim_hold==0. and p._wing_slide==0. and p.velocity.y<0.,"resume honors released bindings, no queued turn")
	key(KEY_SPACE)
	await ticks(4)
	check(p.glide.active and not p.glide.braking and record.count("开翼")==1,"actual bound key reopens this descent")
	release()
	await tap(KEY_R)
	check(not p.glide.active and not p.glide.measuring,"normal recovery clears the interrupted attempt")

func run() -> void:
	await launch_game()
	await tap(KEY_ESCAPE)
	await change()
	await tap(KEY_F5)
	if await visit(2):
		await interrupted()
		var order = story.stage.get_node_or_null("NightMeal")
		if check(is_instance_valid(order) and order.pilot==p,"public handoff follows actual pilot"):
			twitch()
			await through(order)
			check(caught and record.count("借风")==1,"one hot vent after brief manual fold")
	await report("GLIDE_REOPEN_ROUTE")
