extends "res://tests/v64_market_shuttle.gd"
## Default: clear the waterworks, run both orders, inspect a genuine save,
## then return through F5. For a separate process add -- resume NUMBER
## RED BLUE, using the test-only LOOM_SAVE line from the first process.
func read_from_disk()->Array:
    var c:=ConfigFile.new()
    if c.load(s.path)!=OK:return [-1,-1]
    return [c.get_value("market","loom_red_ms",0),c.get_value("market","loom_blue_ms",0)]
func rejoin(expected:Array)->void:
    await tap(KEY_F5)
    await tick(6)
    check(s.flow=="shelf","Fresh F5 shelf")
    await tap(KEY_ENTER)
    for i in 530:
        if s.flow=="play":break
        await tick(1)
    if s.flow!="play":
        check(false,"Return to saved market")
        return
    await tick(47)
    w=s.stage
    shuttle=w.get_meta("v64_loom")
    check(shuttle.best==expected and read_from_disk()==expected and not shuttle.active and shuttle.touched==0,"Both orders, no partial lap")
    var text:String=shuttle.caption("market_loom")
    check(text.contains("红先") and text.contains("青先"),"Both times are visible at the bench")
    check(p.position.distance_to(STAND)<2.2,"Resume at the legitimate return place")
    if failures:return
    # A harmless QA-only key proves that no complete save happened for a tie,
    # slower attempt or quit. Ordinary saves never retain unknown sections.
    var c:=ConfigFile.new()
    if c.load(s.path)!=OK:
        check(false,"Read local profile")
        return
    c.set_value("qa_marker","fresh",Time.get_ticks_usec())
    check(c.save(s.path)==OK,"Stamp isolated test profile")
    var token:=FileAccess.get_sha256(s.path)
    if not await pulse():return
    if not await pulse():return
    check(not shuttle.active and token==FileAccess.get_sha256(s.path),"Cancelling does not persist")
    # Only these negative controls use state injection, never a best.
    for idx in 2:
        for delay in [0,555]:
            shuttle.use("market_loom")
            shuttle.lead=idx
            shuttle.touched=3
            shuttle.elapsed=.001*(int(expected[idx])+delay)
            shuttle.use("market_loom")
            check(not shuttle.active and shuttle.recent==int(expected[idx])+delay and shuttle.best==expected and FileAccess.get_sha256(s.path)==token,"No write for equal/slower "+str([idx,delay]))
    shuttle.use("market_loom")
    shuttle.touched=1
    shuttle.use("market_loom")
    check(not shuttle.active and FileAccess.get_sha256(s.path)==token,"Half a delivery cannot persist")
    for case in [[0,0.5],[0,60.01],[1,NAN],[4,1.55]]:
        shuttle.use("market_loom")
        shuttle.touched=3
        shuttle.lead=case[0]
        shuttle.elapsed=case[1]
        shuttle.use("market_loom")
        check(not shuttle.active and shuttle.touched==0 and shuttle.best==expected and FileAccess.get_sha256(s.path)==token,"Reject an impossible hand-in "+str(case))
    var isolated=s.trials.street.get_script().new()
    var bad:=ConfigFile.new()
    for values in [[1,60001],[-5,0],["1222",true],[false,345.3]]:
        bad.set_value("market","loom_red_ms",values[0])
        bad.set_value("market","loom_blue_ms",values[1])
        isolated.load_state(bad)
        check(isolated.loom_times==[0,0],"Ignore malformed or impossible pairs "+str(values))
    for order in 2:
        bad.set_value("market","loom_red_ms",0 if order==1 else expected[0])
        bad.set_value("market","loom_blue_ms",0 if order==0 else expected[1])
        isolated.load_state(bad)
        check(isolated.loom_times[order]==expected[order] and isolated.loom_times[1-order]==0,"Keep one valid colour without the other")
    isolated.load_state(ConfigFile.new())
    check(isolated.loom_times==[0,0],"Old profiles default to an empty pair")
func story_records()->void:
    var args:=OS.get_cmdline_user_args()
    if "resume" in args:
        if args.size()!=4 or args[0]!="resume" or not args[1].is_valid_int() or not args[2].is_valid_int() or not args[3].is_valid_int():
            failures+=1
            return
        var name_test:="user://v64-market-%d.cfg"%int(args[1])
        var path:=name_test.get_basename()+"-openstory-v64.cfg"
        var existing:=ConfigFile.new()
        if existing.load(path)!=OK or existing.get_value("market","loom_red_ms",0)!=int(args[2]) or existing.get_value("market","loom_blue_ms",0)!=int(args[3]):
            failures+=1
            return
        game=load("res://main.tscn").instantiate()
        game.set("_save_file",name_test)
        root.add_child(game)
        await tick(24)
        p=game.player
        s=game.story
        await rejoin([int(args[2]),int(args[3])])
        return
    await circuit()
    if failures:return
    var expected:Array=shuttle.best.duplicate()
    check(expected[0]>0 and expected[1]>0 and expected==read_from_disk(),"Both complete trips reached disk")
    if failures:return
    var id:String=str(game.get("_save_file")).get_file().get_basename().get_slice("-",2)
    print("LOOM_SAVE ",id," ",expected[0]," ",expected[1])
    await tick(87)
    game._show_menu()
    await tick(12)
    await rejoin(expected)
func _test()->void:
    await story_records()
    print("MARKET_LOOM_RECORDS ",total-failures,"/",total)
    quit(1 if failures>0 or total<1 else 0)
