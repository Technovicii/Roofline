extends "res://tests/v64_market_traverse.gd"
## Optional western shortcut. Enter the ground well, catch the paper studio
## with E, release and re-tap jump, then turn east for the last two grips.
func fly()->void:
    if not await start_story():return
    await start(Vector3(-171.,0.,151.),Vector3.BACK)
    p.yaw=PI
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(218)
    check(p.glide.active and p.glide.hovering,"Kite well")
    if "rescue" in OS.get_cmdline_user_args():
        key(KEY_W,true)
        await tick(64)
        key(KEY_SPACE,false)
        await tick(21)
        clear()
        await tick(86)
        check(p.is_on_floor() and p.position.y<.16 and p.position.z>155.2,"Miss the edge and run beneath the two brackets")
        if not await run_legs([[-171.,-151.,0.]],"Street back to the wind shaft"):return
        p.yaw=PI
        p.aim.rotation.y=p.yaw
        key(KEY_SPACE,true)
        await tick(218)
        check(p.glide.active and p.glide.hovering,"Retry without relocation")
    await photo("011-studio")
    var deviation:=0.
    for arg in OS.get_cmdline_user_args():
        if arg.is_valid_float():deviation=float(arg)
    p.yaw=PI+deg_to_rad(deviation)
    p.aim.rotation.y=p.yaw
    key(KEY_W,true)
    key(KEY_E,true)
    var held_on:=false
    var climbed:=false
    for i in 141:
        await tick(1)
        if trace and i%4==0:print("LIP ",i," ",p.position," ",p.state)
        if not held_on and p.state=="hang":
            held_on=true
            clear()
            await tick(6)
            key(KEY_SPACE,true)
            await tick(3)
            key(KEY_SPACE,false)
        if p.is_on_floor() and p.position.y>16.4:
            climbed=true;break
    clear()
    await tick(22)
    check(held_on and climbed,"Real edge of the low brace")
    if not climbed:return
    await photo("020-brace")
    var tail:=[[-171.,-161.,18.47,0.,5.71],[-163.,-161.,19.94,0.,7.71],[-161.,-146.,22.2,12.11,8.1],[-146.,-146.,24.74,12.24,8.2]]
    if not await run_legs(tail,"Up the frame"):return
    await tick(16)
    check(s._nearest(p.position)=="lookout","At the real viewpoint")
    if not "survey" in OS.get_cmdline_user_args():return
    await angle(-144.,-81.)
    await photo("030-kiln")
    if not await run_legs(KILNS.slice(0,1),"Fly down to the chimney"):return
    await photo("040-furnace")
    # These last two headroom checks start from independent marked surfaces.
    await start(w.anchors.echo_2,Vector3.LEFT)
    if not await run_legs(HEADLAND,"Come down to the salt landing"):return
    await angle(96.,-81.)
    await photo("050-salt")
    if not await run_legs(LONGSAIL,"On top of the paper factory"):return
    await angle(105.5,-84.1)
    await photo("060-paper")
    await start(Vector3(-134.,0.,-60.),Vector3.LEFT)
    p.yaw=.5*PI
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(137)
    check(p.glide.hovering,"Tea-house elevation")
    await photo("070-tea")
    clear()
func _test()->void:
    await fly()
    print("MARKET_KITE ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
