extends "res://tests/v64_harbor_case.gd"
## No player position, speed or flag writes at any point. Use -- short to
## fall short of the pump roof first, then regain the intake without reset.
## -- request for the fishmongers before talking to the ferry master.
## -- north for the gentler street and roof approach; add deliver to finish.
## -- request short deliver revisit to return in person and verify that
## the same box is still marked as repaired after a district transition.
## Prefix that run with boat to complete the entire rescue errand first,
## traverse the repaired gangway, then continue directly to the ice house.
func _boat_errand():
	var cold=w.find_child("Power2_FirstCatch",true,false)
	var first=w.find_child("Relief_Locker",true,false)
	var second=w.find_child("Power1_Rescue",true,false)
	_test(is_instance_valid(cold) and is_instance_valid(first) and is_instance_valid(second),"Physical props loaded")
	if not cold or not first or not second:stopped=true;return
	_test(first.visible and not second.visible and not cold.visible,"New save: one ring, no refrigerated order")
	await _walk([[-1,11],[-27.,11],[-28.35,7.35],[-33.6,-.35],[-37.51,-4.91],[-39.24,-13.]])
	await _leg("optional_npc")
	if stopped:return
	_aim(w.anchors.optional_npc-p.position)
	await _f(21)
	_test(s._near=="optional_npc","Find the lifesaver")
	await _tap(KEY_ENTER,24)
	_test(s.flow=="dialog","Request for rescue equipment")
	await _tap(KEY_ENTER,24)
	_test(s.flow=="play" and s.nav.current()=="optional_a","Accept the boat request without the main story")
	if s.flow!="play":stopped=true;return
	await _walk([[-39.24,-13.],[-42.7,-9.45],[-52.,-11.],[-107.,-11.],[-132.,-14.],[-146.,-45.]])
	await _leg("optional_a",[15.5,9.94],true)
	await _talk("optional_a")
	_test(first.visible and not second.visible and (int(s.marks[1][1])&1)!=0,"The spare is in hand but still missing from the hull")
	if stopped:return
	await _leg(Vector3(-132,0,-14),[60.2],false,true)
	await _courier([[-107,-11],[-52,-11],[-42.7,-9.45],[-33.6,-.35],[-28.35,7.35],[-9.45,15.05],[-6.2,18.42],[-2.6,36.21],[4,39]])
	if stopped:return
	await _leg("optional_b",[9.84],true)
	await _talk("optional_b")
	_test(first.visible and second.visible and (int(s.marks[1][1])&4)!=0,"Now two rings, docking bridge extended")
	await _leg(Vector3(4.,0.,39.))
	if stopped:return
	await _walk([[-2.6,36.21],[-6.2,18.42]])
	if stopped:return

