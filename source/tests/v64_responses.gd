extends SceneTree
## Tests instrument samples in the exact exported data. On X11 (including
## a Dummy audio driver), also step real state changes and stream routing.
var checks:=0
var fails:=0
func _initialize() -> void: run.call_deferred()
func assert_that(result: bool, describe: String) -> void:
	checks+=1
	if not result: fails+=1
	print("OK " if result else "FAIL ",describe)
func frame(n:=3) -> void:
	for i in n: await process_frame
func run() -> void:
	var regions: Array[String]=["market","harbor","station"]
	var ids: Array[int]=[]
	for d in regions.size():
		var wav:=load("res://assets/v64/response/%s.wav"%regions[d]) as AudioStreamWAV
		assert_that(wav!=null and wav.mix_rate==32000 and not wav.stereo and absf(wav.get_length()-1.38)<.01,"distinct mono spatial sample "+regions[d])
		if wav!=null: ids.append(hash(wav.data))
	assert_that(ids.size()==3 and ids[0]!=ids[1] and ids[1]!=ids[2] and ids[0]!=ids[2],"the sound really differs across districts")
	if DisplayServer.get_name()!="headless":
		root.disable_3d=true
		var main=load("res://main.tscn").instantiate()
		main.set("_save_file","user://v64-response-%d.cfg"%Time.get_ticks_usec())
		root.add_child(main)
		await frame(12)
		var story=main.story
		var voice: AudioStreamPlayer3D=main.sound.get("_response")
		assert_that(voice!=null and voice.bus==&"Master" and voice.max_distance==15.,"response is spatial and respects global audio")
		story.open()
		for d in regions.size():
			story.travel(d)
			for i in 360:
				if story.flow=="play": break
				await frame(1)
			assert_that(story.flow=="play","district reachable "+regions[d])
			if story.flow!="play": break
			assert_that(not voice.playing,"entry does not fire feedback")
			story.marks[d][0]=8
			story._advance(0,0,true)
			await frame()
			assert_that(not voice.playing,"partial quest does not fire final sound")
			story.resume()
			story._advance(0,1,true)
			await physics_frame
			await frame(4)
			var point: Vector3=story.stage.anchors.task_b+Vector3.UP
			if d==1:
				var pilot=story.stage.get_node("PortPilot")
				if not story.reduce_motion():
					assert_that(not voice.playing and pilot._age==.0,"harbor waits while the receipt is open")
					story.resume()
					for i in range(45):
						if voice.playing: break
						await physics_frame
					assert_that(pilot._lights[0].visible,"harbor horn follows first navigation light")
			assert_that(voice.playing and voice.stream.resource_path.ends_with(regions[d]+".wav") and voice.global_position.distance_to(point)<.01,"actual completion uses physical instrument location")
			voice.stop()
			story.resume()
			story._advance(0,1,true)
			await frame()
			assert_that(not voice.playing,"retrigger same complete stage is silent")
			story.resume()
		main._show_menu()
		main.queue_free()
		await frame(12)
		root.disable_3d=false
	print("V64_RESPONSES checks=",checks," failures=",fails)
	quit(int(fails>0))
