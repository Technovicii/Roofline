extends SceneTree
## Real-input stress route for 逆风之城. The route book is consulted only
## to choose steering and input times. The normal capsule still has to
## traverse the level; the game receives ordinary key/button events.
## No checkpoint writes, saved route injection, avatar repositioning, clock
## manipulation, or direct story commands. A test profile is used for saves.
## Godot 4.5.1: --headless --fixed-fps 60 --script tests/v61_journey.gd
## Example flag sets, following the Godot -- separator:
##   --east --views --tapes              all views, all tapes, normal bridge
##   --stress --retry                    recovery paths, north handoff
##   --fast --east --stress --retry      upper paths, east handoff
##   --minimal --statement=1             skip optional visits
## Also: --until=1 for just chapters 00–01; --trace for motion details.
## --stress: purposeful failure, R, glide overshoot, early Return, Tab visit,
## standing at a witness, closing/reloading a checkpoint and bridge fallback.
## --views: choose the raised lines, stop on all seven compasses, then check
## availability without altering the diary or the player's position.
## --retry: test the race clock retry, a cooled meal, and crossing the
## wrong handoff lane before returning to the correct choice via Tab.
## --tapes: after the finale walk all seven side approaches, play each tape,
## and recheck the cassette library through menus. --alt-tapes takes the
## alternate junctions at 海边潮汐塔, 云海眺望台 and 吊装平台 instead.
## --shots=/some/dir uses the live game camera and a rendered Godot viewport.
var g
var d
var p
var pressed := {}
var checks := 0
var errors := 0
var plan := []
var next := 0
var tag := ""
var guard := -1
var total := 0.
var max_y := -100.
var x_min := 0.
var x_max := 0.
var low_hold := -1.
var grab_hold := -1.
var glide_hold := -1.
var fast := false
var east := false
var stress := false
var trace := false
var last_chapter := 9
var shot_dir := ""
var shot_keys := {}
var events := {}
var test_glide := false
var missed_open := false
var buffered_open := false
var opened_after_fall := false
var done_reload := false
var manual_reset := false
var forced_drop := false
var branch_drop := false
var tried_g := false
var saw_glide := false
var saw_tether := false
var laps := 0
var samples := 0
var views := false
var revisit := false
var steady := false
var waited := 0
var waiting_view := -1
var start_view := 0
var view_mask := 0
var glide_past := false
var keypress_talks := 0
var zone_crest := Vector3.INF
var tapes := false
var minimal := false
var statement := 3
var tape_meters:=0.
var retry := false
var retried := false
var reheated := false
var cargo_return := false
var alt_tapes := false
var last_x := 0.
var last_y := 0.
var last_z := 0.
var last_fault := 0
var blocked := 0
var beat_key := ""
var shot_pending := ""

func _initialize() -> void:
	_run.call_deferred()

func _assert(ok: bool, msg: String) -> void:
	checks += 1
	if not ok: errors += 1
	print("PASS " if ok else "FAIL ",msg)

func _event(name: String) -> void:
	events[name] = events.get(name,0)+1
	if trace: print("ACTION ",name," ",p.position," ",p.state)

func _key(k: Key, down:=true) -> void:
	if pressed.get(k,false)==down: return
	pressed[k] = down
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	e.shift_pressed=k==KEY_SHIFT and down
	e.ctrl_pressed=k==KEY_CTRL and down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k)
	_key(k,false)

func _release() -> void:
	for k in pressed.keys():
		if pressed[k]: _key(k,false)
	low_hold=-1.
	grab_hold=-1.
	glide_hold=-1.

func _step(n:=2) -> void:
	for i in n: await physics_frame

func _click(pt: Vector2) -> void:
	var move:=InputEventMouseMotion.new()
	move.position=pt
	move.global_position=pt
	root.push_input(move,true)
	for on in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pt
		e.global_position=pt
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=on
		root.push_input(e,true)
	await _step(3)

func _hit(id: String) -> void:
	if not d.ui.area.has(id):
		_assert(false,"rendered item missing: "+id)
		return
	var rect: Rect2=d.ui.area[id]
	var world: Transform2D=d.ui.sheet.get_global_transform_with_canvas()
	await _click(world*rect.get_center())

func _say(msg: String) -> void:
	print(msg," ",d.chapter,".",d.part," ",d.flow," slot=",d.post," done=",d.done," available=",d.available," target=",d.target_slot," xyz=",p.position," v=",p.velocity," state=",p.state," faults=",d.faults)

