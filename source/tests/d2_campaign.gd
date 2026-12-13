extends SceneTree
## Lifecycle and mechanism fixtures. Respawn positions here isolate individual
## mechanics; d2_campaign_drive.gd separately runs every route without warps.
const Story:=preload("res://game/campaign/chronicle.gd")
const Profile:=preload("res://game/campaign/archive.gd")
const Keys:=preload("res://game/keybindings.gd")
const U:=Vector3.UP
var game
var c
var p
var ui
var passed:=0
var failed:=0
var base:="user://d2-stage-%d.cfg"%Time.get_ticks_usec()

func _initialize() -> void: call_deferred("_run")

func check(ok:bool,label:String) -> void:
	if ok:
		passed+=1
		print("PASS ",label)
	else:
		failed+=1
		printerr("FAIL ",label)

func tap(key:Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=down
		root.push_input(event)

func wait_ticks(n:=8) -> void:
	for i in n: await physics_frame

func stand(pos:Vector3,d:=Vector3.FORWARD) -> void:
	p.respawn(pos,d)
	await wait_ticks(10)

func _run() -> void:
	var legacy:=base.get_basename()+"-campaign-v4.cfg"
	var old:=ConfigFile.new()
	old.set_value("profile","version",4)
	old.set_value("profile","selected",1)
	old.set_value("profile","relay_best",263.25)
	old.set_value(Story.BOOK[0].id,"done",true)
	old.set_value(Story.BOOK[0].id,"mask",5)
	old.set_value(Story.BOOK[0].id,"best",38.27)
	old.set_value(Story.BOOK[0].id,"stars",3)
	old.set_value(Story.BOOK[1].id,"gate",2)
	old.set_value(Story.BOOK[1].id,"time",38.4)
	old.set_value(Story.BOOK[1].id,"supply","speed")
	old.set_value(Story.BOOK[1].id,"taken",1)
	old.save(legacy)
	var original:=FileAccess.get_sha256(legacy)
	game=load("res://main.tscn").instantiate()
	game._save_file=base
	root.add_child(game)
	c=game.campaign
	p=game.player
	ui=c.ui
	await wait_ticks()
	tap(KEY_B)
	await wait_ticks(3)
	var archive=c.archive
	var e:Dictionary=archive.entries[1]
	check(archive.entries.size()==22 and ui.index==1 and c.stage==null,"22 entries, old selection, no unused world")
	check(archive.path==base.get_basename()+"-campaign-v5b.cfg" and archive.relay_best==263.25,"separate save fallback preserves relay PB")
	check(archive.entries[0].stars==3 and archive.count(0)==2 and archive.entries[0].best==38.27,"V4 medals, clues, time")
	check(e.saved_gate==2 and e.supply=="speed" and e.taken==1 and e.seconds==38.4,"V4 suspended inventory")
	check(not archive.entries[8].unlocked and archive.entries[9].unlocked and not archive.entries[10].unlocked and not archive.entries[11].unlocked,"new entry independent, 11 and 12 sequential")
	check(ui._under(ui._actions().master.get_center())=="master","third page mouse hit target")
	tap(KEY_PAGEUP)
	tap(KEY_PAGEUP)
	tap(KEY_PAGEUP)
	check(ui._master_page() and ui.index==9,"page-up wraps to high chapters")
	for i in range(9,12): check(ui._under(ui._card(i).get_center())=="card%d"%i,"card hit %d"%(i+1))
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	tap(KEY_X)
	check(ui.index==10 and game.phase=="chapter_select" and c.stage==null,"cannot replay or launch a locked chapter")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(ui.index==11 and game.phase=="chapter_select","locked summit")
	tap(KEY_PAGEDOWN)
	tap(KEY_PAGEDOWN)
	tap(KEY_PAGEDOWN)
	check(ui.index==0,"page-down wraps")
	tap(KEY_0)
	tap(KEY_ENTER)
	await wait_ticks(10)
	check(c.index==9 and game.phase=="play" and not game.city.is_inside_tree(),"B, 0, Enter entry point")
	if game.phase!="play": quit(1); return
	for i in range(9,12):
		var data:Dictionary=c.data
		check(data.gates.size()==i+3 and data.secrets.size()==3 and data.moves.size()==[29,32,34][i-9],"chapter %d route metadata"%(i+1))
		check(data.gear.size()>=10 and data.gear.size()<=16 and data.gear.size()==c.beacons.supplies.size(),"chapter %d pickup slots fit save mask"%(i+1))
		for spot in data.secrets:
			check(_floor(spot),"chapter %d side station landing"%(i+1))
		for g in data.gates.size():
			check(_floor(data.gates[g]),"chapter %d supported gate %d"%[i+1,g+1])
		match i:
			9: await _chips()
			10: await _doors()
			11: await _plates()
		await _close_chapter(i)
		if i<11:
			check(archive.entries[i+1].unlocked and (i==10 or not archive.entries[11].unlocked),"open next only")
			tap(KEY_ENTER)
			await wait_ticks(11)
			check(c.index==i+1 and game.phase=="play" and c._pin.is_empty(),"new chapter, no stale field anchor")
	check(archive.total_clues()-archive.total_clues(9)==9 and archive.total_clues(9)==2,"independent 9/9 without old 27")
	check(ui.info.outro==Story.DAWN_END,"high archive alternate ending")
	tap(KEY_ENTER)
	check(game.phase=="chapter_select" and ui.index==11,"summit returns to selector")
	tap(KEY_0)
	tap(KEY_X)
	await wait_ticks()
	check(c.stock.is_empty() and c.beacons.supplies[0].visible and not c.beacons.supplies[1].visible,"no useless lenses after 3/3; other slots remain stable")
	for i in c.data.gear.size():
		if c.data.gear[i].kind=="lens": check(bool(c.taken&(1<<i)) and not c.beacons.supplies[i].visible,"retired lens %d"%i)
	tap(KEY_ESCAPE)
	c.back()
	tap(KEY_ESCAPE)
	await wait_ticks(3)
	check(not c.active and game.phase=="menu" and game.city.is_inside_tree() and c.data.is_empty(),"city retained, world released")
	var disk:=Profile.new()
	disk.load_profile(base)
	check(disk.entries[11].completed and disk.count(11)==3 and disk.entries[1].saved_gate==2,"old + new save round trip")
	check(FileAccess.get_sha256(legacy)==original,"V4 profile byte-identical")
	Keys.install(Keys.DEFAULTS)
	game.queue_free()
	await wait_ticks(3)
	for path in [base,legacy,disk.path,disk.path+".prev",disk.path+".new",base.get_basename()+"-comfort.cfg"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("Demo 2 campaign lifecycle: ",passed," passed, ",failed," failed")
	quit(int(failed>0))

func _floor(pos:Vector3) -> bool:
	var hit:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos+U*.16,pos-U*.46,1))
	return not hit.is_empty() and hit.normal.y>.97 and not hit.collider.is_in_group("breakaway")

