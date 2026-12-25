extends SceneTree
## Run against both the source and the shipped pack, with the Dummy mixer.
const Sound = preload("res://game/sound.gd")
const NAMES := ["开翼", "借风", "展翼减速", "风满"]
const GAINS := [-13.0, -15.0, -16.0, -17.0]
var checks := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)

func _run() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	# Play through the actual node on Dummy without requiring an audio device.
	sound._real_audio = true
	var streams: Array[AudioStream] = []
	for repeat in 2:
		for index in NAMES.size():
			var speaker := sound.feet if index % 2 != 0 else sound.fx
			var other := sound.fx if index % 2 != 0 else sound.feet
			var before: AudioStream = other.stream
			sound.play_event(NAMES[index])
			_check(speaker.stream is AudioStreamWAV and speaker.stream.get_length() > 0.2,
				"A real packaged stream plays for " + NAMES[index])
			_check(is_equal_approx(speaker.volume_db, GAINS[index]) and is_equal_approx(speaker.pitch_scale, 1.0),
				"Retain gain and pitch for " + NAMES[index])
			_check(other.stream == before, "Leave the other channel alone")
			if repeat == 0:
				streams.append(speaker.stream)
			else:
				_check(speaker.stream == streams[index], "Reuse the same decoded resource for repeated cues")
	_check(streams[0] != streams[1] and streams[0] != streams[2] and streams[0] != streams[3]
		and streams[1] != streams[2] and streams[1] != streams[3] and streams[2] != streams[3],
		"All four cues are distinct")
	sound._real_audio = false
	sound.play_event(NAMES[0])
	_check(sound.fx.stream == streams[2], "Headless disable remains respected")
	streams.clear()
	sound.fx.stop()
	sound.feet.stop()
	sound.fx.stream = null
	sound.feet.stream = null
	# Flush real mixer commands even when the harness advances fixed frames.
	OS.delay_msec(120)
	sound.queue_free()
	await process_frame
	_finish.call_deferred()

func _finish() -> void:
	print("V64_GLIDE_FOLEY checks=%d failures=%d" % [checks, failed])
	quit(1 if failed else 0)