func _wait_tap(k: Key,ticks:=3) -> void:
	_tap(k)
	await _step(ticks)

func _select(id: String) -> void:
	# Navigate the same ordered items that the story UI paints. No command()
	# shortcuts, so modal capture, focus, and controller routing are exercised.
	var j: int=d.options().find(id)
	if j<0:
		_assert(false,"missing key action "+id+" in "+d.flow)
		return
	var limit: int=d.options().size()
	for i in limit:
		if d.focus==j:break
		await _wait_tap(KEY_DOWN)
	await _wait_tap(KEY_ENTER)

func _grab_frame(key: String) -> void:
	if shot_dir.is_empty() or shot_keys.has(key): return
	shot_keys[key]=true
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img:=root.get_texture().get_image()
	var success:=img!=null and not img.is_empty() and img.save_jpg(shot_dir.path_join(key+".jpg"),.96)==OK
	_assert(success,"native screenshot "+key)
	if success: print("FRAME ",key," ",img.get_size()," ",p.position," ",p.state," ",d.flow)

func _draw_shot() -> void:
	if shot_pending=="": return
	var frame:=shot_pending
	shot_pending=""
	_grab_frame(frame)

func _at(key: String) -> void:
	if shot_dir.is_empty() or shot_keys.has(key): return
	shot_pending=key
	_draw_shot.call_deferred()

func _open() -> void:
	if not shot_dir.is_empty():
		_grab_frame("00-title")
		var b: Button=g.hud.story_button
		await _click(b.get_global_transform_with_canvas()*(b.size*.5))
		_assert(d.active and d.flow=="shelf","visible 04 menu card via mouse")
		if not d.active: return
		await _step(3)
		_grab_frame("01-shelf")
		await _hit("archive")
		_assert(d.flow=="archive","click saved journal")
		_grab_frame("02-archive")
		await _hit("back")
		await _wait_tap(KEY_ESCAPE)
		_assert(g.phase=="menu","mouse navigation returns to title")
	await _wait_tap(KEY_F5,5)
	_assert(d.active and d.flow=="shelf" and d.unlocked==0,"F5 opens empty private profile")
	if not d.active or errors>0: return
	if not shot_dir.is_empty():
		_grab_frame("03-F5")
		await _hit("start")
	else:
		await _wait_tap(KEY_ENTER)
	_assert(d.flow=="talk" and d.chapter==0,"start prologue")
	if not shot_dir.is_empty():
		_grab_frame("04-prologue")
		await _hit("next")
		_assert(d.line_no==1,"dialogue advances one line per mouse click")
	if stress:
		await _wait_tap(KEY_ESCAPE)
		_assert(d.flow=="pause","pause during dialogue")
		await _wait_tap(KEY_ESCAPE)
		_assert(d.flow=="talk","resume same dialogue")
	for i in 20:
		if d.flow!="talk": break
		await _wait_tap(KEY_ENTER)
	_assert(d.flow=="play" and p.camera.current and not paused,"live camera and capsule")
	if stress:
		await _wait_tap(KEY_F1)
		_assert(g.phase=="guide" and paused,"F1 pauses")
		await _wait_tap(KEY_ESCAPE)
		_assert(g.phase=="play" and not paused,"Esc restores parkour")
		await _wait_tap(KEY_TAB)
		_assert(d.flow=="journal" and paused,"Tab opens journal")
		_grab_frame("05-journal")
		await _wait_tap(KEY_TAB)
		_assert(d.flow=="play" and not paused,"journal closes")
		await _wait_tap(KEY_F2)
		_assert(not d.ui.visible,"F2 hides HUD")
		await _wait_tap(KEY_F2)
		_assert(d.ui.visible,"F2 restores HUD")
		await _wait_tap(KEY_V)
		_assert(p.first_person,"V first person")
		_grab_frame("06-firstperson")
		await _wait_tap(KEY_V)
		_assert(not p.first_person,"V third person")
	_grab_frame("07-rooftop")

