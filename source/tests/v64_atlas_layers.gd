extends SceneTree
## Cartographic controls never edit a goal, world bounds, selection, zoom or pan.
const Atlas=preload("res://game/openstory/atlas.gd")
var failed:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	if not ok: failed+=1
	print("PASS " if ok else "FAIL ",label)
func sample(map: Control,x: float,z: float) -> Dictionary:
	return map.call("_lookup",map.call("project",Vector2(x,z)))
func frames(n:=4) -> void:
	for i in n: await process_frame
func run() -> void:
	var map: Control=Atlas.new()
	map.size = Vector2(640,430)
	map.bounds=Vector2(180,160)
	map.zoom=1.6
	map.pan=Vector2(14,-8)
	map.pins.assign([
		{"id":"below","kind":"actor","label":"药房","position":Vector3(-30,.45,20)},
		{"id":"above","kind":"place","label":"茶楼","position":Vector3(44,13.,-17)},
		{"id":"selected","kind":"goal","label":"送件","position":Vector3(-1,18,17)}
	])
	root.add_child(map)
	await frames()
	check(map.floor_view==0 and map.layer_matches(0.) and map.layer_matches(30.),"survey default includes both levels")
	var copy: Array=map.pins.duplicate(true)
	map.choose_floor(1)
	await frames()
	check(map.layer_matches(4.59) and not map.layer_matches(4.6),"street excludes physical deck band")
	map.choose_floor(2)
	await frames()
	check(not map.layer_matches(.4) and map.layer_matches(14.),"high band includes loft")
	check(map.zoom==1.6 and map.pan==Vector2(14,-8) and map.bounds==Vector2(180,160),"floor preserves projection")
	check(copy==map.pins and map.pins[2].position==Vector3(-1,18,17),"floor does not change goal or pin coordinates")
	map.choose_floor(99)
	check(map.floor_view==2,"safely reject out-of-range upper layer")
	map.choose_floor(-42)
	check(map.floor_view==0,"safely reject out-of-range lower layer")
	var kiln: Rect2 = Rect2(-174,-91,62,91)
	check(Atlas._area_already_named(kiln,"红炉厂",{"红炉厂":[Vector2(-151,-55)]}),"a labeled pin replaces the adjacent duplicate district title")
	check(not Atlas._area_already_named(kiln,"红炉厂",{"红炉厂":[Vector2(-50,-55)]}),"a far namesake cannot remove this district's title")
	check(not Atlas._area_already_named(kiln,"红炉厂",{"红炉厂":[]}),"a pin with no successfully placed label cannot hide an area")
	check(Atlas._label_priority("goal",false)>Atlas._label_priority("place",true),"active goal label precedes hovered scenery")
	map.zoom=4.7
	map.key_position=Vector2(168,151)
	map.grab_focus()
	await frames()
	var key_world: Vector2 = map.key_position
	map.size=Vector2(420,350)
	await frames()
	var cursor: Vector2 = map.project(key_world)
	check(map.key_position==key_world and Rect2(Vector2.ZERO,map.size).has_point(cursor),"focused pointer remains in view after atlas size changes")
	map.queue_free()
	await frames()
	print("V64_ATLAS_LAYER_FAILURES=",failed)
	quit(int(failed>0))
