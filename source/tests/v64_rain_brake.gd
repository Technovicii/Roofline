extends "res://tests/v64_pilot.gd"
## Driver for the rain-gallery braking lip. Every route uses the live
## character events from the same roof, without altering camera or speed.
const START := Vector3(158.467,18.32,-21.066)
func _initialize() -> void:run.call_deferred()

func fly(yaw: float, launch: float, finish: String, at: float) -> void:
	await ready_at(START,Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(yaw)))
	if not check(p.is_on_floor() and p.position.distance_to(START)<.16,"roof ready"):return
	key(KEY_W)
	key(KEY_SHIFT)
	var motion := 0
	var seen := ""
	var peak := 0.
	var first := Vector3.ZERO
	var airborne := false
	var pause_at := -1
	for i in 650:
		var pos: Vector3 = p.position
		var n := -pos.z
		if motion>0 and airborne and p.is_on_floor():
			first=pos
			break
		if p.glide.active:
			airborne=true
			var ring=p.glide.shadow
			if ring.visible and ring._alpha>.2 and ring.eta>0.:
				var symbol := "!" if ring._warning else "."
				if not seen.ends_with(symbol):seen+=symbol
				peak=maxf(peak,ring._alpha)
		match motion:
			0:
				if n>=launch:
					motion=1
					key(KEY_SPACE)
			1:
				if n>=at:
					motion=2
					if finish=="flare":
						key(KEY_W,false)
						key(KEY_S)
					elif finish in ["fold","catch"]:key(KEY_SPACE,false)
			2:
				if finish=="catch" and n>42.7:
					key(KEY_E)
					motion=3
			3:
				if p.state=="hang":
					pause_at=i
					key(KEY_E,false)
					motion=4
			4:
				if i>pause_at+6:
					key(KEY_SPACE)
					motion=5
			5:
				if i>pause_at+10:key(KEY_SPACE,false)
		await physics_frame
	release()
	await ticks(52)
	var end: Vector3=p.position
	print("ARC ",finish," signs ",seen," peak ",peak," entry ",first," stop ",end," events ",record)
	check(p.is_on_floor() and first.y>15.14 and peak>.65,"%s first touches"%finish)
	match finish:
		"over":check(seen=="!" and end.y<15.05 and end.y>14.3 and end.z < -53.,"far edge leads down the ramp")
		"early":check(seen=="." and end.y>15.16 and end.z > -51.,"early takeoff leaves stopping room")
		"flare":check(seen=="!." and end.y>15.16 and end.z > -49.,"brake once, land on the flat")
		"fold":check(seen=="!" and end.y>15.16 and end.z > -49.,"fold early and run out")
		"catch":check(record.has("抓住屋檐") and end.y>15.16 and end.z > -49.,"reach lip after an early fold")

func run() -> void:
	await launch_game()
	if await visit(2):
		await fly(24.,29.9,"over",43.5)
		await fly(24.,26.,"early",43.5)
		await fly(24.,29.9,"flare",43.5)
		await fly(24.,29.9,"fold",43.5)
		await fly(25.7,29.9,"catch",40.3)
	await report("RAIN_BRAKE")
