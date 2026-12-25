extends "res://tests/v64_market_potter.gd"
## Fixed viewpoint comparisons in a new F5 story. The through-route and
## umbrella delivery itself run without player overrides in the parent test.
func talk_at(north:float,first:bool,cut:bool,keycode:Key,interrupt:=false)->void:
    if first!=p.first_person:await tap(KEY_V)
    await start(Vector3(131.32,0,143.024),Vector3.LEFT)
    p.pitch=-.174
    await angle(128.488,north)
    await tick(47)
    check(s._nearest(p.position)==POTTER,"Valid customer position")
    var body:Transform3D=p.avatar_pivot.global_transform
    var shot:Transform3D=p.camera.global_transform
    var lens:float=p.camera.fov
    var heading:=Vector2(p.yaw,p.pitch)
    var where:Vector3=p.global_position
    var before:bool=p.visible
    var passive=s._talk_cam
    await tap(KEY_E)
    check(s.flow=="dialog" and passive.current==cut and p.camera.current!=cut,"Only cut for a blocked view")
    check(s._portrait_actor_hidden==cut,"Runner is out of the portrait only")
    var static_frame:Transform3D=passive.global_transform
    await tick(26)
    check(static_frame==passive.global_transform and shot.is_equal_approx(p.camera.global_transform),"No camera drift")
    if interrupt:
        root.focus_exited.emit()
        await tick(6)
        check(paused and s.flow=="dialog" and passive.current==cut,"Focus signal leaves conversation paused")
        root.focus_entered.emit()
        await tap(KEY_F5)
        check(paused and s.flow=="dialog" and passive.current==cut,"F5 never takes over the current dialogue")
    await tap(keycode)
    check(s.flow=="play" and p.camera.current and not passive.current and not s._portrait_actor_hidden,"Resume")
    check(p.visible==before and p.first_person==first and heading==Vector2(p.yaw,p.pitch),"Perspective and aim restored")
    check(shot.is_equal_approx(p.camera.global_transform) and is_equal_approx(lens,p.camera.fov),"Original transform and lens")
    check(p.global_position.distance_to(where)<.001 and p.avatar_pivot.global_transform.is_equal_approx(body),"No steering or displacement")
    await tick(24)

func _test()->void:
    if not await start_story():quit(1);return
    await talk_at(-143.024,false,true,KEY_ESCAPE,true)
    await talk_at(-142.16,false,false,KEY_ENTER)
    await talk_at(-143.024,true,false,KEY_ESCAPE)
    game.settings.options.reduced_motion=true
    game.apply_graphics_profile(3)
    await talk_at(-143.024,false,true,KEY_ENTER,true)
    await tap(KEY_E)
    check(s.flow=="dialog" and s._talk_cam.current,"Repeated conversation")
    game._show_menu()
    await tick(14)
    check(game.phase=="menu" and p.visible and not s._portrait_actor_hidden and not s._talk_cam.current,"Leaving while open restores the runner")
    await tap(KEY_F5)
    await tick(9)
    await tap(KEY_ENTER)
    for i in 650:
        if s.flow=="play":break
        await tick(1)
    await tick(19)
    check(s.flow=="play" and p.visible and p.camera.current and not s._talk_cam.current,"F5 can reopen normally")
    print("MARKET_POTTER_VIEW ",total-failures,"/",total)
    quit(1 if failures else 0)