func _run():
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-filter-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	await _tap(KEY_F5)
	s=game.story
	_test(s.flow=="shelf","F5 opened the district list")
	s.travel(1)
	await _f(68)
	p=game.player
	w=s.stage
	if not is_instance_valid(w) or s.flow!="play":
		print("LOADING FAILED")
		quit(4)
		return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	if "boat" in flags:
		await _boat_errand()
		if stopped:quit(1);return
	if "request" in flags or "boat" in flags:
		await _walk([[.43,11.78],[14.91,11.94]])
		await _leg("optional_npc2")
		if stopped:quit(1);return
		_aim(w.anchors.optional_npc2-p.position)
		await _f(21)
		_test(s._near=="optional_npc2","Find the dock worker")
		await _tap(KEY_ENTER,24)
		_test(s.flow=="dialog","Request for the fishmongers")
		await _tap(KEY_ENTER,24)
		_test(s.flow=="play" and s.nav.current()=="optional2_a","Accept the cold room request without the main story")
		if s.flow!="play":quit(1);return
		await _walk([[14.91,11.94],[2.03,11.72]])
	else:
		await _leg("coordinator");await _talk("coordinator")
		s.nav.focus("optional2_a",w.anchors.optional2_a)
	_test(s.nav.advise("optional2_a").via_name=="鱼档近路","Shortcut on the inner quay before crossing")
	if "north" in flags:
		await _walk([[.76,-4.54],[0.,-40.4]])
		s.nav.pin_access()
		_test(s.nav.current()=="@via" and s.nav.title("@via")=="修理房北坡","Street entrance offered beyond the bridge")
		await _walk([[-4.12,-40.38],[-4.12,-62.5],[-10.386,-61.88]])
		_test(s.nav.current()=="optional2_a","Walking to entry restores the pump bearing")
		await _leg(Vector3(-10.386,4.738,-48.))
		await _leg("optional2_a",[9.71],true)
	else:
		s.nav.pin_access()
		_test(s.nav.current()=="@via" and s.nav.title("@via")=="鱼档近路","Shortcut named and pinned")
		await _walk([[.76,-4.54],[9.61,-7.81]])
		_test(s.nav.current()=="optional2_a","Leave the entrance marker for the roof")
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(9.61,.67,-16.474),Vector3(9.61,2.51,-16.474),1)
		var lintel:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(ray)
		_test(not lintel.is_empty() and absf(lintel.position.y-1.25)<.01,"Real vent clearance")
		var lift0:=Vector3(9.61,1.445,-26.95)
		await _leg(lift0,[8.04],true,false,-100.,[13.33,8.82])
		_test(actions.has("滑铲接跳"), "Slide into the pump")
		if "short" in flags and not stopped:
			# Miss the clifftop approach: steering toward the bridge and folding
			# too early puts the player on the busy lower quay. Keep playing
			# from that exact spot; never respawn or edit the story state.
			var prior=int(s.marks[1][2])
			await _well_elevator(Vector3(.64,0.,-39.6),5.5,12.25)
			var tick:=Engine.get_physics_frames()
			_test(int(s.marks[1][2])==prior and p.position.y<.12,"No receipt for the nearby lower lane")
			s.nav.pin_access()
			_test(s.nav.title("@via")=="修理房北坡","The street offers the alternate entrance")
			await _walk([[0.,-19.81],[1.655,-9.059],[4.23,-7.75],[9.61,-7.81]])
			_test(s.nav.current()=="@via" and s.nav.title("@via")=="修理房北坡","Manual entrance holds even at the fast chute")
			s.nav.reset()
			await _leg(lift0,[8.04],true,false,-100.,[13.33,8.82])
			print("RECOVERY LOOP: %.2f s"%[(Engine.get_physics_frames()-tick)/60.])
		if not stopped:
			await _well_elevator(Vector3(4.,5.7,-48.),12.86,9.85)
	if not stopped:
		await _talk("optional2_a")
		_test((int(s.marks[1][2])&1)!=0,"Acquired fuse from roof")
	if not stopped and "deliver" in flags:
		var receipt=w.find_child("Power2_FirstCatch",true,false)
		_test(is_instance_valid(receipt) and not receipt.visible,"Catch not posted before repair")
		await _leg(Vector3(32,0,-38),[27.4],false,true,5.9)
		await _courier([[33.8,-46.3],[40.25,-46.2],[52.15,-35.35],[64.84,-33.8],[75.25,-7.35],[76.3,-6.3],[94.5,-2.21],[95.55,-.7],[112.35,43.75],[113.4,44.8],[144,54]])
		await _leg("optional2_b",[10.31],true,false,-100.,[35.75,30.75])
		await _talk("optional2_b")
		_test(not stopped and (int(s.marks[1][2])&4)!=0 and is_instance_valid(receipt) and receipt.visible,"Power restored, first crate posted")
	if "revisit" in flags and "deliver" in flags and not stopped:
		await _leg(Vector3(133.741,4.222,70.203),[30.2],false,true,6.42)
		await _leg(Vector3(133.741,0.,54.))
		await _walk([[113.4,44.8],[112.35,43.75],[95.55,-.70],[94.5,-2.21],[76.3,-6.3],[74.,16.38],[45.78,16.32],[36.,14.],[14.91,11.94],[2.03,11.72],[.76,-4.54],[9.61,-7.81],[11.57,-8.05]])
		if not stopped:
			_aim(w.anchors.local1-p.position)
			await _f(20)
			_test(s._near=="local1","Return to the fishmonger")
			await _tap(KEY_ENTER,23)
			var replied:=false
			for speaker in s.ui.find_children("*","Label",true,false):
				if speaker.visible and speaker.text==s.data().npcs.local1.done:replied=true
			_test(s.flow=="dialog" and replied,"Fishmonger remembers the delivery")
			await _tap(KEY_ESCAPE)
			await _f(43)
			s.show_shelf()
			s.travel(0)
			await _f(75)
			s.show_shelf()
			s.travel(1)
			await _f(83)
			w=s.stage
			if "boat" in flags:
				var fitted=w.find_child("Power1_Rescue",true,false)
				_test(is_instance_valid(fitted) and fitted.visible and (int(s.marks[1][1])&4)!=0,"Lifeboat still ready")
			var changed=w.find_child("Power2_FirstCatch",true,false)
			_test((int(s.marks[1][2])&4)!=0 and is_instance_valid(changed) and changed.visible,"Visible crate survives leaving port")
	print("RESULT ",checks-errors,"/",checks,"  %.1f m  "%meters,actions)
	quit(1 if errors else 0)
