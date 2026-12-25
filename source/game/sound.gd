extends Node
## Layered original ambience and material-feeling parkour Foley.

const PlaceEars := preload("res://game/openstory/place_ears.gd")
const ESCAPE_PULSE = preload("res://assets/audio/escape_pulse.wav")
const WIND = preload("res://assets/audio/city_air.wav")
const STEP = [
	preload("res://assets/audio/shoe_1.wav"),
	preload("res://assets/audio/shoe_2.wav"),
	preload("res://assets/audio/shoe_3.wav")
]
const STORY_STEP := [
	[preload("res://assets/v61/foley/tile_1.wav"), preload("res://assets/v61/foley/tile_2.wav"), preload("res://assets/v61/foley/tile_3.wav")],
	[preload("res://assets/v61/foley/metal_1.wav"), preload("res://assets/v61/foley/metal_2.wav"), preload("res://assets/v61/foley/metal_3.wav")],
	[preload("res://assets/v61/foley/salt_1.wav"), preload("res://assets/v61/foley/salt_2.wav"), preload("res://assets/v61/foley/salt_3.wav")],
	[preload("res://assets/v61/foley/timber_1.wav"), preload("res://assets/v61/foley/timber_2.wav"), preload("res://assets/v61/foley/timber_3.wav")]
]
const SOUNDS := {
	"roll": preload("res://assets/audio/roll.wav"),
	"slide": preload("res://assets/audio/slide.wav"),
	"grip": preload("res://assets/audio/grip.wav"),
	"wall": preload("res://assets/audio/wall.wav"),
	"land": preload("res://assets/audio/land.wav"),
	"jump": preload("res://assets/audio/jump.wav"),
	"split": preload("res://assets/audio/split.wav"),
	"archive": preload("res://assets/audio/archive.wav"),
	"dispatch_pickup": preload("res://assets/audio/dispatch_pickup.wav"),
	"dispatch_deliver": preload("res://assets/audio/dispatch_deliver.wav"),
	"dispatch_fail": preload("res://assets/audio/dispatch_fail.wav"),
	"escape_pickup": preload("res://assets/audio/escape_pickup.wav"),
	"escape_threat": preload("res://assets/audio/escape_threat.wav"),
	"escape_caught": preload("res://assets/audio/escape_caught.wav")
}
# Keep frequently repeated glide cues warm; swapping the foot and wing voices
# must not trigger a resource lookup/first load inside a movement callback.
const GLIDE_CUES := {
	"开翼": [preload("res://assets/v64/flight/sail.wav"), -13.0, false],
	"借风": [preload("res://assets/v64/flight/lift.wav"), -15.0, true],
	"展翼减速": [preload("res://assets/v64/flight/flare.wav"), -16.0, false],
	"风满": [preload("res://assets/v64/flight/crown.wav"), -17.0, true]
}
const THEMES := [
	preload("res://assets/audio/campaign/chapter_1.ogg"),
	preload("res://assets/audio/campaign/chapter_2.ogg"),
	preload("res://assets/audio/campaign/chapter_3.ogg"),
	preload("res://assets/audio/campaign/chapter_4.ogg"),
	preload("res://assets/audio/campaign/chapter_5.ogg"),
	preload("res://assets/audio/campaign/chapter_6.ogg"),
	preload("res://assets/audio/campaign/chapter_7.ogg"),
	preload("res://assets/audio/campaign/chapter_8.ogg"),
	preload("res://assets/audio/campaign/chapter_9.ogg"),
	preload("res://assets/audio/campaign/chapter_10.ogg"),
	preload("res://assets/audio/campaign/chapter_11.ogg"),
	preload("res://assets/audio/campaign/chapter_12.ogg")
]
var _pursuit: AudioStreamPlayer
var _pressure := -1.0
var _playing := false
var score: AudioStreamPlayer
var _chapter := -1
var _score_target := -32.0
var wind: AudioStreamPlayer
var fx: AudioStreamPlayer
var feet: AudioStreamPlayer
var ui: AudioStreamPlayer
var step_timer := 0.0
var _real_audio := false
var _ground_ticks := 5
var _jump_guard := 0.0
var _step_index := 0
var _story_surface := -1
var _story_feet: CharacterBody3D
const AIR_PATHS := ["market","harbor","station"]
var _district_air := -1
var _response: AudioStreamPlayer3D
var _place: AudioStreamPlayer3D
var _air_slot := 0
var _air: Array[AudioStreamPlayer] = []
var _roofed := false
var _shelter_mix := 0.
var _cover_timer := 0.

