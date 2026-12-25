extends "res://tests/escape_drive.gd"
## The existing endurance fixture supplies *all* inputs. Measure one actual
## 24 m/s burst in a 3.9 km storm run, no transform/physics manipulation.
var dest:=""
var sampled:=0
var ticks:=0

func _test() -> void:
	dest=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	route=720391
	gale=true
	goal=3900.
	await super._test()

func _shot(label:String,_late:=false) -> void:
	if label=="escape-00-brief":
		game.settings.options.quality=2
		game.settings._apply("quality")
	if label=="escape-20-pause":
		super._check(sampled==16,"16 frame samples")

func _check(ok:bool,label:String) -> bool:
	if label=="runway under runner" and ok and DisplayServer.get_name()!="headless":
		var dist:float=d.stream.base-p.global_position.z
		if dist>=100. and ticks==0:
			# Warm both the rider and the district before sampling.
			RenderingServer.force_draw(false,1./60.)
			RenderingServer.force_draw(false,1./60.)
			ticks=1
		if dist>2400. and d.pace>23.95 and p.state=="sprint" and -p.velocity.z>23.95 and sampled<16:
			var start:=Time.get_ticks_usec()
			RenderingServer.force_draw(false,1./60.)
			var img:=root.get_texture().get_image()
			var ms:float=(Time.get_ticks_usec()-start)/1000.
			print("SAMPLE_STORM ",sampled," ",ms," ",dist," ",-p.velocity.z)
			if sampled in [0,7,15]:
				var id:="storm-%02d"%sampled
				super._check(not img.is_empty() and img.save_jpg(dest.path_join(id+".jpg"),.955)==OK,id)
				var stamp:Dictionary={"name":id,"position":str(root.get_camera_3d().global_position),"fov":root.get_camera_3d().fov,"phase":game.phase,"player":str(p.position),"state":p.state,"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
				print("STAMP ",JSON.stringify(stamp))
			sampled+=1
	return super._check(ok,label)
