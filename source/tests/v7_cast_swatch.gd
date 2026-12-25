extends SceneTree
## Neutral in-engine wardrobe study, not a gameplay camera. Use in native GL:
## --script res://tests/v7_cast_swatch.gd -- <output-directory>
const Cast = preload("res://game/v6_cast.gd")
const SHOW = [
    ["xuyao",""],["shenheng",""],["zhou",""],["linran",""],
    ["aqi",""],["florist",""],["worker",""],["gubo",""],
    ["linran","Man"], ["xuyao","Fang"], ["zhou","Su"], ["boss","Qin"],
    ["father","Tao"], ["mother","Deng"], ["gubo","Guo"], ["worker","Yi"]]
var out: String
var scene := Node3D.new()
var cam := Camera3D.new()
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
    var args:=OS.get_cmdline_user_args()
    out=args[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.size=Vector2i(600,620)
    root.add_child(scene)
    var world:=WorldEnvironment.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("364250")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("D2DFF5")
    env.ambient_light_energy=.56
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    world.environment=env
    scene.add_child(world)
    var sun:=DirectionalLight3D.new()
    sun.light_color=Color("FFEACE")
    sun.light_energy=1.41
    sun.rotation_degrees=Vector3(-34,155,0)
    scene.add_child(sun)
    var rim:=DirectionalLight3D.new()
    rim.light_color=Color("C1DDFF")
    rim.light_energy=1.49
    rim.rotation_degrees=Vector3(-17,-53,0)
    scene.add_child(rim)
    scene.add_child(cam)
    cam.fov=29.
    cam.current=true
    for pair in SHOW:
        var title:String=pair[1] if pair[1] else pair[0]
        var path:String=("res://assets/v64/workers/"+pair[1]+".glb") if pair[1] else ""
        var actor:=Cast.make(pair[0], path)
        scene.add_child(actor)
        actor.set_process(false)
        var eye: Node3D=actor._eyes
        var target:=eye.global_position + Vector3(0,-.1,.022)
        cam.position=target+Vector3(.49,-.034,-1.07)
        cam.look_at(target)
        await process_frame
        RenderingServer.force_draw(false,1./60.)
        var img:=root.get_texture().get_image()
        if img.save_jpg(out.path_join(title+".jpg"),.965)!=OK:
            quit(1)
            return
        print("V7 STUDY ",title)
        actor.free()
    quit(0)
