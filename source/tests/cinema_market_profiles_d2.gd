extends "res://tests/cinema_market_profiles_d.gd"
func frame(label:String,vec:Vector3,pitch:float,first:bool)->void:
    if label=="D-01-residence":
        # Ordinary stop on the opposite side of the street from the tree.
        for at in [Vector3(-28.77,0.,-6.6),Vector3(-27.82,0.,-9.6)]:
            if not check(await walk(at,.34),"Normal street-side side-step "+str(at)):return
        await super.frame("D2-01-residence",Vector3(-.92,0.,.40),.21,true)
    elif label=="D-02-loom":
        # No pose change needed in the narrow pharmacy alley.
        await super.frame(label,vec,pitch,first)
    elif label=="D-03-roastery-and-workshop":
        # Crossing behind the belfry to the connected public transverse lane.
        for at in [Vector3(-10.5,0.,-28.25),Vector3(-4.,0.,-28.25)]:
            if not check(await walk(at,.34),"Public cross-lane "+str(at)):return
        await super.frame("D2-02-two-uses",Vector3(-1.,0.,-.12),.135,true)
        for at in [Vector3(-10.5,0.,-28.25),Vector3(-11.06,0.,-30.2)]:
            if not check(await walk(at,.34),"Cross-lane rejoins original street "+str(at)):return
        # Third unobstructed view on the nearby established street grid.
    elif str(label).begins_with("D-1"):await super.frame(label,vec,pitch,first)

func snap(label:String)->void:
    await super.snap(label)
