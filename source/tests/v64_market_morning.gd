extends "res://tests/v64_market_porcelain.gd"
## Real settings transitions without saving them. The gallery must not
## disable the ledger's original wood, retint a mission prop or cast a
## dynamic shadow, and must release its references on district exit.
var morning
var loc
var reserved:={}
func tech()->void:
    loc=w.find_child("MirrorQuay*",true,false).get_parent()
    morning=w.find_child("PorcelainMorning",true,false)
    check(is_instance_valid(morning),"Firing court is attached to the story")
    if not is_instance_valid(morning):return
    var stone:Dictionary={}
    var cedar:Dictionary={}
    var loft:=0
    var masonry:=0
    for chunk in loc.find_children("*","MeshInstance3D",true,false):
        for k in chunk.mesh.get_surface_count():
            var mat=chunk.mesh.surface_get_material(k)
            var shown=chunk.get_surface_override_material(k)
            if mat.resource_name=="Pitted render":
                masonry+=1
                stone[shown]=true
                check(shown is ShaderMaterial and shown.get_shader_parameter("pigment")==mat.albedo_texture,"Reuses stone texture on "+String(chunk.name))
            elif chunk.name=="MirrorQuay_5_1" and mat.resource_name=="Weathered larch":
                loft+=1
                cedar[shown]=true
                check(shown is ShaderMaterial and shown.get_shader_parameter("relief")==mat.normal_texture,"Reuses larch map")
            elif mat.resource_name=="Weathered larch" and chunk.name in ["MirrorQuay_4_4","MirrorQuay_4_5"]:
                reserved[chunk]=k
    check(stone.size()==1 and cedar.size()==1 and masonry==26 and loft==1,"One stone material and one local larch")
    check(reserved.size()==2,"Leave the two original close-grain decks to Vista")
    check(morning.get_child_count()==3,"Exactly three practicals")
    for lamp in morning.get_children():
        check(lamp is SpotLight3D and not lamp.shadow_enabled and lamp.spot_range<4.5 and lamp.distance_fade_enabled and lamp.distance_fade_begin+lamp.distance_fade_length<=22.,"Short reach: "+String(lamp.name))
    check(morning.find_children("*","CollisionObject3D",true,false).is_empty(),"Nothing new to hit")
func apply_preset(quality:int,quiet:bool,film:bool,label:String)->void:
    game.settings.options.quality=quality
    game.settings.options.reduced_motion=quiet
    game.settings._apply("quality")
    game.settings._apply("reduced_motion")
    var vista=w.vista
    if vista.has_method("set_film_enabled"):vista.set_film_enabled(film)
    await tick(64)
    var count:=0
    for spot in morning.get_children():
        if spot.is_visible_in_tree():count+=1
    var active:=bool(vista.has_method("is_film_active") and vista.is_film_active())
    var economy:bool=game._graphics_economy
    print("MORNING_PROFILE ",label," q=",quality," quiet=",quiet," eco=",economy," film=",active," lamps=",count)
    check(economy==(quality==3),"Applied economy state "+label)
    if quality!=2 or quiet or not film:check(not active,"No film on a neutral view "+label)
    check(count==(0 if economy or quality==0 else (3 if active else 2)),"Fine gallery lamp only when film is active "+label)
    for tile in reserved:
        check((tile.get_surface_override_material(reserved[tile])!=null)==(not economy),"Separate deck slots "+label)
    check(s.flow=="play" and p.is_on_floor() and int(s.marks[0][0])==0,"No story change "+label)
    await photo(label)
func journey()->void:
    if not await start_story():return
    tech()
    if failures:return
    if not await run_legs(THROUGH_MARKET.slice(0,7)+TO_LIFT,"Waterfront from the market"):return
    p.pitch=-.028
    if not await enter_wind(180):check(false,"Entered through opening");return
    p.pitch=.135
    if not await run_legs(HILL.slice(0,1),"Under coffer"):return
    await angle(134.76,-141.17)
    await apply_preset(2,false,true,"221-daylight")
    await apply_preset(2,true,true,"222-reduced")
    await apply_preset(1,false,true,"223-balanced")
    await apply_preset(0,false,true,"224-light")
    await apply_preset(3,true,true,"225-economy")
    await apply_preset(2,false,false,"226-neutral")
    await apply_preset(2,false,true,"227-restored")
    if not await run_legs(HILL.slice(1,4),"Dual burners"):return
    await angle(140.26,-153.73)
    await apply_preset(2,false,true,"231-hearth")
    await apply_preset(3,false,true,"232-economy-hearth")
    await apply_preset(2,false,true,"233-normal-hearth")
    if not await run_legs(HILL.slice(4)+BELLS+TO_PIER+UPPER.slice(10),"Over the new soffit to the paper shop"):return
    await tick(21)
    check(s._nearest(p.position)=="optional2_a","Independent handoff")
    var former=weakref(morning)
    reserved.clear()
    s.leave()
    await tick(38)
    check(not is_instance_valid(former.get_ref()),"No lights retained on exit")
func _test()->void:
    await journey()
    print("MARKET_MORNING_PROFILE ",total-failures,"/",total)
    quit(1 if failures else 0)