func _walk_to_box() -> void:
	Input.action_press("forward")
	await wait_ticks(29)
	Input.action_release("forward")
	await wait_ticks(17)

func _chips() -> void:
	await _walk_to_box()
	check(c.stock=="step" and c.taken==1 and not c.beacons.supplies[0].visible,"walk into an air chip")
	tap(KEY_G)
	check(c.stock=="step" and c._message.contains("最高点"),"no ground use")
	tap(KEY_ESCAPE)
	tap(KEY_G)
	check(game.phase=="pause" and c.stock=="step","paused inventory locked")
	tap(KEY_ESCAPE)
	var remap:=Keys.DEFAULTS.duplicate()
	remap[Keys.ACTIONS.find("gear")]=KEY_Z
	Keys.install(remap)
	c.refresh_key_help()
	check(c._map_hint("按 G 使用")=="按 Z 使用","chapter text follows gear binding")
	Input.action_press("jump")
	await wait_ticks(3)
	Input.action_release("jump")
	tap(KEY_Z)
	check(c.stock=="step" and p.velocity.y>4.,"premature press preserves chip")
	await wait_ticks(19)
	tap(KEY_G)
	check(c.stock=="step" and p.velocity.y<2.,"obsolete gear key does nothing")
	tap(KEY_Z)
	check(c.stock.is_empty() and p.velocity.y>5. and not p.is_on_floor(),"real apex air step")
	Keys.install(Keys.DEFAULTS)
	tap(KEY_R)
	await wait_ticks(12)
	check(c.stock.is_empty() and c.taken==0 and c.beacons.supplies[0].visible,"reset restores first crate")
	await stand(c.data.gear[1].point)
	check(c.stock=="lens" and ui.info.has("clue_points") and ui.info.lens_reach==12.,"lens radar active")
	tap(KEY_G)
	check(c.stock=="lens" and c.archive.count(9)==0,"too far, lens not wasted")
	await stand(c.data.route[2])
	tap(KEY_G)
	await wait_ticks(2)
	check(c.stock.is_empty() and c.archive.count(9)==1 and not c.beacons.clues[0].visible,"one same-level echo from 9.82 m")
	tap(KEY_R)
	await wait_ticks(10)
	check(c.archive.count(9)==1 and not c.beacons.clues[0].visible,"echo survives retry")
	await stand(c.data.gear[2].point)
	await stand(c.data.gates[0])
	check(c.stock=="pin" and game.current_gate==1 and c.archive.entries[9].supply=="pin","checkpoint commits pin")
	tap(KEY_G)
	check(not c._pin.is_empty() and c.stock.is_empty(),"pin placed")
	tap(KEY_ESCAPE)
	c.back()
	tap(KEY_ENTER)
	await wait_ticks(12)
	check(c._pin.is_empty() and c.stock=="pin" and c.taken==4 and game.current_gate==1,"re-enter restores official snapshot only")
	tap(KEY_R)
	await wait_ticks(12)
	check(c.stock=="pin" and not c.beacons.supplies[2].visible and c.taken==4,"no duplicate charge after manual retry")

