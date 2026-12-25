extends SceneTree
## PCK checks packaged mixes. On a real display, also check playback and ray-based shelter.
var failures:=0
func _initialize() -> void: run.call_deferred()
func want(ok: bool,label: String) -> void:
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func frames(n: int) -> void:
	for i in n: await process_frame
func run() -> void:
	var native:=DisplayServer.get_name()!="headless"
	if native: root.disable_3d=true
	var g: Node=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-ambience-test-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await frames(10)
	var a: Node=g.get("sound")
	var a_ogg: Array[AudioStreamOggVorbis]=[]
	for region: String in ["market","harbor","station"]:
		var stream:=load("res://assets/v64/ambience/%s.ogg"%region) as AudioStreamOggVorbis
		want(is_instance_valid(stream) and stream.get_length()>23.8 and stream.get_length()<24.2,"24s packaged mix "+region)
		a_ogg.append(stream)
	want(a_ogg[0]!=a_ogg[1] and a_ogg[0]!=a_ogg[2] and a_ogg[1]!=a_ogg[2],"each district has its own mix")
	if native: await playback(g,a)
	g.queue_free()
	await frames(12)
	if native: root.disable_3d=false
	print("V64_AMBIENCE_FAILURES=",failures)
	quit(int(failures>0))
func playback(g: Node,a: Node) -> void:
	var body: CharacterBody3D=g.get("player")
	var pos:=Vector3(5627,500,5678)
	var canopy:=StaticBody3D.new()
	var coll:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(4,.3,4)
	coll.shape=shape
	canopy.add_child(coll)
	g.add_child(canopy)
	canopy.position=pos+Vector3.UP*4
	body.global_position=pos
	body.set_physics_process(false)
	a.call("set_playing",true)
	a.call("set_story_district",0)
	await physics_frame
	await physics_frame
	for i in 90:
		a.call("update_motion",0.0,true,"idle",1./60.)
		await process_frame
	want(a.get("_roofed") and float(a.get("_shelter_mix"))>.7,"three-ray overhead shelter fades in")
	var slots: Array=a.get("_air")
	var market: AudioStreamPlayer=slots[int(a.get("_air_slot"))]
	body.global_position=pos+Vector3(10,0,0)
	var under: float=a.get("_shelter_mix")
	for i in 90:
		a.call("update_motion",0.0,true,"idle",1./60.)
		await process_frame
	want(not a.get("_roofed") and float(a.get("_shelter_mix"))<under*.45,"winds return outdoors")
	a.call("set_story_district",1)
	var harbor: AudioStreamPlayer=slots[int(a.get("_air_slot"))]
	want(is_instance_valid(harbor.stream) and harbor!=market and harbor.stream.loop,"crossfade uses second overlapping player")
	for i in 200: await process_frame
	want(harbor.volume_db>market.volume_db,"new mix wins crossfade")
	a.call("set_story_district",-1)
	for i in 200: await process_frame
	want(harbor.volume_db<-50.,"old district fades after departure")
	canopy.queue_free()
