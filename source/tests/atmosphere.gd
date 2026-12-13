extends SceneTree
## godot --headless --path . --script tests/atmosphere.gd
## These tests cover toggles, preset transitions and keyboard routing. They
## intentionally do not treat the headless renderer as proof of visual quality.
var failures := 0
var changed: Array[int] = []

func _initialize() -> void:
	_check.call_deferred()

func _expect(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",description)

func _press_f6() -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F6
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func _check() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var world = preload("res://game/visual_atmosphere.gd").install(host)
	world.preset_changed.connect(func(index:int): changed.append(index))
	var defaults := {"quality":2,"rain_particles":true,"birds":true,"shadows":true}
	_expect(world.get_effects() == defaults, "high profile is unchanged at start")
	paused = true
	await process_frame
	for index in [1,2,0]:
		await _press_f6()
		_expect(world.preset == index, "F6 cycles one step even when paused")
		_expect(world.birds.visible == (index != 2), "birds land during rain")
		_expect(world.shower.visible == (index == 2), "rain only appears in the wet preset")
	_expect(changed == [1,2,0], "one signal per actual weather change")
	for quality in range(3):
		world.set_effects(quality, true, true, true)
		_expect(world.sun.directional_shadow_mode == quality, "sun shadow cascades")
		_expect(world.shower.multimesh.visible_instance_count == [640,1480,2700][quality], "rain budget")
		_expect(world.environment.glow_enabled == (quality > 0), "low profile disables glow")
		world.set_effects(quality, false, true, false)
		world.apply_preset(2)
		_expect(not world.shower.visible and not world.sun.shadow_enabled, "weather switch honors saved effects")
		world.apply_preset(0)
		_expect(world.birds.visible, "birds independent of rain particles")
		world.set_effects(quality, true, false, true)
		_expect(not world.birds.visible and world.sun.shadow_enabled, "shadows independent of birds")
		world.apply_preset(2)
		_expect(world.shower.visible and not world.birds.visible, "rain independent of birds")
		world.apply_preset(0)
		_expect(not world.birds.visible, "switching back respects birds toggle")
	world.set_effects(99, true, true, true)
	_expect(world.get_effects() == defaults, "unknown quality is clamped")
	var full_sky: Material = world.environment.sky.sky_material
	var signals_before := changed.size()
	world.set_low_spec(true)
	world.set_effects(2, true, true, true)
	_expect(world.environment.sky.sky_material != full_sky and not world.bounce.visible, "low-spec override survives user settings")
	world.set_low_spec(false)
	_expect(world.get_effects() == defaults and world.bounce.visible, "low-spec override restores full settings")
	_expect(changed.size() == signals_before, "budget changes must not signal a weather change")
	for city_preset in 3:
		world.apply_preset(city_preset)
		for profile in range(-1,9):
			world.set_chapter_profile(profile)
			var ambient: float = world.environment.ambient_light_energy
			var fog: float = world.environment.fog_density
			var has_birds: bool = world.birds.visible
			var wet: bool = world.shower.visible
			world.set_effects(3,true,true,true)
			world.set_chapter_profile(profile)
			var lean_energy: float = world.environment.ambient_light_energy
			world.apply_preset(city_preset)
			_expect(not world.sun.shadow_enabled and not world.bounce.visible and not world.environment.glow_enabled, "low-spec lights")
			_expect(not world.birds.visible and not world.shower.visible and not world.is_processing(), "no hidden weather processing")
			_expect(is_equal_approx(lean_energy,world.environment.ambient_light_energy) and (world.environment.background_mode == Environment.BG_COLOR) == (profile == 2), "stable low-spec grade")
			_expect(is_equal_approx(fog,world.environment.fog_density), "retain chapter depth")
			world.set_effects(2,true,true,true)
			_expect(world.environment.sky.sky_material == full_sky and world.bounce.visible and world.sun.shadow_enabled, "full sky restored")
			_expect(is_equal_approx(ambient,world.environment.ambient_light_energy) and world.birds.visible == has_birds and world.shower.visible == wet, "restore exact weather grade")
	paused = false
	host.queue_free()
	await process_frame
	print("Atmosphere failures: ",failures)
	quit(0 if failures == 0 else 1)
