extends "res://tests/v64_after_rain.gd"
## Real F5 and player cameras. This is a portrait/wardrobe fixture, not
## an unbroken route: moves the body near actors; full-save fixtures for
## the final optional coda. The default run checks all 26 assignments.
## -- second limits portraits to the newer five; -- fallback verifies
## a source checkout deliberately missing those optional variant files.
## -- second streets captures all occupations at street level, but only
## the five newer conversation closeups. Staged positions, not a speedrun.
const CastArt=preload("res://game/v6_cast.gd")
const MODELS:=[
	{"optional_npc2":"Tao","local2":"Guo"},
	{"local1":"Meng","local2":"Bao"},
	{"optional_npc":"Fang","optional_npc2":"Su","local1":"Deng","station_cook":"He","local2":"Yi"}]
const NEW_WEAR:=["Tao","Guo","Fang","Su","Yi"]
var styles:={}

func _roster(d:int) -> void:
	var people:Dictionary=s.stage.residents
	_check(people.size()==[8,9,9][d],"active residents "+str(d))
	for key in people:
		var actor:Node3D=people[key]
		var costume:String=actor.get_child(0).scene_file_path
		var label:String=s.data().npcs[key].name
		if "fallback" not in options:
			_check(not costume.is_empty() and not styles.has(costume),"distinct "+label+" "+costume)
		styles[costume]=label

func _street(a:Node3D,role:String) -> void:
	# Select a playable standing site in front, clear of collision geometry.
	var space:=a.get_world_3d().direct_space_state
	var seen:=false
	for meters:float in [3.7,3.1,2.7]:
		for turns:float in [0.,.42,-.42,.85,-.85,1.33,-1.33,1.83,-1.83,2.7]:
			var offset:=(-a.global_basis.z).rotated(Vector3.UP,turns)*meters
			var at:=a.global_position+offset
			var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*.25,1,[g.player.get_rid()])
			var floor_hit:=space.intersect_ray(ray)
			if floor_hit.is_empty() or absf(floor_hit.position.y-at.y)>.18:continue
			ray.from=at+Vector3.UP*1.58
			ray.to=a.global_position+Vector3.UP*.77
			if not space.intersect_ray(ray).is_empty():continue
			ray.to.y+=.85
			if not space.intersect_ray(ray).is_empty():continue
			g.player.respawn(at+Vector3.UP*.15,-offset)
			g.player.pitch=-.13
			await _step(30)
			if not g.player.is_on_floor() or g.player.global_position.distance_to(at)>.28:continue
			seen=true
			if capture:_frame("street-"+role)
			break
		if seen:break
	_check(seen,"clear standing distance "+role)

func _menu(index:int)->void:
	if g.phase=="menu":await _tap(KEY_F5)
	if not s.flow=="shelf":s.show_shelf()
	s.travel(index)
	for j in 1400:
		await physics_frame
		if s.flow=="play":break
	await _step(20)
	_check(s.flow=="play" and index==s.current,"district "+str(index))

func _inspect_wear(id:String) -> void:
	var a:Node3D=s.stage.residents[id]
	var npc:Dictionary=s.data().npcs[id]
	var role:String=MODELS[s.current][id]
	var getup:String=a.get_child(0).scene_file_path
	var symbol:String="res://assets/v64/workers/"+role+".glb"
	if role==npc.model or "fallback" in options:symbol="res://assets/v6/people/"+str(npc.model)+".glb"
	_check(getup==symbol and a.get("actor_id")==npc.model,"worn by "+id+" "+getup)
	_check(a.find_children("*","CollisionShape3D",true,false).is_empty(),"no collision change")
	var fallback:=CastArt.make(npc.model,"res://assets/v64/workers/MissingForTest.glb")
	_check(fallback.get_child(0).scene_file_path.ends_with("/"+str(npc.model)+".glb"),"stock fallback")
	var count:=0
	for child:Node3D in fallback.find_children("*","MeshInstance3D",true,false):
		var actual:=a.find_child(child.name,true,false) as MeshInstance3D
		_check(actual!=null and child.position.is_equal_approx(actual.position) and (child.get_parent()==fallback.get_child(0) or actual.get_parent().name==child.get_parent().name),"original hinge "+child.name)
		count+=1
	_check(count>=5 and is_equal_approx(a.get("height_m"),fallback.get("height_m")),"original height and body")
	fallback.free()
	await _street(a,role)
	var j:int=s.Letters.RESIDENTS.find(id)
	if j>=0:s.found_mail[s.current]|=1<<j
	await _use(id)
	await _step(23)
	if s.flow!="dialog":
		_check(false,"dialog missing")
		return
	_check(_visible().contains(npc.name) and s._talk_cam.current and not g.player.visible,"dialog "+npc.name)
	if j>=0:
		var badge:MeshInstance3D=a.get("_body").get_node_or_null("ReceiptPin")
		_check(is_instance_valid(badge),"pinned "+role)
		if badge:
			var viewport:=root.get_visible_rect().size
			var at:=badge.get_aabb()
			var rect:=Rect2(s._talk_cam.unproject_position(badge.global_position)/viewport,Vector2.ZERO)
			for k in 8:rect=rect.expand(s._talk_cam.unproject_position(badge.to_global(at.get_endpoint(k)))/viewport)
			_check(rect.position.x>.703 and rect.end.x<.93 and rect.end.y<.9,"medallion outside dialogue "+str(rect))
	if capture:_frame("portrait-"+role)
	await _close()
func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-working-hands-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	capture=DisplayServer.get_name()!="headless" and folder!=""
	await _tap(KEY_F5)
	await _step(19)
	_check(s.flow=="shelf","standard F5")
	for d in ([2,0,1] if "streets" in options else ([2,0] if "second" in options else [2,1,0])):
		await _menu(d)
		if capture and "streets" in options:
			g.player.set_first_person(false)
			await _step(24)
			_frame("arrive-"+str(d))
		g.player.set_first_person(true)
		_roster(d)
		for id in MODELS[d]:
			if "second" in options and MODELS[d][id] not in NEW_WEAR:
				if "streets" in options:await _street(s.stage.residents[id],MODELS[d][id])
				continue
			await _inspect_wear(id)
		_check(s.marks[d]==[0,0,0],"no jobs silently accepted")
	if ("streets" in options or "second" not in options) and "fallback" not in options:
		_check(styles.size()==26,"26 distinct resident models")
	if "second" not in options:
		_fake_jobs(63)
		await _menu(0)
		s.thanked_mail=[7,7,7]
		s.found_mail=[7,7,7]
		await _use("coordinator")
		await _step(14)
		if not await _press("我也平安"):
			quit(1)
			return
		await _shot("coda-bowl")
		if await _press("雨停以后"):await _shot("coda-chance")
		await _close()
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(6)
	print("V64_WORKWEAR %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