func _ready() -> void:
	_real_audio = DisplayServer.get_name() != "headless"
	wind = AudioStreamPlayer.new()
	_pursuit = AudioStreamPlayer.new()
	var pulse := ESCAPE_PULSE.duplicate() as AudioStreamWAV
	pulse.loop_mode = AudioStreamWAV.LOOP_FORWARD
	pulse.loop_end = int(pulse.get_length() * pulse.mix_rate) - 1
	_pursuit.stream = pulse
	_pursuit.volume_db = -65.0
	add_child(_pursuit)
	fx = AudioStreamPlayer.new()
	feet = AudioStreamPlayer.new()
	ui = AudioStreamPlayer.new()
	score = AudioStreamPlayer.new()
	score.volume_db = -48.0
	for speaker in [wind, fx, feet, ui, score]:
		add_child(speaker)
	var loop := WIND.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(loop.get_length() * loop.mix_rate) - 1
	wind.stream = loop
	wind.volume_db = -26.0
	if _real_audio:
		wind.play()
		_response=AudioStreamPlayer3D.new()
		_response.name="DistrictInstrument"
		_response.max_distance=15.
		_response.unit_size=2.8
		_response.volume_db=-13.5
		_response.bus=&"Master"
		add_child(_response)
		_place = PlaceEars.new()
		add_child(_place)
		for i in 2:
			var speaker:=AudioStreamPlayer.new()
			speaker.name="DistrictAmbience%d"%i
			speaker.volume_db=-65.
			add_child(speaker)
			_air.append(speaker)

func set_story_district(district: int) -> void:
	var wanted:=clampi(district,-1,2)
	if wanted==_district_air: return
	if is_instance_valid(_response): _response.stop()
	if is_instance_valid(_place): _place.select_town(wanted)
	_district_air=wanted
	_roofed=false
	_shelter_mix=0.
	_cover_timer=0.
	if not _real_audio or wanted<0 or _air.size()!=2: return
	var path: String="res://assets/v64/ambience/%s.ogg"%AIR_PATHS[wanted]
	if not ResourceLoader.exists(path): return
	var stream:=load(path) as AudioStreamOggVorbis
	if not stream: return
	_air_slot=1-_air_slot
	var speaker:=_air[_air_slot]
	speaker.stop()
	stream=stream.duplicate() as AudioStreamOggVorbis
	stream.loop=true
	speaker.stream=stream
	speaker.volume_db=-65.
	speaker.play(2.)

func play_district_response(district: int, source: Vector3) -> void:
	if district!=_district_air or not source.is_finite() or not is_instance_valid(_response) or district<0 or district>=AIR_PATHS.size(): return
	var resource: AudioStream=load("res://assets/v64/response/%s.wav"%AIR_PATHS[district])
	if not resource: return
	_response.stream=resource
	_response.global_position=source
	_response.play()

func _sample_roof(dt: float) -> void:
	if _district_air<0 or not _playing: return
	_cover_timer-=dt
	if _cover_timer>0.: return
	_cover_timer=.2
	var body:=get_parent().get("player") as CharacterBody3D
	if not is_instance_valid(body) or not body.is_inside_tree(): return
	if is_instance_valid(_place): _place.listen(body,body.global_position+Vector3.UP*1.5)
	var space:=body.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.UP,1)
	var count:=0
	for off: Vector3 in [Vector3.ZERO,Vector3(.5,0.,.16),Vector3(-.5,0.,-.16)]:
		ray.from=body.global_position+Vector3.UP*1.2+off
		ray.to=ray.from+Vector3.UP*8.
		if not space.intersect_ray(ray).is_empty(): count+=1
	_roofed=count>=2

func set_playing(value: bool) -> void:
	_playing = value
	if not is_instance_valid(wind):
		return
	wind.volume_db = -21.0 if value else -30.0
	_ground_ticks = 5
	_jump_guard = 0.24
	_score_target = -25.0 if value else -33.0

func set_escape_pressure(value: float) -> void:
	_pressure = clampf(value,-1.0,1.0) if is_finite(value) else -1.0
	if not _real_audio or not is_instance_valid(_pursuit): return
	if _pressure >= 0.0 and not _pursuit.playing:
		_pursuit.volume_db = -65.0
		_pursuit.play()
	elif _pressure < 0.0 and _pursuit.playing:
		_pursuit.stop()

func set_story_surface(district: int, height:=0.0, walker: CharacterBody3D = null) -> void:
	_story_feet = walker
	if district<0:
		_story_surface=-1
		return
	_story_surface=1 if height>1.85 and district not in [2,3] else [0,1,2,3,1,1,3][clampi(district,0,6)]

func _surface_at_step() -> int:
	if _story_surface<0 or not is_instance_valid(_story_feet) or not _story_feet.is_inside_tree(): return _story_surface
	# Exactly one downward probe only when an audible step is about to play.
	# The per-shape override is on the owner node, never a pooled BoxShape.
	var point := _story_feet.global_position
	var cast := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.19,point-Vector3.UP*.28,1,[_story_feet.get_rid()])
	var hit := _story_feet.get_world_3d().direct_space_state.intersect_ray(cast)
	if hit.is_empty() or (hit.normal as Vector3).y<.55: return _story_surface
	var body := hit.collider as CollisionObject3D
	if not is_instance_valid(body): return _story_surface
	var selected = body.get_meta(&"v64_footstep",-1)
	var owner := body.shape_owner_get_owner(body.shape_find_owner(int(hit.shape)))
	if is_instance_valid(owner): selected = owner.get_meta(&"v64_footstep",selected)
	return int(selected) if typeof(selected)==TYPE_INT and selected>=0 and selected<STORY_STEP.size() else _story_surface

