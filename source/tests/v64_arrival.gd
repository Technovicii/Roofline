extends "res://tests/v64_pilot.gd"
## A fresh F5 arrival must make the first resident visible without forcing
## a camera move. Optional ARRIVAL_OUT on a genuine renderer saves stills.
var output:=""
func _initialize(): run.call_deferred()
func still(label:String)->void:
	if output.is_empty(): return
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var photo:=root.get_texture().get_image()
	check(not photo.is_empty() and photo.save_png(output.path_join(label+".png"))==OK,label)

func first_contact_in_view(label:String)->void:
	var point:Vector3=story.stage.anchors.coordinator+Vector3.UP*1.35
	var cam:Camera3D=p.camera
	var rect:=root.get_visible_rect()
	check(not cam.is_position_behind(point) and rect.grow(-32.).has_point(cam.unproject_position(point)),label+" contact is in the normal view")
	var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,point,1,[p.get_rid()])
	check(cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),label+" contact is not behind a wall")

func run():
	await launch_game()
	if opengl:
		output=OS.get_environment("ARRIVAL_OUT")
		if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
	for i in 3:
		if not await visit(i):continue
		var start:Vector3=p.position
		await ticks(10)
		check(p.camera.current,"production camera "+str(i))
		first_contact_in_view("arrival "+str(i))
		still(str(i)+"-arrival")
		key(KEY_W)
		await ticks(22)
		key(KEY_W,false)
		check(p.position.distance_to(start)>.18 and p.is_on_floor() and story.flow=="play","unobstructed first pace "+str(i))
		first_contact_in_view("approach "+str(i))
		still(str(i)+"-approach")
	await report("ARRIVAL")
