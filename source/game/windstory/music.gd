extends Node
## Original score. Keep fades independent of the play timer so transitions
## and pause screens never run the old theme on top of another chapter.
const THEMES := ["dawn","street","silver","glass","records","records","street","storm","coda","coda"]
const BASE_DB := -8.0
var _players: Array[AudioStreamPlayer]=[]
var _tape: AudioStreamPlayer
var _which := 0
var _current := ""
var _tween: Tween
var _played := ""
var _audible := false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	_audible=DisplayServer.get_name()!="headless"
	for i in 2:
		var a:=AudioStreamPlayer.new()
		a.name="WindScore%d"%i
		a.volume_db=-48.0
		add_child(a)
		_players.append(a)
	_tape=AudioStreamPlayer.new()
	_tape.stream=load("res://assets/v6/story_audio/tape.ogg")
	_tape.volume_db=-10.0
	add_child(_tape)

func chapter(index: int) -> void:
	if _players.size()!=2: return
	var name: String=THEMES[clampi(index,0,THEMES.size()-1)]
	if name==_current and (not _audible or _players[_which].playing): return
	if _tween and _tween.is_valid(): _tween.kill()
	if _tape: _tape.stop()
	var old:=_which
	_which=1-_which
	var new:=_players[_which]
	new.stop()
	var loop:=load("res://assets/v6/story_audio/"+name+".ogg") as AudioStreamOggVorbis
	if loop==null: return
	loop=loop.duplicate() as AudioStreamOggVorbis
	loop.loop=true
	new.stream=loop
	new.volume_db=-44.0
	if _audible: new.play()
	_current=name
	_played=name
	_tween=create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(new,"volume_db",BASE_DB,1.14)
	_tween.parallel().tween_property(_players[old],"volume_db",-46.0,1.04)
	_tween.tween_callback(_players[old].stop)

func silence_for_tape() -> void:
	if _players.is_empty(): return
	if _tween and _tween.is_valid(): _tween.kill()
	_current=""
	if not _audible:
		for a in _players: a.stop()
		return
	_tween=create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for a in _players:
		_tween.parallel().tween_property(a,"volume_db",-48.0,.145)
	_tween.tween_callback(func():
		for a in _players: a.stop()
		if _tape: _tape.play()
	)

func stop_theme() -> void:
	if _players.is_empty(): return
	_current=""
	if _tween and _tween.is_valid(): _tween.kill()
	_tween=create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for a in _players:
		_tween.parallel().tween_property(a,"volume_db",-46.0,.33)
	_tween.tween_callback(func():
		for a in _players: a.stop()
		if _tape: _tape.stop()
	)

func _exit_tree() -> void:
	if _tween and _tween.is_valid(): _tween.kill()
	_tween=null
	for a in _players:
		if is_instance_valid(a):
			a.stop()
			a.stream=null
	if is_instance_valid(_tape):
		_tape.stop()
		_tape.stream=null
