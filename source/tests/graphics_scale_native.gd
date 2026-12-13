extends SceneTree
## Godot --rendering-method gl_compatibility --audio-driver Dummy --script tests/graphics_scale_native.gd
## Count independent 4px bars drawn by 3D and canvas shaders. Reading back the
## viewport verifies effective internal resolution, not just a property value.
const Profile = preload("res://game/graphics_profile.gd")
var gfx := Profile.new()
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Native OpenGL required. Omit --headless.")
		quit(1)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var quad := MeshInstance3D.new()
	var shape := QuadMesh.new()
	shape.size = Vector2(2,2)
	quad.mesh = shape
	quad.position.z = -1
	var surface := ShaderMaterial.new()
	surface.shader = Shader.new()
	surface.shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() { ALBEDO = vec3(mod(floor(FRAGCOORD.x / 4.0), 2.0)); }
"""
	quad.material_override = surface
	root.add_child(quad)
	var ui := ColorRect.new()
	ui.size = Vector2(2560, 80)
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = """
shader_type canvas_item;
void fragment() { COLOR = vec4(vec3(mod(floor(FRAGCOORD.x / 4.0), 2.0)), 1.0); }
"""
	ui.material = ink
	root.add_child(ui)
	root.size_changed.connect(gfx.resize)
	root.size = Vector2i(1280, 720)
	await _check(0, 0, 0)
	await _check(Profile.IGPU, 0, 960)
	await _check(Profile.IGPU, 1, 800)
	await _check(Profile.IGPU, 2, 704)
	await _check(2, 0, 0)
	root.size = Vector2i(1920, 1080)
	await _check(Profile.IGPU, 0, 960)
	await _check(0, 0, 0)
	gfx.release()
	print("Native 3D scaling failures: ", failures)
	quit(1 if failures else 0)

func _check(profile: int, tier: int, expected: int) -> void:
	gfx.tier = tier
	gfx.apply(root, profile)
	for frame in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var canvas := _bars(image, 30)
	var scene := _bars(image, image.get_height() / 2)
	var actual := image.get_size()
	if expected == 0:
		expected = actual.x # Kiosk compositors can keep their own fullscreen size.
	var ok := canvas == actual.x and scene == expected and gfx.target.x == expected
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", "GL ", actual, " profile=", profile, " tier=",tier,
			"  detected 3D width=", scene, " expected=", expected," canvas=",canvas)

func _bars(image: Image, y: int) -> int:
	var count := 1
	var was := image.get_pixel(0, y).r > 0.5
	for x in range(1, image.get_width()):
		var lit := image.get_pixel(x, y).r > 0.5
		if was != lit: count += 1
		was = lit
	return count * 4
