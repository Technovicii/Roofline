extends "res://tests/cinema_station_wall.gd"
## No teleport: preserve parent F5, walk-in, intentional fall and climb sequence.
func leg(dir:Vector3,end:float,height:float,caption:String,fast:=false)->bool:
    await face(dir)
    var target:float=end*(dir.x+dir.z)
    var passed:=false
    key(KEY_W)
    key(KEY_SHIFT,fast)
    for i in 230:
        if p.position.dot(dir)>=target-(.94 if fast else .387):
            passed=true
            break
        await ticks(1)
    release()
    await ticks(20)
    var tol:=1.80 if caption.begins_with("09-") else .37
    var ok=passed and p.is_on_floor() and absf(p.position.y-height)<.068 and absf(p.position.dot(dir)-target)<tol
    if caption.begins_with("09-"):
        ok=ok and Rect2(17.,-47.,9.,8.5).has_point(Vector2(p.position.x,p.position.z))
    plate(caption)
    return check(ok,caption)

func route()->bool:
    if not await super.route(): return false
    var old:=story.stage.find_child("District_2_1",true,false) as MeshInstance3D
    var new:=story.stage.find_child("DistrictWithoutOffice",true,false) as MeshInstance3D
    if not check(old and not old.visible and new and new.visible,"substituted original clock-building without hiding its neighbours"):return false
    var pl:Array=story.stage.find_children("*","CollisionShape3D",true,false).filter(func(s):return s.has_meta(&"cinema_station_gangway"))
    if not check(pl.size()==2,"matched two net additions"):return false
    if not await leg(Vector3.LEFT,28.9,7.05,"05-original-rim"):return false
    if not await leg(Vector3.BACK,-36.93,7.05,"06-roof-junction"):return false
    if not await leg(Vector3.LEFT,23.26,7.05,"07-new-gangway",true):return false
    if not await leg(Vector3.FORWARD,-39.26,7.05,"08-new-layby"):return false
    await face(Vector3(.893,0.,.488).normalized())
    tilt(.192)
    await ticks(16)
    plate("08b-look-back-at-clock")
    tilt(-.04)
    if not await leg(Vector3.FORWARD,-41.43,5.35,"09-safe-drop-to-north-roof"):return false
    if not await cross("10-climb-from-north-roof",Vector3.BACK,7.05,-39.95):return false
    if not await leg(Vector3.BACK,-36.93,7.05,"11-return-gangway"):return false
    if not await leg(Vector3.RIGHT,28.35,7.05,"12-original-roof-return"):return false
    return check(p.position.x>27.35 and p.position.z< -35.9 and p.position.z> -37.94,"rejoined the old clock office roof")
