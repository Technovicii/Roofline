extends "res://tests/v64_pilot.gd"
func _initialize():run.call_deferred()
func run():
    await launch_game()
    var stage:Node
    game.settings.options.quality=2
    game.settings._apply("quality")
    if not await visit(2):
        await report("CHIMING_HALL")
        return
    stage=story.stage
    var hall=stage.find_child("ChimingHall*",true,false)
    if not check(is_instance_valid(hall),"Chiming Hall attached"):
        await report("CHIMING_HALL")
        return
    var old_contacts:=0
    var additions:Array[String]=[]
    var gangway:Array[String]=[]
    var crown:Array[String]=[]
    for c:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        if c.has_meta(&"cinema_station_bearing"):
            additions.append(c.get_meta(&"cinema_station_bearing"))
        elif c.has_meta(&"cinema_station_gangway"):
            gangway.append(c.get_meta(&"cinema_station_gangway"))
        elif c.has_meta(&"cinema_ticket_crown"):
            crown.append(c.get_meta(&"cinema_ticket_crown"))
        else:old_contacts+=1
    check(old_contacts==1571,"original station contact count")
    gangway.sort()
    check(gangway==["Gangway","LayBy"],"two gangway contacts")
    crown.sort()
    check(crown==["East","West"],"two matched roof crowns")
    additions.sort()
    check(additions==["AccessBay","RainCabinet","RunnerBeam"],"three named new contacts")
    check(hall.find_children("*","CollisionShape3D",true,false).is_empty(),"station model has no contacts")
    for kind in ["NavigationRegion3D","Camera3D","Light3D","Area3D","AnimationPlayer","Skeleton3D","CollisionObject3D"]:
        check(hall.find_children("*",kind,true,false).is_empty(),"non-gameplay "+kind)
    check(hall.find_children("Moraine_*","MeshInstance3D",true,false).size()==16,"16 ground strips")
    check(hall.find_children("Borough_*","MeshInstance3D",true,false).size()==16,"16 ridge strips")
    check(hall.find_children("Palace_*","MeshInstance3D",true,false).size()>=4,"landmark geometry")
    var panes=hall.find_children("Glass_*","MeshInstance3D",true,false)
    check(panes.size()==7,"6 vaulted light-wells + rear fan")
    var translucent:=true
    for panel in panes:
        translucent=translucent and panel.material_override.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and panel.material_override.albedo_color.a<.5 and not panel.material_override.emission_enabled
    check(translucent,"windows across tower sightline remain translucent")
    var sky=hall.find_child("Borough_N_0",true,false)
    check(sky.material_override.emission==Color.BLACK and sky.material_override.emission_texture!=null,"hillside self-illumination from window mask only")
    check(hall.find_children("Infill_Arch_*","MeshInstance3D",true,false).size()==7,"seven cast-and-turned column pairs")
    var tread_ok:=true
    var surfaces:=0
    for row in preload("res://game/openstory/station.gd").SURVEY:
        var tread=hall.find_child("Plaza_"+row[0],true,false)
        if not tread:continue
        surfaces+=1
        var limit:AABB=tread.global_transform*tread.get_aabb()
        tread_ok=tread_ok and absf(limit.end.y-row[6])<=.04 and limit.position.y>=row[6]-.001
        tread_ok=tread_ok and limit.position.x>=row[1]-.001 and limit.end.x<=row[2]+.001
        tread_ok=tread_ok and limit.position.z>=-row[4]-.001 and limit.end.z<=-row[3]+.001
    check(surfaces==16 and tread_ok,"16 inset treads within surveyed footprint and 4 cm crown")
    var runtime_triangles:=0
    var complete:=true
    for m: MeshInstance3D in hall.find_children("*","MeshInstance3D",true,false):
        runtime_triangles+=m.mesh.surface_get_array_index_len(0)/3
        var fmt:int=m.mesh.surface_get_format(0)
        complete=complete and m.mesh.get_surface_count()==1 and fmt&Mesh.ARRAY_FORMAT_TEX_UV!=0 and fmt&Mesh.ARRAY_FORMAT_TANGENT!=0 and fmt&Mesh.ARRAY_FORMAT_COLOR!=0 and fmt&Mesh.ARRAY_FORMAT_NORMAL!=0
        if m.name.begins_with("Moraine_"):
            complete=complete and m.material_override is StandardMaterial3D and m.material_override.uv1_world_triplanar
    check(complete,"single surfaces, all vertex streams and terrain material")
    print("station cinema triangles ",runtime_triangles)
    for i in [3,0,2]:
        game.settings.options.quality=i
        game.settings._apply("quality")
        await ticks(19)
        check(hall.find_child("Rose_Mechanical",true,false).is_visible_in_tree(),"clock retained "+str(i))
        check(hall.find_child("Spruce_N_0",true,false).is_visible_in_tree()==(i!=3),"foliage LOD "+str(i))
        check(not stage.find_child("Sky_Arcades_00",true,false).is_visible_in_tree(),"old horizon hidden "+str(i))
    for ref in [Vector3(.36,0.,9.6),Vector3(-.28,4.8,6.47)]:
        await ready_at(ref,Vector3.FORWARD)
        key(KEY_SHIFT)
        key(KEY_W)
        await ticks(43)
        release()
        check(p.position.z<ref.z-3.2 and absf(p.position.y-ref.y)<.05,"real sprint on arcade surface")
    var first:bool=p.first_person
    await tap(KEY_V)
    check(p.first_person!=first,"perspective switch")
    await tap(KEY_V)
    check(p.first_person==first,"perspective restored")
    await report("CHIMING_HALL")