func _reload() -> void:
	_release()
	var z: int=d.post
	var evidence: int=d.done
	await _wait_tap(KEY_ESCAPE)
	_assert(d.flow=="pause","pause at first evidence")
	if not shot_dir.is_empty():
		_grab_frame("11-pause")
		await _hit("menu")
	else:
		await _select("menu")
	_assert(g.phase=="menu" and not d.active,"return to city from pause")
	if errors>0: return
	await _wait_tap(KEY_F5)
	_assert(d.flow=="shelf" and d.can_continue(0),"story shelf retains progress")
	await _wait_tap(KEY_ENTER,7)
	_assert(d.flow=="play" and d.done==evidence and d.post==z and absf(p.position.z+float(z)*40.)<.44,"reload evidence and grounded checkpoint through F5")
	done_reload=true
	tag=""
	_grab_frame("12-resume")

func _route(id: String) -> void:
	tag=id
	var high: bool=east if d.chapter==7 and d.part==1 else fast
	if stress and d.chapter==0 and not forced_drop: high=false
	if retry and d.chapter==7 and d.part==1 and not cargo_return: high=not east
	if d.wander: high=d.part==4
	plan=d.stage.route_path(high)
	zone_crest=d.stage.crest()
	next=0
	var z: float=-p.position.z
	while next<plan.size() and float(plan[next][0])<z-.15: next+=1
	guard=Engine.get_physics_frames()
	blocked=0
	last_fault=d.faults
	last_x=p.position.x
	last_y=p.position.y
	last_z=z
	_release()
	print("PLAN ",tag," x",plan.size()," fast=",high," start=",z," resuming mark ",next)
	if trace:print(plan)

func _wanted(z: float) -> float:
	if plan.is_empty(): return 0.
	var start:=0
	while start+1<plan.size() and float(plan[start+1][0])<=z: start+=1
	if start+1>=plan.size(): return float(plan[-1][1])
	var a: Array=plan[start]
	var b: Array=plan[start+1]
	return lerpf(float(a[1]),float(b[1]),clampf((z-float(a[0]))/maxf(.005,float(b[0])-float(a[0])),0.,1.))

func _mark(which: String, z: float) -> void:
	if trace and not which.is_empty(): _say("KEY "+which)
	match which:
		"jump":
			_key(KEY_C,false)
			_key(KEY_SPACE,false)
			_tap(KEY_SPACE)
		"glide":
			_key(KEY_C,false)
			_key(KEY_SPACE,true)
			glide_hold=256.
		"release":
			glide_hold=-1.
			_key(KEY_SPACE,false)
		"slide":
			_key(KEY_SPACE,false)
			_key(KEY_C,true)
			low_hold=z+4.25
		"climb","vault","grab":
			_key(KEY_E,true)
			grab_hold=z+2.92
		"pull","hook","gear":
			_tap(KEY_G)
			saw_tether=saw_tether or d.stage.reel>0.
		"roll":
			_key(KEY_C)
			low_hold=z+2.
		"", "run": pass
		_: _assert(false,"Unknown action: "+which)

func _next_action(z: float) -> void:
	if pressed.get(KEY_SPACE,false) and z>glide_hold: _key(KEY_SPACE,false)
	if pressed.get(KEY_C,false) and z>low_hold: _key(KEY_C,false)
	if pressed.get(KEY_E,false) and z>grab_hold: _key(KEY_E,false)
	while next<plan.size() and z>=float(plan[next][0])-.02:
		var rec: Array=plan[next]
		next+=1
		var action:=str(rec[3])
		if action=="hook" and not d.stage.bridge_down:continue
		_mark(action,float(rec[0]))
	if p.state=="hang" and p._hang_time>.105:
		_key(KEY_E,false)
		_key(KEY_SPACE,true)
		glide_hold=z+.1
	if p.state=="climb" or p.state=="vault": _key(KEY_E,false)
	if d.stage.bridge_down and z>=209.18 and z<225.5:
		if not tried_g:
			if d.stage.reel<=0.: _tap(KEY_G)
			tried_g=true
			saw_tether=saw_tether or d.stage.reel>0.
		_key(KEY_SPACE,true)
		glide_hold=225.5
	if d.stage.soaring: saw_glide=true

