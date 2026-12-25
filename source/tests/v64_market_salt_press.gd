extends "res://tests/v64_market_dock.gd"
## Human-timing envelope, no position or velocity edits between the approach
## and the landing because the cargo jump and the squeeze share one sprint.
func press_sequence()->void:
    if not await start_story():return
    var passed:=0
    var probes:=0
    var firstslide:=999.
    var lastslide:=-1.
    var count:=0
    var samples:=0
    for y in [77.31,78.,78.74]:
        for takeoff in [.41,.77,1.33]:
            var band:=[]
            for slide in [.61,1.022,1.428,1.81,2.236,2.697,3.127]:
                await start(Vector3(125.65,4.85,y),Vector3.RIGHT)
                var swept:=await go([142.45,-y,4.11,142.45-128.+takeoff,0.,0.,142.45-138.48+slide])
                var clearway:bool=swept and actions.get("滑铲",0)==1 and actions.get("起跳",0)==1
                if clearway:
                    firstslide=minf(firstslide,slide);lastslide=maxf(lastslide,slide)
                    band.append(slide)
                    passed+=1
                probes+=1
                if slide>.92 and slide<1.82:
                    samples+=1
                    if clearway:count+=1
            print("PRESS ",y," ",takeoff," ",band)
    print("CARGOSLIDE ",passed,"/",probes," required ",count,"/",samples," slide ",firstslide," ",lastslide)
    check(count==samples,"Reliable approaches through the working press")
func _test()->void:
    await press_sequence()
    print("MARKET_SALT_PRESS ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
