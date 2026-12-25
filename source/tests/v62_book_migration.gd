extends SceneTree
## V6/V6.1 -> V6.2 book import. Fresh user:// fixture, never a user's save.
var passes := 0
var failures := 0
var host: Node
var story: Node

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, title: String) -> void:
	if value:
		passes += 1
		print("PASS ",title)
	else:
		failures += 1
		push_error("FAILED: "+title)

func press(code: Key) -> void:
	for is_down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = is_down
		Input.parse_input_event(key)
		await process_frame
		await process_frame

func old_book(stem: String, version: String, backup := false) -> String:
	var filename := "%s-windstory-%s.cfg"%[stem,version]
	var target := filename+(".previous" if backup else "")
	var cfg := ConfigFile.new()
	for item in [["open",7],["last",6],["tapes",71],["aid",3],["neighbors",5],
		["rescue",0],["voice",2],["personal",20400],["rooftop_pb",19800],["meal_pb",10430]]:
		cfg.set_value("book",item[0],item[1])
	cfg.set_value("route_6","started",1)
	cfg.set_value("route_6","post",4)
	cfg.set_value("route_6","done",10)
	cfg.set_value("route_6","meal",2)
	check(cfg.save(target)==OK,"write legacy fixture "+version)
	return target

func _run() -> void:
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	await process_frame
	story = host.get("story")
	check(is_instance_valid(story),"normal game creates story manager")
	if not is_instance_valid(story): quit(1); return
	var stem := "user://roofline-test-migration62-"+str(Time.get_ticks_usec())
	host.set("_save_file",stem+".cfg")
	var old := old_book(stem,"v61")
	var hash_before := FileAccess.get_sha256(old)
	await press(KEY_F5)
	check(story.get("flow")=="shelf","F5 opens installed story screen")
	check(story.get("imported_v61")==true and story.get("imported_v6")==false,"nearest V6.1 profile selected")
	check(story.get("unlocked")==7 and story.get("chosen")==6,"previous chapter access and current selection retained")
	check(story.get("heard")==71 and story.get("branch")==0 and story.get("plea")==2,"cassettes and story choices retained")
	check(not story.call("can_continue",6),"old map checkpoint deliberately not restored into new geometry")
	check(is_equal_approx(float(story.get("legacy_best")),19.8) and story.get("race_best")==0.,"new route uses separate record")
	check(FileAccess.get_sha256(old)==hash_before,"legacy V6.1 file byte-for-byte unchanged")
	var copy := ConfigFile.new()
	check(copy.load(stem+"-windstory-v62.cfg")==OK,"private V6.2 file written")
	check(not copy.has_section("route_6"),"obsolete mission index rejected")
	story.call("start",6)
	check(story.get("post")==0 and story.get("done")==0,"first session starts safely at new map entrance")
	host.call("_show_menu")
	await process_frame
	var next_stem := stem+"-fallback"
	host.set("_save_file",next_stem+".cfg")
	var backup := old_book(next_stem,"v6",true)
	var backup_hash := FileAccess.get_sha256(backup)
	var broken := FileAccess.open(next_stem+"-windstory-v62.cfg",FileAccess.WRITE)
	if broken:
		broken.store_string("[book]\nopen=\"not-a-number\"\n")
		broken.close()
	await press(KEY_F5)
	check(story.get("file_repaired")==true and story.get("imported_v6")==true,"corrupt V6.2 falls back to intact V6 backup")
	check(story.get("unlocked")==7 and not story.call("can_continue",6),"safe fallback does not restore old route")
	check(FileAccess.get_sha256(backup)==backup_hash,"old V6 backup unchanged")
	check(copy.load(next_stem+"-windstory-v62.cfg")==OK and copy.get_value("book","open")==7,"repaired edition committed")
	host.call("_show_menu")
	print("V6.2 save migration ",passes,"/",passes+failures)
	quit(int(failures>0))
