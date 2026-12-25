extends "res://tests/v7_market_survey.gd"
## Supplementary regression. Starts at the real menu, uses the real settings and
## story, checks that authored objects never acquire gameplay responsibilities.
func run()->void:
    await launch_game()
    var eco:bool="economy" in args
    await profile(3 if eco else 2)
    if not await visit(0):
        await report("CINEMA_MARKET")
        return
    w=story.stage
    layer=w.get_node_or_null("TeaEscarpment")
    if not check(is_instance_valid(layer),"Cinema: Blender artwork installed"):
        await report("CINEMA_MARKET")
        return
    var collision:=measure()
    check(not layer.is_processing() and not layer.is_physics_processing(),"Cinema: no tick")
    for type in ["CollisionShape3D","CollisionObject3D","Camera3D","NavigationRegion3D","Light3D","AudioStreamPlayer3D"]:
        check(layer.find_children("*",type,true,false).is_empty(),"Cinema: no "+type)
    check(layer._batches.size()==layer._tiers.size(),"Cinema: grade index bound")
    var full:=0
    var detail:=0
    var scenery:=0
    var high:=0
    var neutral:=true
    var complete:=true
    for i in layer._batches.size():
        var n:MultiMeshInstance3D=layer._batches[i]
        full+=n.multimesh.instance_count
        neutral=neutral and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        complete=complete and n.material_override!=null and n.multimesh.mesh.get_surface_count()==1
        if n.name.begins_with("Shop"):detail+=n.multimesh.instance_count
        elif n.name.begins_with("Quarter"):scenery+=n.multimesh.instance_count
        elif n.name.begins_with("Mossbank"):high+=1
    print("CINEMA_MARKET_CELLS ",layer._batches.size()," / instances ",full," / street ",detail," / houses ",scenery," / slopes ",high)
    check(detail>0 and scenery>0 and high==4,"Cinema: street and all four ridgelines")
    check(neutral and complete,"Cinema: PBR materials, neutral shadow pass")
    if eco:check(layer._daymarks.size()==1,"Cinema: lantern held at low-power boot")
    for grade in [2,0,1,3,2]:
        await profile(grade)
        var q:int=0 if grade==3 else grade
        var matched:=true
        for i in layer._batches.size():
            var n:MultiMeshInstance3D=layer._batches[i]
            matched=matched and n.visible==(q>=layer._tiers[i])
        check(matched,"Cinema: grade "+str(grade))
        check(collision==measure(),"Cinema: fixed collision "+str(grade))
    var mounts=w.get_node("BellworkV7")._ridge
    check(mounts.size()==1 and mounts[0].name.begins_with("RidgeRiverLantern") and mounts[0].material_override==w.vista._mountain,"Cinema: original reply attached to viaduct")
    var stale:WeakRef=weakref(layer)
    story.leave()
    await ticks(14)
    check(stale.get_ref()==null,"Cinema: released on departure")
    await report("CINEMA_MARKET")