func update_motion(speed: float, grounded: bool, state: String, dt: float) -> void:
	if not _real_audio:
		return
	_sample_roof(dt)
	step_timer = maxf(0.0, step_timer - dt)
	_jump_guard = maxf(0.0, _jump_guard - dt)
	wind.volume_db = lerpf(wind.volume_db, -22.0 + minf(speed, 11.0) * 0.73 - 11.*_shelter_mix, minf(1.0, dt * 2.0))
	if not grounded:
		_ground_ticks -= 1
		if _ground_ticks == -3 and _jump_guard == 0.0 and (state in ["jump","fall"] or state.contains("起跳") or state.contains("腾空")):
			_play(fx, "jump", -21.0, 1.0)
		return
	if _ground_ticks < -13 and _jump_guard == 0.0 and not state.contains("翻滚") and state!="roll":
		_play(fx, "land", -17.0 + minf(4.0, float(-_ground_ticks)*0.10), 0.93)
		step_timer = 0.16
	_ground_ticks = 1
	if state in ["slide","roll"] or state.contains("滑") or state.contains("滚"):
		return
	if speed > 1.18 and step_timer <= 0.0:
		step_timer = clampf(0.53 - speed * 0.027, 0.24, 0.46)
		_step_index = (_step_index + (2 if randf() < 0.43 else 1)) % STEP.size()
		var surface := _surface_at_step()
		feet.stream = STEP[_step_index] if surface<0 else STORY_STEP[surface][_step_index]
		feet.pitch_scale = randf_range(0.90, 1.12)
		feet.volume_db = (-20.5 if surface<0 else -18.5) + speed * 0.57
		feet.play()

func _play(speaker: AudioStreamPlayer, key: String, gain: float, pitch: float) -> void:
	speaker.stream = SOUNDS[key]
	speaker.pitch_scale = pitch
	speaker.volume_db = gain
	speaker.play()

func play_event(event: String) -> void:
	if not _real_audio:
		return
	if GLIDE_CUES.has(event):
		var cue: Array = GLIDE_CUES[event]
		var speaker := feet if bool(cue[2]) else fx
		speaker.stream = cue[0]
		speaker.volume_db = float(cue[1])
		speaker.pitch_scale = 1.0
		speaker.play()
		return
	if event in ["escape_pickup","escape_threat","escape_caught"]:
		_play(ui,event,-13.0 if event=="escape_caught" else -17.0,1.0)
		return
	if event in ["dispatch_pickup", "dispatch_deliver", "dispatch_fail"]:
		_play(ui, event, -12.0, 1.0)
		return
	if event in ["checkpoint", "collectible", "collect", "gear_pickup", "gear_used"]:
		_play(ui, "split" if event in ["checkpoint", "gear_used"] else "archive", -12.0, 1.0)
		return
	var kind := "grip"
	var pitch := 1.0
	if event == "respawn":
		kind = "land"
		pitch = 0.68
		_jump_guard = 0.28
	elif event in ["滑铲接跳","滚身接跳","借力接跳","空踏跳"]:
		kind = "jump"
		pitch = 1.13 if event == "空踏跳" else 1.06
	elif event.contains("滑"):
		kind = "slide"
	elif event.contains("滚"):
		kind = "roll"
	elif event.contains("墙"):
		kind = "wall"
	elif event.contains("跳") or event.contains("跃"):
		kind = "jump"
		pitch = 1.10
	_play(fx, kind, -15.0, pitch)

func set_chapter(index: int) -> void:
	_chapter = clampi(index, -1, THEMES.size() - 1)
	if not is_instance_valid(score):
		return
	if _chapter < 0:
		score.stop()
	elif _real_audio:
		var theme := THEMES[_chapter].duplicate() as AudioStreamOggVorbis
		theme.loop = true
		score.stream = theme
		score.volume_db = -47.0
		score.play()

func _process(dt: float) -> void:
	if is_instance_valid(_place): _place.mix(dt,_playing)
	_shelter_mix=lerpf(_shelter_mix,1. if _roofed else 0.,1.-exp(-dt*3.2))
	for i in _air.size():
		var speaker:=_air[i]
		if not speaker.playing: continue
		var present:=_district_air>=0 and i==_air_slot
		var v:=(-19. if _playing else -26.)-9.*_shelter_mix if present else -65.
		speaker.volume_db=lerpf(speaker.volume_db,v,1.-exp(-dt*3.))
		if not present and speaker.volume_db< -61.:
			speaker.stop()
			speaker.stream=null
	if _pressure >= 0.0 and _real_audio and _pursuit.playing:
		var target := lerpf(-54.0,-20.0,_pressure*_pressure) if _playing else -62.0
		_pursuit.volume_db = lerpf(_pursuit.volume_db,target,1.0-exp(-dt*6.0))
	if _chapter >= 0 and _real_audio and score.playing:
		score.volume_db = lerpf(score.volume_db, _score_target, 1.0-exp(-dt*2.5))