func _pad(z: float) -> void:
	if d.wander: return
	if minimal and d.chapter in [6,7] and d.part==0 and d.available<80: return
	if retry and d.chapter==7 and d.part==1 and not cargo_return: return
	# One press before the first market prompt, then leave Enter alone.
	if stress and d.chapter==1 and d.done==0 and z>=33.80 and not missed_open:
		missed_open=true
		_say("EARLY KEY")
		_tap(KEY_ENTER)
	if d.available==82 and d.chapter==6 and z<240.: return
	if d.available>=0 and d.flow=="play":
		if stress and d.chapter==1:
			if d.done==0 and missed_open: return
			if d.available==1 and not revisit: return
			if d.available==2 and not steady: return
		if d.available==83 and not branch_drop:return
		_tap(KEY_ENTER)
	if stress and d.chapter==1 and d.done==0 and z>48.:
		_assert(false,"early Enter missed witness")

func _drive(z: float) -> void:
	_key(KEY_W)
	_key(KEY_SHIFT,not p.sprint_enabled())
	var next_x:=_wanted(z+maxf(0.,-p.velocity.z)*.082)
	var dx: float=next_x-p.position.x-p.velocity.x*.085
	_key(KEY_A,dx<-.19)
	_key(KEY_D,dx>.19)
	if stress and d.chapter==0 and not forced_drop:
		# Intentionally fail the opening gap. R and fall boundaries must
		# lead to usable real checkpoints instead of advancing evidence.
		if z>35.:
			_assert(false,"missed jump has no effect")
		return
	if stress and d.chapter==7 and d.part==1 and z>204. and not branch_drop:
		_key(KEY_SPACE,false)
		_key(KEY_G,false)
		if z>228.:
			_assert(false,"missed bridge has no consequence")
		return
	_next_action(z)
	if stress and d.chapter==0 and d.done==0 and not test_glide and z>=73.35 and z<75.20 and p.is_on_floor():
		test_glide=true
		_key(KEY_SPACE,true)
		glide_hold=91.
		_say("HELD SPACE OVER CONTACT")
	if stress and d.chapter==0 and test_glide and d.done==0 and d.stage.soaring and z>74.9 and z<84.:
		glide_past=true
	_pad(z)

func _return_visit() -> void:
	_release()
	await _wait_tap(KEY_TAB)
	_assert(d.flow=="journal" and d.options().has("visit3") and not d.options().has("visit5"),"Tab only allows return to crossed evidence")
	if errors>0: return
	if not shot_dir.is_empty():
		_grab_frame("14b-lost-witness")
		await _hit("visit3")
	else: await _select("visit3")
	_assert(d.flow=="play" and d.post==3 and d.done==1 and absf(p.position.z+120.)<.6,"Tab return to observed but unfinished Old Station")
	revisit=true
	tag=""

func _stand(z: float) -> bool:
	if stress and d.chapter==1 and d.done==3 and z>198.52 and not steady:
		if waited==0:
			_release()
			_say("NO-KEY WITNESS")
		waited+=1
		if waited>100: _assert(false,"stationary greeting timeout")
		return true
	if not views or not zone_crest.is_finite():return false
	var id: int=d.stage.location
	if view_mask & (1<<id):return false
	var delta: float=-zone_crest.z-z
	if waiting_view<0 and delta<=1.27 and delta>=-1.4 and p.position.y>zone_crest.y-.18:
		waiting_view=id
		start_view=Engine.get_physics_frames()
		_release()
		_say("BRAKE FOR CREST")
	if waiting_view!=id:return false
	if g.story_outlooks.mask&(1<<id):
		view_mask|=1<<id
		_assert(g.story_outlooks.count()==d.count(view_mask),"stamp "+str(id)+" committed by actual landing")
		_say("STAMP")
		_at("30-stamp-%02d"%id)
		waiting_view=-1
		return true
	if Engine.get_physics_frames()-start_view>140:
		_say("CREST BLOCK")
		print("CREST AT ",zone_crest," delta ",delta," physical contact ",p.is_on_floor())
		_assert(false,"failed to stamp in time")
	if p.is_on_floor():
		# The salt pan coasts even after braking; step back onto its medallion.
		_key(KEY_S,(p.velocity.z<-.95 and delta<.35) or (delta<-.68 and p.velocity.z<4.7))
		_key(KEY_W,p.velocity.z>1.0 and delta>-.68)
	return true

