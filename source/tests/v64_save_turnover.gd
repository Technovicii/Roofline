extends SceneTree
## Real ConfigFile writes and archive promotion in an isolated profile.
## Exercises the three points where an operating-system shutdown can land.
var issues := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: issues += 1
	print("OK " if ok else "FAIL ",label)

func district(path: String) -> int:
	var c := ConfigFile.new()
	if c.load(path)!=OK: return -1
	return int(c.get_value("story","district",-1))

func run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-turnover-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	for _i in 8: await process_frame
	var s = g.get("story")
	s.open()
	var filename: String = s.path
	var absolute := ProjectSettings.globalize_path(filename)
	s.current = 0
	s._persist()
	s.current = 1
	s.marks[1][1] = 9 # pickup / open; not a completed delivery
	s.clocks[1][1] = 12.5
	s._persist()
	check(district(filename)==1 and district(filename+".previous")==0,"normal rotation preserves the immediately preceding profile")
	check(DirAccess.copy_absolute(absolute,absolute+".tmp")==OK,"simulated completed stage file")
	var staged := ConfigFile.new()
	staged.load(filename+".tmp")
	staged.set_value("story","district",2)
	check(staged.save(filename+".tmp")==OK,"different pending transaction")
	s._load_save()
	check(s.current==1 and s.marks[1][1]==9,"primary still wins before it is moved")
	check(district(filename+".tmp")==2,"boot never consumes staging when primary is intact")
	# Move the primary to a fixture-held recovery path and put the prior
	# generation in .previous, emulating an interrupted second rename.
	check(DirAccess.rename_absolute(absolute,absolute+".fixture")==OK,"emulated absent primary after snapshot swap")
	s._load_save()
	check(s.current==2 and s.marks[1][1]==9 and s.clocks[1][1]==12.5,"boot recovers staged district and untouched active delivery")
	check(district(filename)==2 and district(filename+".previous")==0 and not FileAccess.file_exists(filename+".tmp"),"staging promoted without touching the backup")
	check(DirAccess.rename_absolute(absolute,absolute+".fixture2")==OK,"second cutoff position")
	var partial := FileAccess.open(filename+".tmp",FileAccess.WRITE)
	if partial: partial.store_string("[story]\ndistrict=2\n")
	partial = null
	s._load_save()
	check(s.current==0 and s.marks[1][1]==0,"truncated staging falls back to valid backup")
	check(district(filename+".previous")==0 and not FileAccess.file_exists(filename),"invalid staging does not become primary")
	s._persist()
	check(district(filename)==0 and district(filename+".previous")==0,"next valid save succeeds after interruption")
	g.call("_show_menu")
	g.queue_free()
	for _i in 10: await process_frame
	print("V64_SAVE_TURNOVER checks=",checks," failures=",issues)
	quit(int(issues>0))
