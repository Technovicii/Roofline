extends "res://tests/v64_market_walk.gd"
## Quantify the open-loop launch window (no air steering or braking).
## Silence intentionally missed extremes unless they land on an obstacle.
## Success = a real stepping surface on the receiving roof, not a point hit.
func flight(start_x:float,depth:float,error:float)->bool:
	var at:=Vector3(start_x,20,-104.7)
	var mark:Vector3=w.anchors.market_flight_2
	var guide:=mark-at
	guide.y=0.
	var dir:=guide.normalized().rotated(Vector3.UP,deg_to_rad(error))
	await start(at,dir)
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	var jumped:=false
	var open:=false
	var success:=false
	for i in 380:
		await physics_frame
		var foot:Vector3=p.position
		if foot.z< -111.+depth and not jumped:
			jumped=true
			key(KEY_SPACE,true)
		if p.glide.active:open=true
		if open and (mark-foot).dot(dir)<1.44:key(KEY_SPACE,false)
		if open and p.is_on_floor():
			success=(absf(foot.y-13.6)<.12 and foot.z>=-152.3 and foot.z<=-140.7 and foot.x>=71.7 and foot.x<=85.05)
			break
		if foot.y<11.95 or (i>100 and not jumped):break
	clear()
	if "trace" in OS.get_cmdline_user_args():print(start_x," ",depth," ",error,"  ",p.position," ok=",success)
	return success

func _test()->void:
	await boot()
	var aimed:=0
	var hits:=0
	var total_tries:=0
	var clean:=0
	var offsets:=[71.15]
	if "flanks" in OS.get_cmdline_user_args():offsets=[69.15,71.15,73.15]
	for x in offsets:
		for depth in [.4,.9,1.4,1.9,2.4,2.9,3.4,3.9]:
			var pattern:=""
			for err in [-7.,-5.,-4.,-3.,-2.,0.,2.,3.,4.,5.,7.]:
				var ok:=await flight(x,depth,err)
				pattern+=("●" if ok else "·")
				total_tries+=1
				hits+=int(ok)
				if absf(err)<=3.0 and depth>=.9 and depth<=3.4:
					aimed+=1
					clean+=int(ok)
			print("DECK x=",x," before edge ",depth,"m ",pattern)
	print("MARKET_WINDOW ",hits,"/",total_tries," CENTER ",clean,"/",aimed)
	quit(1 if clean<aimed else 0)
