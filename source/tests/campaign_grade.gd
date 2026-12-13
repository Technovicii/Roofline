extends SceneTree

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var shell := Node3D.new()
	root.add_child(shell)
	var world = load("res://game/visual_atmosphere.gd").install(shell)
	world.apply_preset(2)
	var city_fog: float = world.environment.fog_density
	var colors := {}
	for chapter in range(9):
		world.set_chapter_profile(chapter)
		assert(world.chapter_profile == chapter)
		assert(world.preset == 2)
		assert(world.shower.visible == (chapter == 7))
		assert(world.environment.ambient_light_energy >= 0.35)
		colors[str(world.environment.fog_light_color)] = true
		assert((world.environment.background_mode == Environment.BG_COLOR) == (chapter == 2))
	assert(colors.size() == 9)
	world.set_chapter_profile(-1)
	assert(world.environment.background_mode == Environment.BG_SKY)
	assert(is_equal_approx(world.environment.fog_density, city_fog))
	assert(world.shower.visible)
	print("Nine chapter lighting profiles and prior city rain restored")
	quit()
