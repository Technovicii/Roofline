extends "res://tests/v64_pilot.gd"
## In-world pause, controls, sprint remapping, rescue and travel while airborne.
func _initialize() -> void: run.call_deferred()

func takeoff(mapped := false) -> void:
	var at := Vector3(71,20,-104.55)
	var direction := Vector3(9.,0.,-40.).normalized()
	await ready_at(at,direction)
	key(KEY_W)
	key(KEY_H if mapped else KEY_SHIFT)
	for i in 100:
		if (p.position-at).dot(direction)>4.35:break
		await physics_frame
	key(KEY_J if mapped else KEY_SPACE)
	await ticks(63)
	check(p.glide.active and p.glide.wing.visible and p.glide.wing.extension>.99,"live launch")

func frozen(code: Key, name: String, close: Key) -> void:
	var before: Vector3 = p.position
	var count: int = p.glide.last_landing.get("count",0)
	var metres: float = p.glide.distance
	await tap(code)
	await ticks(17)
	check(story.flow==name and paused,name+" open mid-air")
	check(before.distance_to(p.position)<.01 and absf(p.glide.distance-metres)<.01 and p.glide.active,name+" holds pose and distance")
	check(p.glide.last_landing.get("count",0)==count,name+" does not create a landing")
	await tap(close)
	check(not paused and story.flow=="play" and p.glide.active,name+" returns to actual flight")

func live() -> void:
	if not await visit(0):return
	await takeoff()
	await frozen(KEY_TAB,"journal",KEY_TAB)
	await frozen(KEY_ESCAPE,"pause",KEY_ESCAPE)
	await frozen(KEY_F1,"dialog",KEY_ESCAPE)
	await tap(KEY_V)
	check(p.first_person and p.glide.active and not p.glide.wing.is_visible_in_tree() and not p.glide.wing._streak.visible,"live first person hides suit and wake")
	await tap(KEY_V)
	check(not p.first_person and p.glide.active and p.glide.wing.is_visible_in_tree(),"return to suit in air")
	await tap(KEY_H)
	check(p.glide.clean and not p.glide.shadow.visible,"H removes the advisory mark")
	await tap(KEY_F2)
	check(not p.glide.clean,"F2 restores flight view")
	var n: int = p.glide.last_landing.get("count",0)
	release()
	await tap(KEY_R)
	check(not p.glide.active and not p.glide.wing.visible and not p.glide.shadow.visible and not p.glide.wing._streak.visible,"R removes all flight state")
	check(p.glide.last_landing.get("count",0)==n,"rescue cannot cash in a flight")
	var layout: Array = Keys.DEFAULTS.duplicate()
	layout[4] = KEY_H
	layout[5] = KEY_J
	layout[9] = KEY_P
	Keys.install(layout)
	await takeoff(true)
	check(not p.glide.clean,"remapped H does not toggle clean mode")
	await tap(KEY_R)
	check(p.glide.active,"obsolete rescue key has no effect")
	key(KEY_W,false)
	key(KEY_H,false)
	key(KEY_J,false)
	await tap(KEY_P)
	check(not p.glide.active and not p.glide.wing.visible and p.glide.last_landing.get("count",0)==n,"mapped rescue clears without scoring")
	Keys.install(Keys.DEFAULTS)
	await takeoff()
	await tap(KEY_TAB)
	key(KEY_SPACE,false)
	await tap(KEY_ESCAPE)
	check(story.flow=="play" and not p.glide.active,"release while paused stays released")
	key(KEY_SPACE)
	await ticks(13)
	check(p.glide.active and p.glide.wing.deployed,"airborne redeploy after menu")
	var old: Node = p.glide.wing
	var shadow: Node = p.glide.shadow
	if not await visit(1):return
	check(not is_instance_valid(old) and not is_instance_valid(shadow),"travel frees both visuals")
	check(not p.glide.active and p.glide.last_landing.is_empty() and not p.glide.wing.visible,"district starts clean")
	check(p.visual.spine.find_children("R03FlightRig","Node3D",false,false).size()==1,"one rig after travel")
	await tap(KEY_ESCAPE)
	game.call("_show_menu")
	await ticks(5)
	check(not p.glide.enabled and not is_instance_valid(p.glide.wing) and not is_instance_valid(p.glide.shadow),"back to menu detaches flight")

func run() -> void:
	await launch_game()
	await live()
	await report("GLIDE_PAUSE")