func _doors() -> void:
	var rig=c.data.rig
	check(rig.shutters.size()==5 and rig.breaks.is_empty(),"five mechanical doors")
	await _walk_to_box()
	check(c.stock=="pin","walk into pin")
	Input.action_press("jump")
	await wait_ticks(6)
	Input.action_release("jump")
	tap(KEY_G)
	check(c.stock=="pin" and c._pin.is_empty(),"no anchor in air")
	await wait_ticks(56)
	var anchor:Vector3=p.global_position
	tap(KEY_G)
	check(c.stock.is_empty() and not c._pin.is_empty() and c.beacons._anchor_marker.visible,"flat ground anchor marker")
	p.respawn(c.data.spawn-U*14.)
	await wait_ticks(15)
	check(c._pin.is_empty() and p.global_position.distance_to(anchor)<.13 and not c.beacons._anchor_marker.visible,"fall consumes one temporary anchor")
	await wait_ticks(24)
	p.respawn(c.data.spawn-U*14.)
	await wait_ticks(14)
	check(p.global_position.distance_to(c.data.spawn)<.16 and c.taken==0,"second fall returns to actual checkpoint")
	await _walk_to_box()
	tap(KEY_G)
	tap(KEY_R)
	await wait_ticks(12)
	check(c._pin.is_empty() and p.global_position.distance_to(c.data.spawn)<.16 and c.stock.is_empty(),"manual R bypasses field pin")
	await _walk_to_box()
	var clock:float=rig._clock
	var door:Dictionary=rig.shutters[0]
	var pos:Vector3=door.body.position
	var hand:Basis=rig.rotors[0].node.basis
	tap(KEY_ESCAPE)
	await wait_ticks(60)
	check(rig._clock==clock and door.body.position==pos and rig.rotors[0].node.basis==hand,"pause freezes shutter and clock face")
	tap(KEY_ESCAPE)
	await wait_ticks(19)
	check(rig._clock>clock and not rig.rotors[0].node.basis.is_equal_approx(hand),"resume restores mechanism clock")
	var lo:=[4.,4.,4.,4.,4.]
	var hi:=[0.,0.,0.,0.,0.]
	var synced:=true
	for n in 290:
		await physics_frame
		for i in 5:
			var gate:Dictionary=rig.shutters[i]
			lo[i]=minf(lo[i],gate.base)
			hi[i]=maxf(hi[i],gate.base)
			if (gate.strip.material_override==rig._lime)!=(gate.base>=1.97): synced=false
	check(synced,"all shutter indicators match measured clearance")
	for i in 5:
		check(absf(lo[i]-1.18)<.01 and hi[i]>2.8,"door %d allows both low and full-height passages"%(i+1))
	for n in 300:
		if door.base>2.72: break
		await physics_frame
	await stand(door.at+U*.08,door.dir)
	tap(KEY_G)
	check(c.stock=="pin" and c._pin.is_empty(),"no anchor under an open but moving hatch")
	await wait_ticks(292)
	check(door.base>2.66 and p.is_on_floor() and p.global_position.distance_to(door.at)<.15,"pressure interlock cannot crush standing player")
	await stand(c.data.spawn)
	for n in 295:
		if door.base<1.2: break
		await physics_frame
	check(door.base<1.2,"door closes after exit")