func _game_shots(z: float) -> void:
	if shot_dir.is_empty():return
	if d.chapter==0 and d.done==0:
		if z>8.7: _at("08-roof-edge")
		if z>14.8 and z<20. and p.position.y>.93: _at("09-leap")
		if z>=79. and z<81. and d.stage.soaring: _at("10-breakfast-glide")
	if d.chapter==0 and z>=103.: _at("13-market")
	if p.state=="hang" and p._hang_time>.05: _at("26-grip")
	if p.state=="wallrun": _at("27-wallrun")
	if p.state=="slide": _at("28-slide")
	if d.chapter==2 and z>83. and z<87.: _at("29-sprint-start")
	if d.chapter==2 and z>102. and z<107.: _at("29b-sprint-jump")
	if d.chapter==6 and z>179. and z<183.: _at("31-special-delivery")
	if d.chapter==7 and d.part==1 and z>122. and z<124.: _at("32-cargo")
	if d.chapter==7 and d.part==1 and z>216. and z<218. and d.stage.reel>0.: _at("33-reel")
	if d.chapter==8 and z>=176. and z<180.: _at("34-city")
	if d.chapter==1 and z>=42. and z<69.: _at("14-investigation")
	if d.chapter==2 and z>=92.: _at("15-silverline")
	if d.chapter==3 and d.part==0 and z>=26.: _at("16-saltglass")
	if d.chapter==3 and d.part==1 and z>=26.: _at("17-school")
	if d.chapter==4 and z>=26.: _at("18-towers")
	if d.chapter==5 and z>=37.: _at("19-station")
	if d.chapter==6 and z>=64.: _at("20-highland")
	if d.chapter==7 and d.part==0 and z>=30.: _at("21-steel")
	if d.chapter==7 and d.part==1 and z>=215. and d.stage.soaring: _at("22-evacuation")
	if d.chapter==8 and z>=158.: _at("23-before-dawn")
	if d.chapter==9 and z>=97.: _at("24-return")

func _nonplay() -> void:
	_release()
	if d.flow=="finish":
		_say("CHAPTER COMPLETE")
		_assert(d.unlocked>=d.chapter+1,"next chapter "+str(d.unlocked))
		if d.chapter>=last_chapter:return
	if d.flow=="talk" and d.after=="beat":
		var fresh: String="%d.%d-%d"%[d.chapter,d.part,d.awaiting]
		if beat_key!=fresh:
			beat_key=fresh
			laps+=1
			_say("TALK")
			if d.chapter==1 and d.awaiting==0 and stress:
				buffered_open=missed_open
				keypress_talks+=1
			if d.chapter==1 and d.awaiting==2 and stress:
				steady=waited>=34
				_assert(steady,"stationary witness reached without any Enter key")
			if d.chapter==0 and d.awaiting==0 and stress:
				_assert(test_glide and glide_past,"held glide enters 80m landing and triggers dialogue")
				_grab_frame("10b-collected")
	var key: Key=KEY_ENTER
	if d.flow=="fork":
		_grab_frame("35-fork")
		key=KEY_2 if east else KEY_1
	if d.flow=="hearing":
		_grab_frame("36-hearing")
		key=[KEY_1,KEY_2,KEY_3][statement-1]
	if d.flow=="missing":
		_assert(false,"missing story scene")
		return
	await _wait_tap(key,3)

