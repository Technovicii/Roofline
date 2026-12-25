extends "res://tests/v64_pilot.gd"
const POSES=[
	[[Vector3(71.,20.,-106.7),Vector3(9.,0.,-40.),.048],
	[Vector3(-144.,24.74,146.),Vector3(.617,0.,-1.),-.183]],
	[[Vector3(117.,19.,-116.),Vector3(-.68,0.,-1.),-.16],
	[Vector3(117.,19.,-116.),Vector3(.92,0.,-.58),.01]],
	[[Vector3(-6.,23.6,-149.),Vector3.LEFT,.087],
	[Vector3(-6.,23.6,-149.),Vector3(-.114,0.,1.),-.07]]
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
		game.hud.hide()
		story.ui.hide()
		for j in 2:
			var t=POSES[i][j]
			await ready_at(t[0],t[1])
			p.pitch=t[2]
			await ticks(33)
			check(p.is_on_floor(),"Feet")
			if not opengl:continue
			RenderingServer.force_draw(false,1./60.)
			RenderingServer.force_draw(false,1./60.)
			var im:=root.get_texture().get_image()
			var label:=str(i)+"-"+str(j)
			print("Relief view ",label," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			check(im.save_jpg(OS.get_environment("ROOFLINE_V7_OUT").path_join("ridge-"+label+".jpg"),.97)==OK,"Write screenshot")
		game.hud.show()
		story.ui.show()
	await report("CINEMA_LIT")
