extends "res://tests/cinema_market_profiles_d.gd"
# Views obtained at reachable street corners only. Same entry, commands and
# camera in candidate and baseline. No pose or location injection.
func frame(label:String,vec:Vector3,pitch:float,first:bool)->void:
    if label=="D-01-residence":
        for at in [Vector3(-27.82,0.,10.65),Vector3(-37.23,0.,10.73),Vector3(-37.23,0.,12.1)]:
            if not check(await walk(at,.345),"Approach Bath from south side "+str(at)):return
        await super.frame("Ground-01-residence",Vector3(-.24,0,-1),.15,true)
        for at in [Vector3(-37.23,0.,10.73),Vector3(-27.82,0.,10.65),Vector3(-27.82,0.,-.53)]:
            if not check(await walk(at,.345),"Return along same original lane "+str(at)):return
    elif label=="D-03-roastery-and-workshop":
        if "portal" in args:
            if not check(await walk(Vector3(-11.10,0.,-33.73),.345),"Original loading-lane approach"):return
            await super.frame("Ground-03-shut-kiln-entrance",Vector3(-1.,0.,-.24),.09,true)
            if "portal_clear" in args:
                if not check(await walk(Vector3(-14.87,0.,-35.073),.26),"Walk on existing ground directly beneath high eave"):return
                var mask:=PhysicsRayQueryParameters3D.create(Vector3(-14.89,1.50,-35.073),Vector3(-16.7,1.50,-35.073),1,[p.get_rid()])
                var door:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(mask)
                if not check(not door.is_empty() and absf(door.position.x+16.)<.02,"Closed entrance still stops at the unmodified original wall"):return
                if not check(await walk(Vector3(-11.10,0.,-33.73),.345),"Back into unchanged public corridor from high eave"):return
            if not check(await walk(Vector3(-11.17,0.,-29.70),.345),"Return from working entrance on old street"):return
            if "portal_only" in args:return
        for at in [Vector3(-12.51,0.,-44.4),Vector3(-12.47,0.,-48.28)]:
            if not check(await walk(at,.345),"North transverse corner "+str(at)):return
        await super.frame("Ground-02-kiln",Vector3(-.94,0.,.56),.17,true)
        if not check(await walk(Vector3(-12.51,0.,-44.4),.345),"Rejoin original lane opposite kiln entry"):return
    elif str(label).begins_with("D-1"):await super.frame(label,vec,pitch,first)
