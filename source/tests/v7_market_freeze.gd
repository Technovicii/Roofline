extends SceneTree
## Before actors, before possible repair events. These two digests were
## recorded against the original V6.4 builder on Godot 4.5.1 x86_64 and
## checked again against V7. Regenerate for a changed map or engine ABI.
const COLLISION_SHA := "46f79e6112248115660a8ff174f2057ccf0c95ca75da63b28e5684acf883c6ec"
const NAV_SHA := "a0cbc21778daefa2b5d6b585b8d551a34960840d54f3da0ce58eacb88eeab6a3"

func _initialize()->void:
    audit.call_deferred()

func digest(data:Variant)->String:
    var result:=HashingContext.new()
    result.start(HashingContext.HASH_SHA256)
    result.update(var_to_bytes(data))
    return result.finish().hex_encode()

func audit()->void:
    # Loading the same builder independently keeps the V6.4 control simple:
    # this fixture can run unmodified on an intact V6.4 checkout as well.
    var stage=load("res://game/openstory/stage.gd").new()
    root.add_child(stage)
    stage.location=0
    stage._static=StaticBody3D.new()
    stage._geo=Node3D.new()
    stage.add_child(stage._static)
    stage.add_child(stage._geo)
    stage._water_mat.shader=load("res://game/openstory/water.gdshader")
    load("res://game/openstory/market.gd").new().build(stage)
    var shapes:Array=[]
    for s in stage.find_children("*","CollisionShape3D",true,false):
        shapes.append([s.global_transform,s.shape.size if s.shape is BoxShape3D else s.shape.get_class(),s.disabled,s.get_parent().collision_layer,s.get_parent().collision_mask])
    var physical:=digest(shapes)
    var navigation:=digest([stage.anchors,stage.atlas,stage.bounds,stage.fall_y,stage.spawn_heading,stage.view_heading])
    print("V7_MARKET_FREEZE shapes=",shapes.size()," sha256=",physical," anchors=",stage.anchors.size()," and atlas=",navigation)
    stage.free()
    await process_frame
    quit(0 if physical==COLLISION_SHA and navigation==NAV_SHA else 1)
