extends Node3D
## Static workshop lamps, reused surfacing and one fine-profile textile display.
## No screen or camera operations; no new gameplay collision.
const Stone = preload("res://game/openstory/market_mortar.gdshader")
const Boards = preload("res://game/openstory/market_larch.gdshader")
const CABINET := "res://assets/v63/market/market_weaver.glb"
const LOFT := "MirrorQuay_5_1"
var _stone:ShaderMaterial
var _boards:ShaderMaterial
var _soffit:SpotLight3D
var _display:Node3D
var _showing:=false

func dress(piece:MeshInstance3D,index:int,slot:Material)->void:
    if piece.material_override or piece.get_surface_override_material(index):return
    var original:=slot as StandardMaterial3D
    if not original or not original.albedo_texture or not original.normal_texture:return
    if original.resource_name=="Pitted render":
        if not _stone:_stone=_finish(original,Stone)
        piece.set_surface_override_material(index,_stone)
    elif piece.name==LOFT and original.resource_name=="Weathered larch":
        if not _boards:_boards=_finish(original,Boards)
        piece.set_surface_override_material(index,_boards)

func _finish(m:StandardMaterial3D,surface:Shader)->ShaderMaterial:
    var mat:=ShaderMaterial.new()
    mat.shader=surface
    mat.set_shader_parameter("pigment",m.albedo_texture)
    mat.set_shader_parameter("relief",m.normal_texture)
    return mat

func hang()->void:
    add_to_group(&"roofline_detail_profile")
    _soffit=_practical("DryingLoft",Vector3(134.97,7.353,146.07),Vector3(134.84,5.235,146.72),"ffdec1",2.74,4.44,65.)
    for kiln in [["FireWest",133.162,152.654],["FireEast",137.20,152.31]]:
        var at:=Vector3(kiln[1],8.87,kiln[2]-1.435)
        _practical(kiln[0],at,at+Vector3(.01,-.986,-1.58),"ff9a4c",4.08,4.22,62.)

func set_low_spec(eco:bool)->void:
    # Economy and Performance shut down all three. Reserve the ceiling return
    # for the fine daylight profile, including its reduced-motion opt-out.
    if not is_instance_valid(_soffit):return
    var stage:=get_parent()
    var director:=stage.get_parent() if is_instance_valid(stage) else null
    var game=director.get("game") if is_instance_valid(director) and "game" in director else null
    var world=game.get("world") if is_instance_valid(game) and "world" in game else null
    var grade:=int(world.get("_quality")) if is_instance_valid(world) and "_quality" in world else 0
    var open:=not eco and grade in [1,2]
    if visible!=open:visible=open
    var vista=stage.get("vista") if is_instance_valid(stage) and "vista" in stage else null
    var fine:bool=open and grade==2 and is_instance_valid(vista) and vista.has_method("is_film_active") and vista.is_film_active()
    if _soffit.visible!=fine:_soffit.visible=fine
    # A quality notification can arrive just before comfort is applied.
    # Never reload the display on an outdated film state in that interval.
    if fine and "settings" in game and is_instance_valid(game.settings):
        fine=not bool(game.settings.options.get("reduced_motion",false))
    _cabinet(fine)

func _practical(label:String,at:Vector3,aim:Vector3,tint:String,energy:float,reach:float,angle:float)->SpotLight3D:
    var lamp:=SpotLight3D.new()
    add_child(lamp)
    lamp.name=label
    lamp.position=at
    lamp.basis=Basis.looking_at(aim-at,Vector3.UP)
    lamp.light_color=Color(tint)
    lamp.light_energy=energy
    lamp.light_specular=.22
    lamp.spot_range=reach
    lamp.spot_angle=angle
    lamp.spot_attenuation=.81
    lamp.distance_fade_enabled=true
    lamp.distance_fade_begin=12.
    lamp.distance_fade_length=10.
    lamp.shadow_enabled=false
    return lamp

func _cabinet(fine:bool)->void:
    # One glass bay at the bottom of the ramp. Keep the glass already in
    # the scene. No preloaded mesh or retained copy on entry-level profiles.
    if _showing==fine:return
    _showing=fine
    if not fine:
        if is_instance_valid(_display):
            _display.hide()
            _display.queue_free()
            _display=null
        return
    if not ResourceLoader.exists(CABINET):return
    var scene:=load(CABINET) as PackedScene
    if not scene:return
    var frame:=scene.instantiate() as Node3D
    if not frame:return
    var panel:=frame as MeshInstance3D
    if not panel:panel=frame.find_child("WeaversWindow",true,false) as MeshInstance3D
    if not panel or not panel.mesh:
        frame.free()
        return
    panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    panel.visibility_range_end=64.
    panel.visibility_range_end_margin=6.
    get_parent().add_child(frame)
    _display=frame
