extends "res://tests/v64_pilot.gd"
## Real F5 path; switches the original game settings, samples the resident
## geometry's collision footprint, the old scripted signs and the LOD bands.
## To inspect the initial low-spec path: ... --script ...gd -- economy
var w
var layer
func _initialize()->void:
    run.call_deferred()

func profile(q:int)->void:
    game.settings.options.quality=q
    game.settings._apply("quality")
    await ticks(9)

func measure()->Array:
    var out: Array=[]
    var geo: StaticBody3D=w.get_node("DistrictCollision")
    for owner in geo.get_shape_owners():
        var shapes: Array=[]
        for i in geo.shape_owner_get_shape_count(owner):
            var s:=geo.shape_owner_get_shape(owner,i)
            shapes.append([s.get_rid(),s.size] if s is BoxShape3D else [s.get_rid()])
        out.append([owner,geo.shape_owner_get_transform(owner),geo.is_shape_owner_disabled(owner),shapes])
    return out

func run()->void:
    await launch_game()
    var economy_boot:bool="economy" in args
    await profile(3 if economy_boot else 2)
    if not await visit(0):
        await report("MARKET_SURVEY")
        return
    w=story.stage
    layer=w.get_node_or_null("BellworkV7")
    if not check(layer!=null,"V7: visual overlay present"):
        await report("MARKET_SURVEY")
        return
    if economy_boot:
        check(not layer._ready_to_draw,"V7: direct economy entry skips kit creation")
        await profile(2)
    var collision:=measure()
    check(collision.size()>200,"Market has a physical district")
    print("BELLWORK_STATIC ",collision.size()," shape owners")
    check(layer.find_children("*","CollisionObject3D",true,false).is_empty(),"V7: visual overlay has no bodies")
    check(layer.find_children("*","CollisionShape3D",true,false).is_empty(),"V7: visual overlay has no shapes")
    check(layer.find_children("*","NavigationRegion3D",true,false).is_empty(),"V7: visual overlay has no nav")
    check(layer.find_children("*","Light3D",true,false).is_empty(),"V7: no extra lighting")
    check(layer.find_children("*","Camera3D",true,false).is_empty(),"V7: no extra cameras")
    check(not layer.is_processing() and not layer.is_physics_processing(),"V7: static, no motion callback")
    var seen:int=0
    var largest:=0
    var shadow:=0
    var horizon:=0
    var geometry:=0
    for section in layer.find_children("*","MultiMeshInstance3D",true,false):
        seen+=section.multimesh.instance_count
        geometry+=1
        largest=maxi(section.multimesh.instance_count,largest)
        if section.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:shadow+=1
        if section.name.begins_with("Ridge") and section.material_override==w.vista.get("_mountain"):horizon+=1
    print("BELLWORK_CELLS ",geometry," / original horizon shader ",horizon," / placements ",seen," / max local batch ",largest)
    check(geometry>0 and horizon>0,"V7: follows existing terrain and film response")
    check(shadow==0,"V7: all additions shadow-pass neutral")
    check(layer._bands.size()==3,"V7: three art bands")
    for q in [2,1,0,3,2]:
        await profile(q)
        var visible_bands:=0
        for band in layer._bands:
            if band.visible:visible_bands+=1
        var restored:=true
        for row in layer._dressed:
            if row[0].get_surface_override_material(row[1])!=row[3 if q in [1,2] else 2]:restored=false
        print("BELLWORK_QUALITY ",q," bands=",visible_bands," restored=",restored)
        check(visible_bands==(0 if q==3 else q+1),"V7: grade %d"%q)
        check(restored,"V7: material binding %d"%q)
        check(collision==measure(),"V7: exact collision snapshot %d"%q)
    var stale:WeakRef=weakref(layer)
    story.leave()
    await ticks(14)
    check(stale.get_ref()==null,"V7: released with district on departure")
    await report("MARKET_SURVEY")
