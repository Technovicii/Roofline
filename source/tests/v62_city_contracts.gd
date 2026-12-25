extends SceneTree
## Isolated gameplay contracts. The scenario fixture positions the player at
## a terminal entrance after loading the REAL story mode; ordinary events,
## ground checks, menus and saves still govern the interactions. The separate
## expedition is responsible for start-to-finish physical traversal.
var g
var d
var p
var checks := 0
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok: bool,title: String) -> void:
	checks += 1
	if not ok: errors += 1
	print("PASS " if ok else "FAIL ",title)

func event(code: Key, down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	event(code,true)
	event(code,false)
	await settle(3)

func settle(n := 8) -> void:
	for i in n: await physics_frame

func read_talk() -> void:
	for i in 20:
		if d.flow!="talk": break
		await tap(KEY_ENTER)

func arrive(location: Vector3, facing := Vector3.FORWARD) -> void:
	p.respawn(location+Vector3.UP*.04,facing)
	await settle(10)

func replay(chapter: int) -> void:
	d.start(chapter,true)
	await read_talk()
	await settle(8)

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await settle()
	d = g.story
	p = g.player
	g._save_file="user://roofline-v62-test-contracts-"+str(Time.get_ticks_usec())+".cfg"
	await tap(KEY_F5)
	ck(d.active and d.flow=="shelf","F5 launches real menu")
	d.unlocked = 9
	await replay(4)

	await arrive(Vector3(-4.35,0.,-40.),Vector3.RIGHT)
	ck(d.flow=="play" and d.available<0,"passing on the far side of a concrete cabinet does not auto-cut")
	await arrive(Vector3(2.15,0.,-36.0),Vector3.FORWARD)
	ck(d.available<0,"tap at a cabinet just outside its grounded radius")
	event(KEY_W,true)
	await tap(KEY_ENTER)
	await settle(17)
	event(KEY_W,false)
	ck(d.flow=="inquest" and d.done==0,"same cabinet consumes early Return without giving away answer")
	await tap(KEY_2)
	ck(d.flow=="inquest" and d.done==0 and d.casebook.last_mismatch>=0,"wrong claim gives feedback, no progress flag")
	await tap(KEY_ESCAPE)
	ck(d.flow=="play" and d.done==0,"leave casebook safely with incomplete evidence")
	await tap(KEY_ENTER)
	await tap(KEY_1)
	await read_talk()
	ck(d.flow=="play" and d.done==1,"correct first source verifies exactly one record")
	await arrive(Vector3(-1.55,0.,-80.),Vector3.FORWARD)
	await tap(KEY_ENTER)
	await tap(KEY_3)
	await read_talk()
	await arrive(Vector3(1.55,0.,-120.),Vector3.FORWARD)
	await tap(KEY_ENTER)
	await tap(KEY_2)
	await read_talk()
	ck(d.flow=="play" and d.done==7,"three locally verified, distinct records")
	await arrive(Vector3.ZERO+Vector3(0.,0.,-160.),Vector3.FORWARD)
	await read_talk()
	ck(d.flow=="play" and d.done==15,"argue at office, then regain movement")
	ck(d._civic_props.size()==2,"two visible optional ways to answer the same call")
	d.run_dist=62. # contract: distance alone no longer exits chapter
	await settle(16)
	ck(d.flow=="play","running enough metres alone is not a game trigger")
	var shelter: Vector3=d.SHELTERS[1]
	await arrive(shelter+Vector3(0.,0.,1.26))
	await tap(KEY_ENTER)
	ck(d.flow=="talk" and d.after=="end","choose far shelter and answer manually")
	await read_talk()
	ck(d.flow=="finish","shelter ends the chapter without stopwatch or retry counter")

	# Stage part/choice is a fixture here. Branch mechanics continue through
	# the actual capsule’s local interaction radii and key-routing.
	for branch in 2:
		await replay(7)
		d.branch=branch
		d.part=1
		d.post=0
		if not d._load_place():
			ck(false,"load storm bridge")
			continue
		d._resume()
		await settle()
		var receiver := Vector3(-3.12,0.,-80.) if branch==0 else Vector3(3.12,0.,-120.)
		await arrive(receiver*Vector3(-1.,1.,1.))
		await tap(KEY_ENTER)
		ck(not d.cargo,"wrong handoff side cannot acquire cargo")
		await arrive(receiver)
		await tap(KEY_ENTER)
		ck(d.cargo,"pick up branch-specific cargo at marked side")
		ck(is_instance_valid(d._civic_carry) and d._civic_carry.visible,"physical marked parcel is strapped to the moving runner")
		if branch==0:
			await arrive(d.STORM_REPEATER+Vector3(-.45,0.,.9))
			await tap(KEY_ENTER)
			ck(d._via_storm_radio and not d.assisted and d.stage.bridge_down,"north reports without taking emergency bridge")
		else:
			await arrive(d.STORM_FALLBACK+Vector3(.60,0.,.8))
			await tap(KEY_ENTER)
			ck(d._via_storm_radio and d.assisted and not d.stage.bridge_down,"east radio bridge fallback is a real terrain state")
		var backup := ConfigFile.new()
		ck(backup.load(d.path)==OK and backup.get_value("route_7","storm_radio")==1,"confirmed relay restored from disk")
		await arrive(d.STORM_LOBBY+Vector3(0.,0.,1.22))
		ck(d.flow=="play","finish line no longer silently consumes cargo")
		await tap(KEY_ENTER)
		ck(d.flow=="talk" and d.after=="end","handoff completed consciously in the lobby")
		ck(not is_instance_valid(d._civic_carry),"physical parcel comes off at delivery")
		await read_talk()
		ck(d.flow=="finish","both side missions reach finish")
	# Uninterrupted movie playback is tested end-to-end elsewhere. This
	# small fixture covers loading a book already past the cassette.
	await replay(5)
	d.done=3
	d.post=3
	d._write_post()
	g._show_menu()
	await settle(6)
	await tap(KEY_F5)
	ck(d.chosen==5 and d.can_continue(5),"station after-tape checkpoint appears under F5")
	await tap(KEY_ENTER)
	ck(d.chapter==5 and d.done==3 and d.flow=="play","station resumes between tape and last platform")
	if is_instance_valid(d.music):
		ck(d.music._current=="" and not d.music._tape.playing,"resume leaves old station silent instead of replaying tape/audio")
	g._show_menu()
	print("V6.2 city objectives ",checks-errors,"/",checks)
	quit(int(errors>0))