func _cassette(id: int) -> bool:
	# Find the actual lateral junction, then walk the steps and the full
	# gallery to each archived location. No direct collect() or shape tests.
	var turn: float=[200.,171.,119.,211.,84.55,87.60,239.20][id]
	if alt_tapes:
		turn=[173.,171.,119.,229.,84.55,54.4,239.2][id]
	var spot: Vector3=d.CACHE_POINTS[id]
	var fallen: int=d.faults
	var on_steps:=false
	var on_balcony:=false
	var jump_at: int=-1
	var gate: float=turn-1.20
	if not alt_tapes and id==3: gate=207.95
	if alt_tapes and id==0: gate=169.93
	var sent:=false
	var previous: Vector3=p.position
	for t in 3000:
		var delta: float=previous.distance_to(p.position)
		if delta<1.: tape_meters+=delta
		previous=p.position
		if d.faults!=fallen or d.flow!="play" or p.position.y< -1.3:
			_say("TAPE FALL")
			return false
		var z: float=-p.position.z
		if not on_steps and z<gate:
			_drive(z)
		else:
			if not on_steps:
				_release()
				if p.sprint_enabled(): _tap(KEY_SHIFT)
				on_steps=true
				_say("TAPE TURN")
			if d.available==80 and p.is_on_floor():
				_release()
				_say("TAPE ENTER")
				_grab_frame("40-tape-%02d"%id)
				await _wait_tap(KEY_ENTER)
				if d.flow!="talk" or d.after!="tape" or d.recorder.stream==null: return false
				if id==2: _grab_frame("41-salt-clip")
				if id==5: _grab_frame("41-hall-clip")
				var path: String=d.recorder.stream.resource_path
				var correct: bool=path.ends_with("/%02d.ogg"%id) and d.recorder.stream.get_length()>.5
				await _wait_tap(KEY_ENTER)
				return correct and d.flow=="play" and bool(d.heard&(1<<id))
			var dx: float=spot.x-p.position.x-p.velocity.x*.10
			if absf(p.position.x-spot.x)<.64 and p.is_on_floor(): on_balcony=true
			var dz: float=(-spot.z if on_balcony else turn)-z+p.velocity.z*.12
			if id==0 and alt_tapes and z>=171.13 and not sent:
				_tap(KEY_SPACE)
				sent=true
			if id==3 and not alt_tapes and z>=208.85 and not sent:
				_tap(KEY_SPACE)
				sent=true
			if id==5 and alt_tapes and not sent and p.position.x<=.62 and p.is_on_floor():
				_tap(KEY_SPACE)
				sent=true
			_key(KEY_W,dz>.22)
			_key(KEY_S,dz<-.22)
			_key(KEY_A,dx<-.23 and (absf(dz)<.65 or on_balcony or (not alt_tapes and id==3 and z>=208.42)))
			_key(KEY_D,dx>.23 and (absf(dz)<.65 or on_balcony or (not alt_tapes and id==3 and z>=208.42)))
			if absf(dx)>1. and absf(dz)<.62 and absf(p.velocity.x)<.05 and p.is_on_floor():
				if jump_at>=0 and t-jump_at>18:
					_tap(KEY_SPACE)
					jump_at=-1
				elif jump_at<0: jump_at=t
			else: jump_at=-1
			if trace and t%20==0: _say("TAPE SIDE")
		await _step(1)
	_say("TAPE STALL")
	return false

func _tape_rounds() -> void:
	await _wait_tap(KEY_ENTER)
	for i in 6:
		if d.flow!="talk":break
		await _wait_tap(KEY_ENTER)
	_assert(d.flow=="play" and d.wander and d.heard==0,"fresh autumn chapter starts without recordings")
	if not d.wander: return
	for id in 7:
		_release()
		await _wait_tap(KEY_TAB)
		if not shot_dir.is_empty():
			_grab_frame("39-travel")
			await _hit("route"+str(id))
		else: await _select("route"+str(id))
		if d.flow!="play" or d.part!=id:
			_assert(false,"Tab route "+str(id))
			return
		_route("Autumn "+str(id))
		var found: bool=await _cassette(id)
		_release()
		_assert(found,"tape %d at real gallery, correct audio resource"%id)
		for t in 180:
			if d.flow=="play" and p.is_on_floor(): break
			if d.flow=="talk": _tap(KEY_ENTER)
			await _step(1)
	_assert(d.heard==127,"seven cassettes collected through parkour and gallery junctions")

func _check_tapes() -> void:
	_assert(d.heard==127,"all cassette bits survive menu reload")
	await _select("archive")
	await _select("listen")
	_grab_frame("41-recorder")
	var correct:=0
	for id in 7:
		if d.flow=="cache" and d.note_found==id and d.recorder.stream!=null and d.recorder.stream.resource_path.ends_with("/%02d.ogg"%id): correct+=1
		await _wait_tap(KEY_RIGHT)
	_assert(correct==7 and d.note_found==0,"all seven archive clips selectable with wraparound")
	await _wait_tap(KEY_ESCAPE)
	await _wait_tap(KEY_ESCAPE)
	_assert(d.flow=="shelf","Esc returns archive to shelf")

