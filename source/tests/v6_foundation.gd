extends SceneTree
## Data, modeled props and music checks independent of story route mechanics.
const Data = preload("res://game/windstory/story_data.gd")
const Relics = preload("res://game/windstory/relics.gd")
const Score = preload("res://game/windstory/music.gd")
const Look = preload("res://game/windstory/look.gd")
const Atmos = preload("res://game/visual_atmosphere.gd")
var checks:=0
var failures:=0
func _initialize() -> void: _run.call_deferred()
func _ok(ok: bool, text: String) -> void:
	checks+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",text)
func _sample(chapter: int, beat: int, name: String) -> void:
	var prop:=Relics.for_beat(chapter,beat)
	if prop==null:
		_ok(false,"missing Blender meshes "+name)
		return
	var samples:=prop.get_children()
	_ok(samples.size()==2 and samples[0] is MeshInstance3D and samples[1] is MeshInstance3D
		and samples[1].name==name and samples[0].mesh.get_aabb().end.y>.81,
		"Blender table and prop "+name)
	prop.free()
func _run() -> void:
	_ok(Data.BOOK.size()==10,"prologue, eight numbered chapters, epilogue")
	var count:=0
	for i in Data.BOOK.size():
		var scene: Dictionary=Data.BOOK[i]
		_ok(not str(scene.title).is_empty() and not str(scene.quote).is_empty() and not scene.intro.is_empty() and not scene.outro.is_empty(),
			"chapter introduction and conclusion "+str(i))
		for beat in scene.beats:
			count+=1
			_ok(beat.name.length()>1 and beat.lines.size()>0,"usable story beat "+str(beat.name))
	_ok(count>=30 and Data.BOOK[1].beats.size()==3 and Data.BOOK[6].beats.size()==5 and Data.BOOK[7].beats.size()==3,"investigation, lived detail and rescue beats")
	for set in [[0,0,"Breakfast"],[0,1,"Letter"],[5,1,"Tape"],[4,1,"Archive"],[6,1,"StationSign"],[1,0,"Flowers"],[9,0,"Recorder"]]:
		_sample(set[0],set[1],set[2])
	var city_root:=Node3D.new()
	root.add_child(city_root)
	var field = Atmos.install(city_root)
	field.set_chapter_profile(-1)
	var entry: float=field.environment.tonemap_exposure
	for item in [[0,0,"oldtown"],[3,2,"silverline"],[8,3,"glasssea"],[10,3,"observatory"],[7,4,"relay"],[11,7,"shipyard"],[9,9,"northbank"]]:
		field.set_chapter_profile(item[0])
		Look.apply(field,item[1],item[2])
		var lens:float=field.environment.tonemap_exposure
		Look.apply(field,item[1],item[2])
		_ok(lens>.72 and lens<1.03 and is_equal_approx(lens,field.environment.tonemap_exposure),"cinematic grade stable on return "+str(item[2]))
	field.set_chapter_profile(-1)
	_ok(is_equal_approx(entry,field.environment.tonemap_exposure),"old city exposure restored after story")
	city_root.free()
	var score:=Score.new()
	root.add_child(score)
	score.chapter(0)
	await process_frame
	_ok(score._current=="dawn" and score._players[score._which].stream.get_length()>20.,"original opening cue is playable")
	score.chapter(2)
	await process_frame
	_ok(score._current=="silver" and score._players[score._which].stream.loop,"high run uses looping second cue")
	score.silence_for_tape()
	await process_frame
	_ok(score._current.is_empty() and score._tape.stream.get_length()>1.,"cassette interval removes underscoring and plays separate authored effect")
	for file in ["dawn","street","silver","glass","records","storm","coda"]:
		var music:=load("res://assets/v6/story_audio/"+file+".ogg") as AudioStreamOggVorbis
		_ok(music!=null and music.get_length()>11.,"soundtrack asset "+file)
	score.stop_theme()
	score.free()
	Relics.models.clear()
	for i in 4: await process_frame
	print("V6_FOUNDATION ",checks-failures,"/",checks)
	quit(1 if failures else 0)
