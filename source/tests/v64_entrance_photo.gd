extends "res://tests/v64_portrait_path.gd"
# Reference photos taken in the actual scene. No signals or jobs premade.
# Format: name, standing X/Y/Z, look-at X/Y/Z.
# Use -- retake to reproduce just the seven frames bundled in the notebook.
const REFERENCE:=["market-a2","market-b2","harbor-a1","harbor-b2","harbor-c1","station-a3","station-b3"]
const SITES:=[
	[
		["market-a1",Vector3(80,0,-5),Vector3(80,5,-27)],
		["market-a2",Vector3(80,0,-11),Vector3(80,4.2,-26)],
		["market-a3",Vector3(78.45,0,-8.5),Vector3(80,3.45,-23)],
		["market-b1",Vector3(71,20,-106),Vector3(80,17.4,-152)],
		["market-b2",Vector3(73.3,18.65,-102.5),Vector3(73.3,20,-113)],
		["market-b3",Vector3(71,20,-105.23),Vector3(76.1,19.1,-134)],
	],[
		["harbor-a1",Vector3(-132,0,46),Vector3(-132,4.2,65)],
		["harbor-a2",Vector3(-130,0,49.9),Vector3(-132,5,65)],
		["harbor-a3",Vector3(-134,0,44),Vector3(-132,4,63)],
		["harbor-b1",Vector3(117,19,-114),Vector3(117,16,-151)],
		["harbor-b2",Vector3(117.6,19,-113),Vector3(117,18,-151)],
		["harbor-c1",Vector3(117,0,-39),Vector3(117,6,-70)],
		["harbor-c2",Vector3(116,0,-45),Vector3(117,6,-70)],
	],[
		["station-a1",Vector3(-143,0,6),Vector3(-143,4,-13)],
		["station-a2",Vector3(-140.4,0,10),Vector3(-143,5,-11)],
		["station-a3",Vector3(-143,0,1.25),Vector3(-143,3.7,-10)],
		["station-b1",Vector3(132,0,5.5),Vector3(132,5,-12)],
		["station-b2",Vector3(133.92,0,12.5),Vector3(132,6.0,-10)],
		["station-b3",Vector3(129.5,0,8),Vector3(132,5,-10)],
		["station-c1",Vector3(132,15.2,-61),Vector3(135,11.5,-97)]
	]]

func _shot(row: Array) -> void:
	var id:String=row[0]
	var pt:Vector3=row[1]
	var qt:Vector3=row[2]
	var delta:=qt-(pt+Vector3.UP*1.59)
	var ray:=delta.normalized()
	g.player.set_first_person(true)
	g.player.respawn(pt+Vector3.UP*.1,delta)
	g.player.pitch=asin(ray.y)
	await _step(31)
	var camera:Camera3D=g.player.camera
	var spot:Vector3=g.player.global_position
	var resting:bool=s.feet_planted() and spot.distance_to(pt)<.24
	var looking:bool=(-camera.global_basis.z).dot(ray)>.998
	_check(resting and looking and root.get_camera_3d()==camera and not g.player.visual.is_visible_in_tree(),id+" actual viewpoint "+str(spot)+" pose "+str(-camera.global_basis.z)+" aim "+str(ray))
	if not resting: return
	if DisplayServer.get_name()!="headless" and not photos.is_empty():
		RenderingServer.force_draw(false,1./60.)
		RenderingServer.force_draw(false,1./60.)
		var snap:=root.get_texture().get_image()
		_check(snap.save_jpg(photos.path_join(id+".jpg"),.93)==OK,id+" saved "+str(snap.get_size()))

func _run() -> void:
	photos=OS.get_environment("YH_PHOTOS")
	var args:=OS.get_cmdline_user_args()
	var selected:bool="retake" in args
	if selected:args.remove_at(args.find("retake"))
	g=load("res://main.tscn").instantiate()
	g._save_file="user://v64-entrance-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	for d in 3:
		if not args.is_empty() and str(SITES[d][0][0]).split("-")[0] not in args: continue
		await _menu(d)
		if not s._clean:await _tap(KEY_F2)
		s.ui.hide()
		for shot in SITES[d]:
			if selected and shot[0] not in REFERENCE:continue
			await _shot(shot)
		s.ui.show()
	s.leave()
	await _step(8)
	g.queue_free()
	await _step(6)
	print("V64_PHOTO %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
