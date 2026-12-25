extends "res://tests/v64_market_umbrella.gd"
const FAST_RUN:=[
 [58.,40.,5.93,14.63,5.2,3.2],
 [42.76,40.,6.4,12.118,8.61],
 [42.76,47.06,6.4,0.,0.,0.,5.448],
 [31.39,45.86,6.6,7.13,5.42],
 [31.35,39.031,6.6],
 [4.716,38.36,8.02,13.684,6.48,3.19],
 [4.61,31.89,6.],
 [4.25,22.773,5.8,7.31,6.74],
 [8.269,5.117,0.,16.49,0.,9.141]
]
func test_counter()->void:
    if not await start_story():return
    var packet=w.find_child("ChenThirdBun",true,false)
    var star=w.find_child("GuoHomeStar",true,false)
    check(is_instance_valid(packet) and is_instance_valid(star),"Both story meshes")
    if not packet or not star:return
    check(not packet.visible and not star.visible,"No response without delivery")
    var cold:=[[8.,4.93,0.]]
    if not await run_legs(THROUGH_MARKET.slice(0,2)+cold,"Past the breakfast stall"):return
    await angle(10.,5.)
    await photo("111-missing")
    await tick(16)
    if not await visit("contact"):return
    await tick(25)
    await photo("120-before")
    await tap(KEY_ESCAPE)
    await tick(26)
    check(not packet.visible and not star.visible,"Meeting alone stays at two buns")
    if not await run_legs(THROUGH_MARKET.slice(1)+BLUE_HALL.slice(0,3),"Indigo arcade"):return
    if not await visit("echo_0"):return
    await tap(KEY_ESCAPE)
    await tick(26)
    check(s.letters.pending(s,0) and not packet.visible,"Reading alone stays at two buns")
    if "roofs" in OS.get_cmdline_user_args():
        if not await run_legs(FAST_RUN,"Rooftop return"):return
        check(actions.get("开翼",0)>=2 and actions.get("滑铲",0)>=1 and actions.get("抓住屋檐",0)>=1,"An unmarked transfer across the old belfry")
    else:
        var street:=THROUGH_MARKET.slice(1,8)
        street.reverse()
        if not await run_legs([[80.,40.,7.4]]+street+cold,"Back with the kids' note"):return
    await angle(10.,5.)
    await tick(18)
    if not await visit("contact"):return
    await tick(27)
    check(packet.visible and not star.visible and s.letters.delivered(s,0),"Only the third bun is out")
    await photo("130-portrait")
    await tap(KEY_ESCAPE)
    await tick(20)
    await angle(12.15,3.675)
    await photo("141-tray")
    if not await run_legs([[10.27,3.377,0.]],"At the counter"):return
    await angle(12.2,3.48)
    if shoot:
        await tap(KEY_V)
        p.pitch=-.124
        await tick(42)
        await photo("142-paper")
        await tap(KEY_V)
    await tick(69)
    game._show_menu()
    await tick(7)
    await tap(KEY_F5)
    await tick(6)
    await tap(KEY_ENTER)
    for i in 540:
        if s.flow=="play":break
        await tick(1)
    if s.flow!="play":
        check(false,"Could not resume")
        return
    await tick(27)
    var new_packet=s.stage.find_child("ChenThirdBun",true,false)
    var new_star=s.stage.find_child("GuoHomeStar",true,false)
    check(new_packet and not is_instance_valid(packet) and new_packet.visible and not new_star.visible,"Reloaded from disk with the right response")
    check(int(s.marks[0][0])==0,"No extra mission progress")
func _test()->void:
    await test_counter()
    print("MARKET_BUN ",total-failures,"/",total)
    quit(1 if total<1 or failures>0 else 0)
