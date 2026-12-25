extends "res://tests/v64_pilot.gd"
## Cross-district smoke against final game data: the original profile and
## input APIs drive V7 rendering, without adding a second gameplay pipeline.
const EXPECTED := ["res://game/openstory/v7_market.gd","res://game/openstory/v7_harbor.gd","res://game/v7/station.gd"]
func _initialize() -> void: run.call_deferred()
func art_owner(id: int) -> Node:
	for node in get_nodes_in_group(&"roofline_detail_profile"):
		var script: Script=node.get_script() as Script
		if is_instance_valid(script) and script.resource_path==EXPECTED[id] and story.stage.is_ancestor_of(node):
			return node
	return null
func mode(level: int) -> void:
	game.settings.options.quality=level
	game.settings._apply("quality")
	await ticks(3)
func run() -> void:
	await launch_game()
	for id in EXPECTED.size():
		await mode(3)
		if not await visit(id): continue
		var n:=art_owner(id)
		if not check(is_instance_valid(n),"V7 art is mounted from F5 "+str(id)): continue
		check(n.has_method("set_low_spec"),"through existing quality entry point")
		check(n.find_children("*","CollisionObject3D",true,false).is_empty(),"visual root has no collision owners")
		var count: int = story.stage.find_children("*","CollisionShape3D",true,false).size()
		var atlas_count: int = story.stage.atlas.size()
		for level in [0,1,2,3,2]:
			await mode(level)
			check(is_instance_valid(n) and n==art_owner(id),"same mount across quality "+str(level))
			check(story.stage.find_children("*","CollisionShape3D",true,false).size()==count and story.stage.atlas.size()==atlas_count,
				"same geometry contract "+str(level))
			check(story.flow=="play" and p.glide.enabled and story.current==id,"same play and glide "+str(level))
		var old_art: Node = n
		game._show_menu()
		await ticks(12)
		check(not is_instance_valid(old_art),"district visual root freed on menu return")
		if id<EXPECTED.size()-1: await tap(KEY_F5)
	await report("V7_PROFILES")
