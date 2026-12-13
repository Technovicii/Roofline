extends Node
## Layered original ambience and material-feeling parkour Foley.

const ESCAPE_PULSE = preload("res://assets/audio/escape_pulse.wav")
const WIND = preload("res://assets/audio/city_air.wav")
const STEP = [
	preload("res://assets/audio/shoe_1.wav"),
	preload("res://assets/audio/shoe_2.wav"),
	preload("res://assets/audio/shoe_3.wav")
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

func update_motion(speed: float, grounded: bool, state: String, dt: float) -> void:
	if not _real_audio:
		return
	step_timer = maxf(0.0, step_timer - dt)
	_jump_guard = maxf(0.0, _jump_guard - dt)
	wind.volume_db = lerpf(wind.volume_db, -22.0 + minf(speed, 11.0) * 0.73, minf(1.0, dt * 2.0))
	if not grounded:
		_ground_ticks -= 1
		if _ground_ticks == -3 and _jump_guard == 0.0 and (state.contains("起跳") or state.contains("腾空")):
			_play(fx, "jump", -21.0, 1.0)
		return
	if _ground_ticks < -13 and _jump_guard == 0.0 and not state.contains("翻滚"):
		_play(fx, "land", -17.0 + minf(4.0, float(-_ground_ticks)*0.10), 0.93)
		step_timer = 0.16
	_ground_ticks = 1
	if state.contains("滑") or state.contains("滚"):
		return
	if speed > 1.18 and step_timer <= 0.0:
		step_timer = clampf(0.53 - speed * 0.027, 0.24, 0.46)
		_step_index = (_step_index + (2 if randf() < 0.43 else 1)) % STEP.size()
		feet.stream = STEP[_step_index]
		feet.pitch_scale = randf_range(0.90, 1.12)
		feet.volume_db = -20.5 + speed * 0.57
		feet.play()

func _play(speaker: AudioStreamPlayer, key: String, gain: float, pitch: float) -> void:
	speaker.stream = SOUNDS[key]
	speaker.pitch_scale = pitch
	speaker.volume_db = gain
	speaker.play()

func play_event(event: String) -> void:
	if not _real_audio:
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
	if _pressure >= 0.0 and _real_audio and _pursuit.playing:
		var target := lerpf(-54.0,-20.0,_pressure*_pressure) if _playing else -62.0
		_pursuit.volume_db = lerpf(_pursuit.volume_db,target,1.0-exp(-dt*6.0))
	if _chapter >= 0 and _real_audio and score.playing:
		score.volume_db = lerpf(score.volume_db, _score_target, 1.0-exp(-dt*2.5))
