extends SceneTree
## Isolated V3 -> V4 fixture, no access to the player's actual profile.
## This checks chapter inventory/marker transactions, UI, bindings and saves;
## campaign_drive.gd separately traverses all nine maps using regular inputs.
const Profile = preload("res://game/campaign/archive.gd")
const Story = preload("res://game/campaign/chronicle.gd")
const Keys = preload("res://game/keybindings.gd")
var game
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value:bool, label:String) -> void:
	if value:
		passed += 1
		print("PASS ",label)
	else:
		failed += 1
		printerr("FAIL ",label)

func tap(k:Key) -> void:
	for on in [true,false]:
		var event := InputEventKey.new()
		event.keycode=k
		event.physical_keycode=k
		event.pressed=on
		root.push_input(event)

func frames(n:int=5) -> void:
	for i in n: await physics_frame

func _run() -> void:
	var base := "user://qa-campaign-v4-%d.cfg" % Time.get_ticks_usec()
	var legacy := base.get_basename()+"-campaign-v3.cfg"
	var old := ConfigFile.new()
	old.set_value("profile","version",3)
	old.set_value("profile","relay_best",301.52)
	old.set_value("profile","selected",4)
	for i in Story.RELAY_LENGTH:
		var id:String = Story.BOOK[i].id
		old.set_value(id,"done",true)
		old.set_value(id,"best",67.8)
		old.set_value(id,"mask",7)
		old.set_value(id,"stars",2)
	old.save(legacy)
	var before := FileAccess.get_sha256(legacy)
	game = load("res://main.tscn").instantiate()
	game._save_file=base
	root.add_child(game)
	await frames()
	var director:Node = game.campaign
	var ui:CanvasLayer = director.ui
	var archive = director.archive
	tap(KEY_B)
	await frames()
	check(archive.entries.size()==22 and archive.selected==5 and ui.index==5,"V3 completion opens new page at station")
	check(archive.entries[5].unlocked and not archive.entries[6].unlocked,"V3 clear unlocks just the first new chapter")
	check(archive.entries[4].best==67.8 and archive.entries[4].stars==2 and archive.total_clues()==15,"legacy medals, best and clues preserved")
	check(is_equal_approx(archive.relay_best,301.52) and ui._relay_available(),"legacy relay retained with PB")
	check(ui._under(ui._actions().page.get_center())=="page","mouse can switch pages")
	ui._choose("page")
	check(ui.index==0,"page button returns to first act")
	ui._choose("page")
	check(ui._under(ui._card(8).get_center())=="card8","last card usable by mouse on second page")
	tap(KEY_9)
	tap(KEY_ENTER)
	check(game.phase=="chapter_select","locked ninth chapter blocked")
	tap(KEY_6)
	tap(KEY_ENTER)
	await frames()
	check(game.phase=="play" and director.index==5,"migrated save starts chapter 6 directly")
	if game.phase!="play":
		quit(1)
		return
	check(director.stock=="" and director.taken==0 and director.data.gear.size()>=2,"new run, empty slot and visible items")
	tap(KEY_G)
	check(game.player.gear_status().kind=="" and director._message.contains("空"),"G without item gives feedback")
	Input.action_press("forward")
	await frames(29)
	Input.action_release("forward")
	await frames(12)
	check(director.stock=="jump" and director.taken==1 and not director.beacons.supplies[0].visible,"walking through station crate picks up one jump charge")
	check(ui.info.stock=="jump" and ui.info.taken==1,"HUD inventory and radar refreshed")
	director._pickup_gear(director.data.gear[1].point)
	check(director.stock=="jump" and director.taken==1 and director.beacons.supplies[1].visible,"no overwrite when full")
	tap(KEY_ESCAPE)
	tap(KEY_G)
	check(game.phase=="pause" and director.stock=="jump","paused input cannot consume gear")
	tap(KEY_ESCAPE)
	tap(KEY_G)
	await frames(3)
	check(game.player.gear_status().kind=="jump" and ui.info.boost.remaining>7.5 and director.stock=="","G activates charge and visible timer")
	director._pickup_gear(director.data.gear[1].point)
	tap(KEY_G)
	check(director.stock=="speed" and game.player.gear_status().kind=="jump","second charge waits while boost is live")
	tap(KEY_ESCAPE)
	var freeze:float = game.player.gear_status().remaining
	await frames(22)
	check(game.player.gear_status().remaining==freeze,"pause freezes buff expiry")
	tap(KEY_ESCAPE)
	tap(KEY_R)
	await frames()
	check(director.taken==0 and director.stock=="" and game.player.gear_status().kind=="","reset before first gate clears transient inventory")
	check(director.beacons.supplies[0].visible and director.beacons.supplies[1].visible,"failed attempt restores pickup availability")
	director._pickup_gear(director.data.gear[1].point)
	game.player.respawn(director.data.gates[0])
	await frames()
	check(game.current_gate==1 and director.stock=="speed" and archive.entries[5].taken==2,"gate commits charge and mask atomically")
	var binding := Keys.DEFAULTS.duplicate()
	binding[Keys.ACTIONS.find("gear")] = KEY_Z
	binding[Keys.ACTIONS.find("restart")] = KEY_H
	binding[Keys.ACTIONS.find("grab")] = KEY_Y
	Keys.install(binding)
	director.refresh_key_help()
	check(director._map_hint("按住 E，R 返回。")=="按住 Y，H 返回。","original authored hints use current bindings")
	tap(KEY_G)
	check(director.stock=="speed","old item key disabled after remap")
	tap(KEY_Z)
	await frames()
	check(game.player.gear_status().kind=="speed" and director.stock=="","remapped key consumes speed charge")
	tap(KEY_R)
	check(game.player.gear_status().kind=="speed","obsolete restart binding does nothing")
	tap(KEY_H)
	await frames()
	check(director.stock=="speed" and game.player.gear_status().kind=="" and not director.beacons.supplies[1].visible,"remapped reset restores checkpoint stock, not a duplicate")
	tap(KEY_Z)
	tap(KEY_ESCAPE)
	director.back()
	tap(KEY_ENTER)
	await frames()
	check(game.current_gate==1 and director.stock=="speed" and director.taken==2,"re-entering checkpoint restores same state")
	var disk:=Profile.new()
	disk.load_profile(base)
	check(disk.entries[5].supply=="speed" and disk.entries[5].taken==2 and disk.entries[5].saved_gate==1,"V4 save round-trip preserves charge and mask")
	# Simulate an interrupted write: blank file is syntactically valid INI
	# but must resolve to the last healthy snapshot on disk.
	disk.write()
	var blank:=FileAccess.open(disk.path,FileAccess.WRITE)
	blank.close()
	var recovered:=Profile.new()
	recovered.load_profile(base)
	check(recovered.entries[5].supply=="speed" and recovered.entries[5].saved_gate==1,"V4 backup takes priority over read-only legacy profile")
	tap(KEY_Z)
	await frames(496)
	check(game.player.gear_status().kind=="" and director.stock=="" and ui.info.boost.remaining<=0.0,"8 seconds of active play expires charge")
	tap(KEY_ESCAPE)
	tap(KEY_X)
	await frames()
	check(director.stock=="" and director.taken==0 and game.current_gate==0 and archive.entries[5].supply=="","fresh replay clears inventory snapshot")
	check(FileAccess.get_sha256(legacy)==before and archive.path!=legacy,"V3 file byte-for-byte identical")
	game._show_menu()
	game._start_challenge()
	await frames()
	game.echo.best_samples = PackedVector3Array([Vector3.ZERO,Vector3.ONE])
	var was:bool=game._show_ghost
	tap(KEY_G)
	check(game._show_ghost==was,"old ghost key disabled after remap")
	tap(KEY_Z)
	check(game._show_ghost!=was,"remapped supply key controls city ghost instead")
	Keys.install(Keys.DEFAULTS)
	tap(KEY_G)
	check(game._show_ghost==was,"default city ghost toggle preserved")
	game.echo.best_samples.clear()
	game._show_menu()
	game.queue_free()
	await frames()
	for path in [base,legacy,disk.path,disk.path+".prev",disk.path+".new",base.get_basename()+"-comfort.cfg"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("V4 campaign integration: ",passed," passed, ",failed," failed")
	quit(int(failed>0))
