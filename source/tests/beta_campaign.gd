extends SceneTree
## Isolated archive migration, progression and collision probes only.
## The separate beta_campaign_drive test runs the actual 6.9 km course.
const Story:=preload("res://game/campaign/chronicle.gd")
const Profile:=preload("res://game/campaign/archive.gd")
const U:=Vector3.UP
var game
var checks:=0
var failed:=0
var base:="user://beta-mail-%d.cfg"%Time.get_ticks_usec()

func _initialize() -> void: call_deferred("_run")

func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func wait_frames(count:=6) -> void:
	for i in count: await physics_frame

func tap(key:Key) -> void:
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=pressed
		root.push_input(event)

func _floor(pos:Vector3) -> bool:
	var space:PhysicsDirectSpaceState3D=game.player.get_world_3d().direct_space_state
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+U*.19,pos-U*.48,1))
	return not hit.is_empty() and hit.normal.y>.98 and not hit.collider.is_in_group("breakaway")

func _run() -> void:
	var original:=base.get_basename()+"-campaign-d2.cfg"
	var clean:=Profile.new()
	clean.load_profile(base)
	for i in 22:
		check(clean.entries[i].unlocked==(i in [0,9,12]),"independent new-game starts %d"%i)
	var old:=ConfigFile.new()
	old.set_value("profile","selected",10)
	old.set_value("profile","version",5)
	old.set_value("profile","relay_best",311.12)
	for i in 12:
		var part:String=Story.BOOK[i].id
		old.set_value(part,"done",true)
		old.set_value(part,"stars",3)
		old.set_value(part,"mask",7)
		old.set_value(part,"best",70.2+i)
	old.set_value("bellforge","gate",5)
	old.set_value("bellforge","time",41.01)
	old.set_value("bellforge","supply","step")
	old.set_value("bellforge","taken",7)
	check(old.save(original)==OK,"create temporary Demo 2 profile")
	var sha:=FileAccess.get_sha256(original)
	game=load("res://main.tscn").instantiate()
	game._save_file=base
	root.add_child(game)
	await wait_frames()
	tap(KEY_B)
	var c=game.campaign
	var a=c.archive
	var ui=c.ui
	check(a.path==base.get_basename()+Profile.SUFFIX and a.entries.size()==22 and ui.index==10,"read-only D2 fallback")
	check(a.entries[10].saved_gate==5 and a.entries[10].supply=="step" and a.entries[10].taken==7,"suspended D2 stage retained")
	check(a.total_clues()==36 and a.relay_best==311.12 and a.entries[11].stars==3,"records retained")
	check(ui.catalog[4].outro==Story.EPILOGUE and ui.catalog[8].outro==Story.NIGHT_END and ui.catalog[11].outro==Story.DAWN_END,"original endings")
	check(ui.catalog[21].outro!=Story.COAST_END,"old clues cannot award new ending")
	for i in [0,5,9,12,17]:
		tap(KEY_HOME)
		for turn in [0,5,9,12,17].find(i): tap(KEY_PAGEDOWN)
		check(ui.index==i and ui._page_start()==i,"page %d"%i)
		for j in range(i,ui._page_end()):
			check(ui._under(ui._card(j).get_center())=="card%d"%j and ui._card(j).end.x<1140.,"select card %d"%j)
	for key in ["open","page","master","outbound","return"]:
		check(ui._under(ui._actions()[key].get_center())==key,"page hitbox "+key)
	tap(KEY_PAGEDOWN)
	check(ui.index==0,"page wrap")
	tap(KEY_END)
	tap(KEY_RIGHT)
	tap(KEY_X)
	tap(KEY_ENTER)
	check(game.phase=="chapter_select" and ui.index==13,"locked stage 14 blocked")
	tap(KEY_J)
	tap(KEY_LEFT)
	check(ui.index==12 and ui._journal,"journal navigation")
	tap(KEY_ESCAPE)
	tap(KEY_END)
	tap(KEY_ENTER)
	await wait_frames()
	var distance:=0.
	var gates:=0
	var legs:=0
	var acts:Dictionary={}
	for i in range(12,22):
		if c.index!=i or game.phase!="play":
			check(false,"stage failed %d"%i)
			break
		var d:Dictionary=c.data
		var m:Dictionary=Story.BOOK[i]
		check(ui.index==i and ui.info.title==m.title and m.title==ui.STAMPS[i] and ui.info.total==m.count,"identity %d"%i)
		check(game.world.chapter_profile==m.palette and m.palette in range(12),"valid atmosphere index %d"%i)
		check(d.gates.size()==m.count and d.secrets.size()==3 and d.gear.size()==m.count and d.gear.size()<=16,"metadata %d"%i)
		check(d.route.size()==1+d.moves.size() and d.length>520. and d.route[-1]==d.gates[-1],"path %d"%i)
		check(d.segments<13000 and d.colliders<225,"geometry envelope %d"%i)
		check(_floor(d.spawn),"spawn floor %d"%i)
		if i<21: check(not a.entries[i+1].unlocked,"no premature unlock %d"%i)
		for g in d.gates.size():
			check(_floor(d.gates[g]) and d.gate_names[g].length()>0 and d.hints[g].length()>0,"supported and labelled gate %d / %d"%[i,g])
		for supply in d.gear:
			check(_floor(supply.point),"supported item %d"%i)
		for movement in d.moves:
			acts[movement.kind]=int(acts.get(movement.kind,0))+1
		for secret in d.secrets: check(_floor(secret),"supported side station %d"%i)
		print("Ch %d  %s  %d placed pieces (before instancing)  %d solids   %.2f m"%[i+1,m.title,d.segments,d.colliders,d.length])
		distance+=d.length
		gates+=d.gates.size()
		legs+=d.moves.size()
		# Save at gate one, leave the entire chapter, resume and check
		# official checkpoint inventory before continuing the fixture.
		if i in [12,17]:
			c._pickup_gear(d.gear[0].point)
			c._reach()
			tap(KEY_ESCAPE)
			c.back()
			tap(KEY_ENTER)
			await wait_frames(16)
			d=c.data
			check(c.index==i and game.current_gate==1 and game.player.global_position.distance_to(d.gates[0])<.25,"resumed on landing %d"%i)
			check(c.stock==d.gear[0].kind and c.taken==1,"restored inventory %d"%i)
		for secret in d.secrets: c._pickup(secret)
		check(a.count(i)==3,"three distinct echoes %d"%i)
		for g in range(game.current_gate,d.gates.size()): c._reach()
		check(game.phase=="chapter_done" and a.entries[i].completed,"conclude chapter %d"%i)
		if i<21:
			check(a.entries[i+1].unlocked and a.selected==i+1,"unlock next %d"%i)
			tap(KEY_ENTER)
			await wait_frames()
	check(distance>6870. and gates==132 and legs>300,"new campaign totals")
	for kind in ["skid","weave","twin","launch","charge","left","right","shutter","drop","rail","break","vault","slide","climb"]:
		check(acts.get(kind,0)>3,"mechanic "+kind)
	check(ui.info.outro==Story.COAST_END and a.total_clues()==66,"30/30 postal alternate ending")
	tap(KEY_ENTER)
	check(game.phase=="chapter_select" and ui.index==21 and ui.catalog[11].outro==Story.DAWN_END,"campaign returns and keeps earlier ending")
	tap(KEY_ESCAPE)
	check(game.phase=="menu" and game.city.is_inside_tree() and game.world.chapter_profile<0,"restored city")
	var verify:=Profile.new()
	verify.load_profile(base)
	check(verify.entries[21].completed and verify.entries[10].saved_gate==5 and verify.total_clues()==66,"new and old save round-trip")
	check(FileAccess.get_sha256(original)==sha,"Demo 2 bytes untouched")
	game.queue_free()
	await wait_frames()
	for file in [original,base,verify.path,verify.path+".prev",verify.path+".new",base.get_basename()+"-comfort.cfg"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("Postal totals: %.2f m  %d gates  %d legs  %s"%[distance,gates,legs,acts])
	print("Beta campaign lifecycle: ",checks-failed," passed, ",failed," failed")
	quit(int(failed>0))