func _quit_safely() -> void:
	_release()
	for i in 9:
		if not d.active: break
		if d.flow=="pause":
			await _select("menu")
		else:
			await _wait_tap(KEY_ESCAPE)
	await _step(15)
	_assert(g.phase=="menu" and not d.active,"exit with Esc/arrow/Enter restores city")

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	views="--views" in args
	fast="--fast" in args or views
	east="--east" in args
	stress="--stress" in args
	minimal="--minimal" in args
	alt_tapes="--alt-tapes" in args
	tapes="--tapes" in args or alt_tapes
	retry="--retry" in args
	trace="--trace" in args
	for a in args:
		if a.begins_with("--statement="): statement=clampi(a.split("=")[1].to_int(),1,3)
		if a.begins_with("--until="): last_chapter=clampi(a.split("=")[1].to_int(),0,9)
		if a.begins_with("--shots="): shot_dir=a.substr(8)
	if not shot_dir.is_empty():
		if DisplayServer.get_name()=="headless":
			printerr("Need native renderer for --shots");quit(2);return
		DirAccess.make_dir_recursive_absolute(shot_dir)
		root.size=Vector2i(1600,900)
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-journey-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(g)
	await _step(8)
	p=g.player
	d=g.story
	p.action_performed.connect(_event)
	await _open()
	var completed:=false
	for frame in 48000:
		if errors>0: break
		if d.flow!="play":
			await _nonplay()
			if d.flow=="finish" and d.chapter>=last_chapter:
				completed=true
				_grab_frame("25-finish")
				break
			continue
		var id: String="%d.%d"%[d.chapter,d.part]
		var z: float=-p.position.z
		if id!=tag:_route(id)
		if d.faults>last_fault:
			_say("RECOVERED")
			if stress and d.chapter==0 and not forced_drop:
				forced_drop=true
				_assert(d.done==0 and d.post==0 and absf(z)<.66,"natural drop returns to unsolved first pad")
			elif stress and d.chapter==7 and d.part==1 and not branch_drop:
				branch_drop=true
				_assert(d.post==5 and d.cargo and absf(z-200.)<.66,"failed breach keeps cargo at bridge pad")
			else:
				_assert(false,"unexpected uncommanded fall")
			await _step(2)
			_route(id)
			continue
		if retry and d.chapter==2 and d.race_live and not retried and z>99.:
			_release()
			var before_race: float=d.race
			await _wait_tap(KEY_ESCAPE,18)
			_assert(d.flow=="pause" and absf(before_race-d.race)<.001,"pause freezes the race")
			await _wait_tap(KEY_ESCAPE,2)
			await _wait_tap(KEY_R,8)
			_assert(d.flow=="play" and not d.race_live and d.race==0. and d.post==2 and absf(p.position.z+80.)<.6,"R restarts race at the 80 m gate")
			tag=""
			retried=true
			continue
		if retry and d.chapter==6 and d.done==15 and not reheated and z>161.:
			_release()
			_assert(d.meal==d.Meal.HOT,"hot meal issued at the fourth stop")
			await _step(930)
			_assert(d.flow=="play" and d.meal==d.Meal.COOL,"letting the meal cool does not end the mission")
			tag=""
			reheated=true
			continue
		if retry and d.chapter==7 and d.part==1 and not cargo_return and z>=(129.45 if east else 89.45):
			_release()
			var handoff:=3 if east else 2
			_assert(not d.cargo and d.can_revisit(handoff),"wrong lane cannot pick up cargo; journal unlocks on overshoot")
			await _wait_tap(KEY_TAB)
			var dest:="visit"+str(handoff)
			if not shot_dir.is_empty():
				_grab_frame("37-cargo-revisit")
				await _hit(dest)
			else: await _select(dest)
			await _wait_tap(KEY_ENTER,4)
			_assert(d.flow=="play" and d.cargo and d.post==handoff,"Tab recovery, then Enter, obtains the selected cargo")
			cargo_return=true
			tag=""
			continue
		if stress and d.chapter==1 and d.done==1 and not revisit and z>=130.:
			await _return_visit()
			continue
		if stress and d.chapter==0 and d.done==1 and not done_reload:
			await _reload()
			continue
		if stress and d.chapter==0 and d.post==1 and z>=42. and not manual_reset:
			_release()
			await _wait_tap(KEY_R,8)
			_assert(d.done==0 and d.post==1 and absf(p.position.z+40.)<.6,"manual R at 40m keeps correct story state")
			manual_reset=true
			tag=""
			continue
		if stress and d.chapter==7 and d.part==1 and branch_drop and not d.stage.bridge_down and d.assisted:
			opened_after_fall=true
		var delta: float=Vector3(last_x,last_y,-last_z).distance_to(p.position)
		if delta<1.: total+=delta
		if absf(z-last_z)<.006: blocked+=1
		else: blocked=0
		if blocked>135 or Engine.get_physics_frames()-guard>4300 or z>249.:
			_say("STALLED")
			print("Relevant marks: ",plan.slice(maxi(0,next-3),next+3))
			_assert(false,"parkour made no progress")
			break
		if trace and frame%25==0: _say("tick")
		last_x=p.position.x
		last_y=p.position.y
		last_z=z
		max_y=maxf(max_y,p.position.y)
		x_min=minf(x_min,p.position.x)
		x_max=maxf(x_max,p.position.x)
		if d.stage.soaring: saw_glide=true
		if d.stage.reel>0.: saw_tether=true
		_game_shots(z)
		if not _stand(z): _drive(z)
		samples+=1
		await _step(1)
	_assert(completed and d.unlocked==last_chapter+1,"finished requested chapters through "+str(last_chapter))
	if stress:
		_assert(forced_drop and manual_reset and test_glide and done_reload,"prologue mishaps and save restored")
		if last_chapter>0:
			_assert(buffered_open and keypress_talks==1,"early Enter delivered exactly one first interview")
			_assert(revisit and steady,"missed stop and stationary greeting both recovered")
		if last_chapter>=7: _assert(branch_drop and opened_after_fall,"bridge emergency fallback functional")
	if last_chapter>=7:
		if minimal: _assert(d.saved_residents==0 and d.favors==0,"untouched optional contacts stay unset")
		else: _assert(d.saved_residents==7 and d.favors==31,"all eight optional visits entered by keyboard")
		_assert(d.branch==int(east),"actual route choice persisted")
	if last_chapter>=8: _assert(d.plea==statement-1,"hearing statement %d persisted"%statement)
	if views:
		if last_chapter>=7: _assert(view_mask==127,"seven of seven real high-line outlooks")
		_assert(view_mask==g.story_outlooks.mask,"each awarded stamp observed on location")
	if last_chapter>=2:
		_assert(d.race_best>15. and d.race_best<32.,"valid race from actual start to finish")
	if minimal and last_chapter>=6:
		_assert(d.meal_best==0.,"no delivery record without accepting the meal")
	elif retry and last_chapter>=6:
		_assert(retried and reheated and d.meal_best==0.,"race retry and meal cooldown cannot fake a delivery record")
	elif last_chapter>=6:
		_assert(d.meal_best>5. and d.meal_best<=d.HOT_TIME,"hot delivery recorded")
	if retry and last_chapter>=7: _assert(cargo_return,"tested missed cargo recovery")
	if last_chapter==9:
		_assert(laps==(24 if minimal else 32),"all requested story interactions passed once")
		_assert(events.get("起跳",0)>=60 and events.get("撑跃",0)>=10 and events.get("攀上屋顶",0)>=5,"real takeoffs, vaults, and ledge climbs")
		if fast: _assert(events.get("蹬墙跑",0)>=3,"upper route wall rides")
		else: _assert(events.get("滑铲",0)>=10,"lower route slide gates")
		if not stress: _assert(saw_glide and saw_tether and d.unassisted_rescue==(not minimal),"full wing and tether crossing")
	print("TIMES race=",d.race_best," hot=",d.meal_best)
	var story_events:=events.duplicate()
	if tapes and errors==0 and last_chapter==9: await _tape_rounds()
	await _quit_safely()
	if tapes and errors==0 and last_chapter==9:
		await _wait_tap(KEY_F5)
		await _check_tapes()
		await _wait_tap(KEY_ESCAPE)
	if views:
		await _wait_tap(KEY_F5)
		_assert(d.flow=="shelf" and g.story_outlooks.mask==view_mask and g.story_outlooks.count()==d.count(view_mask),"view stamps remembered at re-entry")
		await _wait_tap(KEY_ESCAPE)
	print("JOURNEY ok=",errors==0," checks=",checks," errors=",errors," fast=",fast," east=",east," stress=",stress," raw-play-ticks=",samples," meters=",snappedf(total,.1)," dialogue-stops=",laps," x=",snappedf(x_min,.1),"..",snappedf(x_max,.1)," max-y=",snappedf(max_y,.1)," stamps=",view_mask," wing=",saw_glide," tether=",saw_tether," moves=",story_events)
	if tapes: print("AUTUMN meters=",snappedf(tape_meters,.1)," all moves including autumn=",events)
	quit(0 if errors==0 else 1)
