extends "res://tests/v64_market_walk.gd"
## Each isolated stance asks the game's own shoe probe what it would play.
## This intentionally checks the selected material, not the driver's audio.
const Foley=preload("res://game/sound.gd")
const FEET:=[
    [135.,0.,146.12,0,"covered lane"],
    [135.,4.47,146.12,3,"dry loft"],
    [135.,7.8,146.12,3,"kiln roof"],
    [134.9,6.11,141.68,3,"throwing shelf"],
    [134.85,7.8,139.73,3,"short eave"],
    [124.425,6.38,146.1,3,"western overhang"],
    [129.41,7.8,147.44,3,"western eave"],
    [140.32,9.61,141.61,3,"kiln gallery"],
    [140.31,13.66,155.407,3,"kiln cap"],
    [135.78,13.66,150.37,3,"north wing board"],
    [132.67,15.57,139.76,3,"bell deck"],
    [128.31,17.4,139.71,3,"first cantilever"],
    [125.41,19.31,139.77,3,"high wing board"],
    [131.,0.,146.3,0,"western street"]
]
func _test()->void:
    await boot()
    var f:=Foley.new()
    for row in FEET:
        var foot:=Vector3(row[0],row[1],row[2])
        await start(foot,Vector3.FORWARD)
        check(p.is_on_floor() and p.position.distance_to(foot)<.15,row[4]+" footing")
        f.set_story_surface(0,p.position.y,p)
        check(f._surface_at_step()==row[3],row[4]+" selected sample")
    f.free()
    # These supports are below a ramp. Check their shape owners rather
    # than standing inside them, which would measure the ramp instead.
    var masonry:=0
    for row in preload("res://game/openstory/market_quays.gd").LOTS:
        if row[0] not in ["KilnCore","KilnFire","KilnRoofStem","CeramicEast"]:continue
        var at:=Vector3(.5*(row[1]+row[2]),.5*(row[5]+row[6]),-.5*(row[3]+row[4]))
        for owner in w._static.get_children():
            if not owner is CollisionShape3D or owner.position.distance_to(at)>.001:continue
            masonry+=1
            check(not owner.has_meta("v64_footstep"),row[0]+" retains original material")
    check(masonry==4,"All four buried supports retained")
    print("MARKET_PORCELAIN_SOUND ",total-failures,"/",total)
    quit(1 if failures else 0)
