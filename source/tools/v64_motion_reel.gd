extends "res://tests/v64_pilot.gd"
## Developer motion review: production inputs at 60Hz and the actual
## frame_post_draw at fixed 30Hz capture. Not a realtime performance probe.
const RUNS = [
	[Vector3(71.,20.,-106.7),Vector3(80.,13.6,-146.),10,.046],
	[Vector3(117.,19.,-116.),Vector3(117.,14.2,-151.),9,.056],
	[Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),12,.008],
]
var output := ""
func _initialize(): run.call_deferred()

func scene(i:int)->void:
	var route: Array = RUNS[i]
	var path:=output.path_join(str(i))
	DirAccess.make_dir_recursive_absolute(path)
	await ready_at(route[0],route[1]-route[0])
	p.pitch=route[3]
	await ticks(13)
	var hud_was_visible: bool = game.hud.visible
	var story_was_visible: bool = story.ui.visible
	game.hud.hide()
	story.ui.hide()
	var air:=false
	var wings:=false
	var landed:=false
	var brake:=false
	var floor_at:=Vector3.ZERO
	var previous:Vector3=p.position
	var largest_step:=0.
	RenderingServer.render_loop_enabled=true
	await RenderingServer.frame_post_draw
	key(KEY_SHIFT)
	key(KEY_W)
	for n in 129:
		if n==route[2]: key(KEY_SPACE)
		if i==2 and not brake and p.position.z<=-177.:
			key(KEY_W,false)
			key(KEY_S)
			brake=true
		await RenderingServer.frame_post_draw
		var reached:Vector3=p.position
		var on_floor:bool=p.is_on_floor()
		air=air or not on_floor
		wings=wings or p.glide.active
		largest_step=maxf(largest_step,previous.distance_to(reached))
		previous=reached
		if air and on_floor and not landed and n>route[2]+4:
			landed=true
			floor_at=reached
			key(KEY_SPACE,false)
			key(KEY_S,false)
			key(KEY_SHIFT,false)
			key(KEY_W,false)
		var im:=root.get_texture().get_image()
		if im.is_empty() or im.save_jpg(path.path_join("%05d.jpg"%n),.91)!=OK:
			check(false,"rendered JPEG "+str([i,n]))
			break
	release()
	RenderingServer.render_loop_enabled=false
	game.hud.visible=hud_was_visible
	story.ui.visible=story_was_visible
	var target:Vector3=route[1]
	check(wings and air and landed and absf(floor_at.y-target.y)<.32 and floor_at.distance_to(target)<6. and largest_step<1.30,"actual flight and landing "+str(i))
	print("REEL_TAKE ",i," landed=",landed," at=",floor_at," last=",p.position," biggest logical step=",largest_step)
	await ticks(9)

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=OS.get_environment("ROOFLINE_REEL_DIR")
	if output.is_empty():
		quit(2)
		return
	await launch_game()
	game.settings.options.quality=2
	game.settings.options.reduced_motion=false
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	for i in RUNS.size():
		if not await visit(i):continue
		await scene(i)
	await report("MOTION_REEL")
