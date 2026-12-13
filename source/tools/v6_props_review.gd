extends SceneTree
const Prop = preload("res://game/windstory/relics.gd")
var out := ""
func _initialize(): _run.call_deferred()
func _run():
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,540)
	var stage:=Node3D.new()
	root.add_child(stage)
	var space:=WorldEnvironment.new()
	space.environment=Environment.new()
	space.environment.background_mode=Environment.BG_COLOR
	space.environment.background_color=Color("202e3c")
	space.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	space.environment.ambient_light_color=Color("dee9fc")
	space.environment.ambient_light_energy=.7
	stage.add_child(space)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-53,-35,0)
	key.light_color=Color("ffddbb")
	key.light_energy=1.45
	key.shadow_enabled=true
	stage.add_child(key)
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.position=Vector3(.60,1.48,.85)
	cam.look_at(Vector3(0,.802,0))
	cam.fov=34.
	cam.make_current()
	for entry in [[0,0,"Break"],[0,1,"Letter"],[5,1,"Tape"],[4,1,"Archive"],[6,1,"Sign"],[1,0,"Flowers"],[9,0,"Recorder"]]:
		var sample:=Prop.for_beat(entry[0],entry[1])
		if sample==null: quit(1); return
		stage.add_child(sample)
		await process_frame
		RenderingServer.force_draw()
		RenderingServer.force_draw()
		var img:=root.get_texture().get_image()
		if img.save_jpg(out.path_join("WindCarved-"+entry[2]+".jpg"),.92)!=OK: quit(1);return
		sample.free()
	quit()
