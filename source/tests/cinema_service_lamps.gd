extends "res://tests/v64_pilot.gd"
## Check that practicals sit above genuine bearings on F5 travel.
const Lamps=preload("res://game/openstory/vista/service_lamp.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	await launch_game()
	for i in 3:
		if not OS.get_environment("DISTRICT").is_empty() and str(i)!=OS.get_environment("DISTRICT"):continue
		game.settings.options.quality=3
		game.settings._apply("quality")
		if not await visit(i):continue
		var studio:Node3D=story.stage.vista._return
		var posts:=studio.get_node_or_null("MaintenanceCages")
		if i==0:
			check(not posts,"No service fixture in Bell Market")
			continue
		if not check(is_instance_valid(posts) and posts.get_child_count()==4,"Exactly two matched lamps"):continue
		check(posts.find_children("*","CollisionShape3D",true,false).is_empty(),"No collision")
		var slots:=posts.find_children("*","SpotLight3D",true,false)
		var frames:=posts.find_children("*","MeshInstance3D",true,false)
		check(slots.size()==2 and frames.size()==2,"Two invariant slots even on economy arrival")
		check(not posts.is_visible_in_tree() and slots.all(func(light):return not light.is_visible_in_tree()),"No light on economy arrival")
		check(frames.all(func(frame):return frame.mesh==null),"No mesh loaded by economy arrival")
		game.settings.options.quality=2
		game.settings._apply("quality")
		await ticks(16)
		check(slots==posts.find_children("*","SpotLight3D",true,false) and slots.all(func(light):return light.is_visible_in_tree()),"Slots reused on first upgrade")
		for slot in 2:
			var fixture:=posts.get_node("Cage%d"%(slot+1)) as Node3D
			var spot:=posts.get_node("Pool%d"%(slot+1)) as SpotLight3D
			var data:Array=Lamps.LOCATIONS[i][slot]
			check(Lamps._bearing(story.stage,i,slot,data[1]),"Landing support present")
			check(-spot.basis.z.dot(spot.position.direction_to(data[1]))>.9999,"Bounded pool over real landing")
			check(not spot.shadow_enabled and spot.distance_fade_enabled and spot.distance_fade_begin<=17.,"No dynamic shadow allocation")
			for mesh:MeshInstance3D in fixture.find_children("*","MeshInstance3D",true,false):
				check(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"No caster")
				if not check(mesh.mesh!=null and mesh.mesh.get_surface_count()==2,"Frame and diffuser"):continue
				var maps:Dictionary={}
				for j in mesh.mesh.get_surface_count():
					var material:=mesh.get_active_material(j) as BaseMaterial3D
					if not material:continue
					for key in material.get_property_list():
						if key.type!=TYPE_OBJECT:continue
						var tex:=material.get(key.name) as Texture2D
						if tex and tex.resource_path.begins_with("res://assets/cinema/service_lamp/"):
							maps[tex.resource_path.get_file()]=true
				print("SERVICE_MAPS ",i," ",maps.keys())
				check(maps.size()==7,"Seven local texture bindings")
			await ready_at(data[1],Vector3.BACK)
			await ticks(9)
			check(p.is_on_floor() and absf(p.position.y-data[1].y)<.085,"Can actually stand on target")
		game.settings.options.quality=3
		game.settings._apply("quality")
		await ticks(16)
		check(not posts.is_visible_in_tree(),"Economy hides pool")
		game.settings.options.quality=2
		game.settings._apply("quality")
		await ticks(16)
		check(posts.is_visible_in_tree() and posts.get_child_count()==4,"No duplicate on quality switch")
	await report("SERVICE_LAMPS")
