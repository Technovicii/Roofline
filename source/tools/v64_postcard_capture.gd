extends "res://tests/v64_pilot.gd"
## Paint-free postcards: real game stages, ordinary follow camera and pose.
## Omit UI only for these screenshots. Does not install or edit assets.
const ROOMS := [
	[Vector3(71.,20.,-106.7),Vector3(.49,0.,-1.),.055],
	[Vector3(117.,19.,-116.),Vector3(-.68,0.,-1.),-.16],
	[Vector3(-69.83,0.,101.5),Vector3.LEFT,-.017],
]
const FLIGHTS := [
	[Vector3(71.,20.,-106.7),Vector3(80.,13.6,-146.),19,.046],
	[Vector3(117.,19.,-116.),Vector3(117.,14.2,-151.),18,.056],
	[Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),24,.008]
]
var dest := ""
func _initialize(): run.call_deferred()

func frame(label: String) -> void:
	var to := dest.path_join(label+".png")
	var menu: CanvasLayer = game.hud
	var interface = story.ui
	var old := menu.visible
	var overlay := bool(interface.visible)
	menu.hide()
	interface.hide()
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var im := root.get_texture().get_image()
	check(not im.is_empty() and im.save_png(to)==OK,"raw frame "+label)
	menu.visible = old
	interface.visible = overlay

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Postcards require a real OpenGL image, not a headless image.")
		quit(2)
		return
	dest = OS.get_environment("POSTCARD_SHOTS")
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK:
		printerr("Set POSTCARD_SHOTS to a writable directory.")
		quit(2)
		return
	await launch_game()
	game.settings.options.quality=2
	game.settings.options.reduced_motion=false
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	for i in ROOMS.size():
		if not await visit(i): continue
		check(story.stage.vista.is_film_active(),"fine cinematic look "+str(i))
		var where: Array = ROOMS[i]
		await ready_at(where[0],where[1])
		p.pitch = where[2]
		await ticks(12)
		frame(str(i)+"-street")
		key(KEY_SHIFT)
		key(KEY_W)
		await ticks(12)
		check(p.velocity.length()>2.5,"real running pose")
		frame(str(i)+"-run")
		var flight: Array = FLIGHTS[i]
		await ready_at(flight[0],flight[1]-flight[0])
		p.pitch = flight[3]
		await ticks(18)
		key(KEY_SHIFT)
		key(KEY_W)
		await ticks(flight[2])
		key(KEY_SPACE)
		await ticks(58)
		check(p.glide.active,"real wings "+str(i))
		frame(str(i)+"-flight")
		release()
	await report("POSTCARD")
