extends "res://tests/v64_vista_film.gd"
## Paired visual hold in the real first-person camera after normal F5 + V
## + walking input; no forced camera pose or HUD changes in the comparison.
func pair(i:int) -> void:
	await ready_at(LOC[i][0],LOC[i][1])
	# Adjust view only during wait before changing view; the real camera
	# will subsequently follow actual V and forward controls.
	p.pitch=LOC[i][2]
	await ticks(9)
	await tap(KEY_V)
	check(p.is_first_person() and p.camera.current, "actual V enters first person "+str(i))
	key(KEY_W)
	await ticks(12)
	key(KEY_W,false)
	check(p.velocity.length()>1. and p.is_on_floor(), "normal walking viewpoint "+str(i))
	var pos:Vector3=p.position
	var pose:Transform3D=p.camera.global_transform
	var lens:float=p.camera.fov
	for on in [false,true,false]:
		v.set_film_enabled(on)
		check(v.is_film_active()==on,"actual film state")
		if folder.is_empty(): continue
		var suffix:="on" if on else ("off" if not FileAccess.file_exists(folder.path_join("%d-off.png"%i)) else "restore")
		RenderingServer.force_draw(false, 1./60.)
		RenderingServer.force_draw(false, 1./60.)
		var im:=root.get_texture().get_image()
		check(not im.is_empty() and im.save_png(folder.path_join("%d-%s.png"%[i,suffix]))==OK,"real still with HUD")
	check(p.position==pos and p.camera.global_transform==pose and is_equal_approx(p.camera.fov,lens),
		"film never repositions first-person camera")
	if not v.is_film_active():v.set_film_enabled(true)
	await tap(KEY_V)
	check(not p.is_first_person(), "actual return to normal follow camera")

func run():
	await launch_game()
	if opengl:
		folder=OS.get_environment("FIRST_PERSON_SHOTS")
		if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	owner=game.world
	await profile(2,false)
	for i in 3:
		if not await visit(i):continue
		v=story.stage.vista
		await pair(i)
	await report("FIRSTPERSON_FILM_READ")
