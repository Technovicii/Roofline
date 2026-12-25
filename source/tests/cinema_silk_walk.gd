extends "res://tests/cinema_market_crossing_test.gd"
## Native follow camera. Only one scripted placement, on the existing street.
## All subsequent movement including both old/new seams stays on the live capsule.
func run()->void:
    await launch_game()
    game.settings.options.quality=3 if "economy" in args else 2
    game.settings._apply("quality")
    if not await visit(0):
        await report("SILK")
        return
    if "full" in args:
        print("DEFAULT F5 SPAWN ",p.position)
        for at in [Vector2(-3.,8.5),Vector2(-11.5,10.5),Vector2(-37.,10.5),Vector2(-62.5,10.5),Vector2(-69.,21.),Vector2(-79.,21.),Vector2(-105.,23.),Vector2(-110.5,28.5),Vector2(-111.,32.),Vector2(-128.,32.),Vector2(-149.,30.5),Vector2(-169.,29.5)]:
            if not await move_to(at.x,0.,at.y,"Old road "+str(at)):
                await report("SILK")
                return
    else:
        await ready_at(Vector3(-169.,0.,29.5),Vector3.LEFT)
    if "first" in args and not p.first_person:await tap(KEY_V)
    await face(Vector3.LEFT)
    await ticks(24)
    print("START ", "from uninterrupted spawn" if "full" in args else "from existing seam approach; only initial placement",p.position," camera ",root.get_camera_3d().global_position)
    snap("00-west-street")
    if "baseline" in args:
        await report("SILK")
        return
    await passage()
    await report("SILK")

func move_to(x:float,y:float,z:float,tag:String)->bool:
    return check(await walk(Vector3(x,y,z),.31),tag)
func passage()->void:
    if not await move_to(-178.7,0.,29.5,"Old kiln alley at west seam"):return
    snap("01-seam")
    if not await move_to(-185.8,0.,29.5,"First seamless ground connection"):return
    if "first" in args:
        await face(Vector3(-1.,0.,.08))
        await ticks(11)
        snap("01B-from-street")
    if not await move_to(-192.,0.,25.25,"Beyond original recovery line"):return
    await face(Vector3(-1.,.12,.45))
    await ticks(10)
    snap("02-court")
    if not await move_to(-197.2,0.,32.71,"Cross the weathered stone yard"):return
    if not await move_to(-205.6,0.,32.71,"Between the arcade's brick piers"):return
    await face(Vector3(0.,0.,1.))
    await ticks(10)
    snap("03-under-arches")
    if opengl and not shots.is_empty():
        key(KEY_W)
        await ticks(28)
        snap("03B-running-arcade")
        release()
        await ticks(22)
    if not await move_to(-205.6,0.,50.3,"Strip of playable yard under the new roof"):return
    if not await move_to(-207.4,0.,51.55,"Clear the loading stair projection"):return
    if not await move_to(-207.4,0.,54.42,"Circle around the crate landing"):return
    if not await move_to(-205.23,0.,54.42,"South wall start"): return
    if "skip-roof" not in args:
        if not check(await leap(Vector3.FORWARD,1.08),"Pull up the loading plinth"):return
        leg=2
        if not check(await leap(Vector3.FORWARD,3.18),"Grip the raised loading gallery"):return
        if not check(await leap(Vector3.FORWARD,5.35,6),"Cross to the iron hoist landing"):return
        if not check(await leap(Vector3.FORWARD,7.56,6),"Catch and mantle the roof catwalk"):return
        await face(Vector3(-.35,0.,1.))
        await ticks(14)
        snap("04-roof")
        if not await move_to(-205.24,7.56,37.45,"Roam the raised roof catwalk"):return
        if not await move_to(-205.42,7.56,43.76,"Reach unrailed recovery end"):return
        if not await move_to(-196.6,0.,43.76,"Drop to the yard"):return
        if not await move_to(-196.6,0.,55.71,"Run below the outer arcade") :return
        if not await move_to(-194.7,0.,55.71,"Return along the outer yard"):return
    else:
        if not await move_to(-195.0,0.,54.42,"Clear covered gallery on south side"):return
    if not await move_to(-186.5,0.,50.5,"Enter south seam at street height"):return
    if not await move_to(-174.7,0.,50.5,"Walk back into the historic kiln alley"):return
    snap("05-return")
    if "fall" in args:
        if not await move_to(-191.7,0.,50.5,"Return for boundary fall check"):return
        if not await move_to(-191.7,0.,54.1,"Stage beside new south retaining wall"):return
        await face(Vector3.BACK)
        key(KEY_W)
        await ticks(17)
        key(KEY_SPACE)
        await ticks(5)
        key(KEY_SPACE,false)
        var jumped_back:=false
        var end_z:=p.position.z as float
        var prev:=p.position as Vector3
        for i in range(85):
            await ticks(1)
            end_z=maxf(end_z,p.position.z)
            if p.position.distance_to(prev)>2.:
                jumped_back=true
                break
            prev=p.position
        release()
        await ticks(37)
        print("SILK_RESTORE crossed south edge z=",end_z," abrupt reposition=",jumped_back)
        check(end_z>57.9 and jumped_back and p.is_on_floor() and p.position.z<56.,"Old recovery works if you leave the public strip")
