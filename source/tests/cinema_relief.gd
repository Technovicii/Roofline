extends "res://tests/v64_pilot.gd"
## Real-world district survey from the original third-person camera.
const STARTS := [
	[Vector3(71.,20.,-106.7),Vector3(80.,13.6,-146.),.046],
	[Vector3(117.,19.,-116.),Vector3(117.,14.2,-151.),.056],
	[Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),.008],
]
func _initialize()->void:run.call_deferred()
func run()->void:
	await launch_game()
	game.settings.options.quality=2
	game.settings.options.reduced_motion=false
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	for i in 3:
		if not OS.get_environment("DISTRICT").is_empty() and OS.get_environment("DISTRICT")!=str(i):continue
		if not await visit(i):continue
		var start:=STARTS[i] as Array
		var directions:=[start[1]-start[0],Vector3.LEFT,Vector3.RIGHT,Vector3.BACK]
		if OS.get_environment("CINEMA_ALL")!="1":
			directions.resize(1)
		for j in directions.size():
			await ready_at(start[0],directions[j])
			p.pitch=start[2] if j==0 else .087
			await ticks(12)
			check(p.is_on_floor(),"At rest on playable surface")
			if not opengl:continue
			RenderingServer.force_draw(false,1./60.)
			RenderingServer.force_draw(false,1./60.)
			var im:=root.get_texture().get_image()
			var label:=str(i)+"-"+str(j)
			print("Relief view ",label," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			check(im.save_jpg(OS.get_environment("ROOFLINE_V7_OUT").path_join("ridge-"+label+".jpg"),.97)==OK,"Write screenshot")
	await report("CINEMA_RELIEF")
