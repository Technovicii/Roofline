extends "res://tests/v64_pilot.gd"
## Real mid-trip take-off from the moving basket. No sim state adjustment while riding.
var line
func _initialize() -> void: run.call_deferred()

func trip(steps: int, stop_at: float, start_run: int, aim: float, expected: String) -> void:
	release()
	for i in 430:
		if line.target==line.car_stop:break
		await physics_frame
	var side: int = line.car_stop
	check(p.glide.shadow._stable(line,1.45),"parked basket explicitly accepts a landing")
	var heading := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(aim))
	await ready_at(line.RIDGE[side],heading)
	await ticks(25)
	key(KEY_E)
	key(KEY_E,false)
	await ticks(steps)
	if not line._boarded(p.position) or line.target==side:
		check(false,"not on cable "+str(side))
		return
	check(not p.glide.shadow._stable(line,.22),"moving basket never shows a stationary landing ring")
	var here: Vector3 = p.position
	key(KEY_W)
	if start_run>0:
		key(KEY_SHIFT)
		await ticks(start_run)
	key(KEY_SPACE)
	await ticks(4)
	var momentum: Vector3 = p.velocity
	var first := Vector3.ZERO
	var speed := 0.
	var crossed := false
	var braked := false
	for i in 370:
		if p.is_on_floor() and i>10:break
		speed=maxf(p.get_speed(),speed)
		if not crossed and p.glide.active:
			first=p.position
			crossed=true
		if not braked and p.position.z>=-stop_at:
			key(KEY_W,false)
			key(KEY_S)
			braked=true
		await physics_frame
	var landed: Vector3 = p.position
	release()
	await ticks(14)
	var a := landed.x>=31. and landed.x<=42. and landed.z>=-157. and landed.z<=-145. and absf(landed.y-9.95)<.20
	var b := landed.x>=52. and landed.x<=62. and landed.z>=-155. and landed.z<=-142. and absf(landed.y-7.1)<.20
	var tower := landed.x>=75.25 and landed.x<=84.75 and landed.z>=-152. and landed.z<=-141. and absf(landed.y-13.6)<.2
	var result := "tower" if tower else ("books" if a else ("dye" if b else ("street" if absf(landed.y)<.2 else "other")))
	print("BASKET leg:%d start:%d x=%.2f vx=%.2f open "%[side,steps,here.x,momentum.x],first," peak %.2f touchdown "%speed,landed," ",result)
	check(crossed and speed<13.5 and p.is_on_floor(),"unfurl while the car keeps moving")
	check(expected==result,"planned endpoint: "+expected)

func ride() -> void:
	if not await visit(0):return
	story.market_cable=3
	story.marks[0][0]=15
	line=story.stage.get_meta("v64_ropeway")
	# Alternate west and east trips. The intentionally mistimed pair
	# (138 ticks from either start) should end safely on the lower street.
	for a in [[90,158,0,0.,"dye"],[112,159,0,0.,"books"],[138,158,0,0.,"street"],[138,158,0,0.,"street"],
			[210,158,0,0.,"books"],[267,12,8,36.,"tower"],[32,149,8,40.,"tower"],[358,149,8,36.,"tower"]]:
		await trip(a[0],a[1],a[2],a[3],a[4])

func run() -> void:
	await launch_game()
	await ride()
	await report("BASKET")