func _plates() -> void:
	var rig=c.data.rig
	check(rig.breaks.size()==5 and rig.shutters.is_empty(),"five timed red decks")
	var tile:Dictionary=rig.breaks[0]
	var starting:float=rig._clock
	await wait_ticks(69)
	check(rig._clock>starting and tile.time<0. and not tile.gone,"no timed collapse at a distance")
	await stand(c.data.gear[2].point)
	check(c.stock=="pin","pin available before first red deck")
	await stand(tile.at+U*.055,tile.dir)
	tap(KEY_G)
	check(c.stock=="pin" and c._pin.is_empty(),"pin denied on unstable floor")
	check(tile.time>0. and rig.warning>0. and c._info().hint.contains("红板"),"contact starts warning")
	var stamp:float=tile.time
	tap(KEY_ESCAPE)
	await wait_ticks(82)
	check(tile.time==stamp and not tile.gone and tile.body.collision_layer==1,"pause freezes plate timer and collision")
	tap(KEY_ESCAPE)
	p.respawn(c.data.route[5])
	await wait_ticks(140)
	check(tile.gone and tile.body.collision_layer==0 and not tile.skin.visible,"abandoned plate collapses and clears collision")
	tap(KEY_R)
	await wait_ticks(10)
	check(tile.time<0. and tile.body.collision_layer==1 and tile.skin.visible and not tile.gone,"R rearms breakaway")
	check(c.stock.is_empty() and c.beacons.supplies[2].visible,"reset restores uncommitted pin")
	await stand(c.data.gates[0])
	var old:int=game._total_falls
	await stand(tile.at+U*.055,tile.dir)
	await wait_ticks(125)
	check(game._total_falls==old+1 and p.global_position.distance_to(game.checkpoint)<.15,"standing still falls to real checkpoint")
	check(tile.time<0. and tile.body.collision_layer==1 and tile.skin.visible,"checkpoint recovery rearms plate")
	for other in rig.breaks:
		check(other.ttl>=.82 and other.length<other.ttl*9.2 and other.body.is_in_group("breakaway"),"full sprint has time margin on "+str(other.body.name))

func _close_chapter(i:int) -> void:
	for j in c.data.secrets.size():
		if int(c.archive.entries[i].mask)&(1<<j): continue
		await stand(c.data.secrets[j])
	check(c.archive.count(i)==3,"all three archive entries %d"%(i+1))
	for j in range(game.current_gate,c.data.gates.size()):
		await stand(c.data.gates[j])
	check(game.phase=="chapter_done" and c.archive.entries[i].completed,"completed %d"%(i+1))
