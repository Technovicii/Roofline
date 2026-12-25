extends "res://tests/v64_glide.gd"
## The hint distinguishes enough contact to catch a roof from enough flat
## space to stop. No motion or collision is injected during a run.
const DECKS := [30.,25.35,24.3,25.35,25.35,25.35,25.35]
func approach(i: int) -> void:
	var x := i*16
	release()
	p.glide.clean = i==4
	p.respawn(Vector3(x,18.39,9.6),Vector3.FORWARD)
	await ticks(20)
	key(KEY_W)
	key(KEY_SHIFT)
	for _k in 120:
		if p.position.z<.22:break
		await physics_frame
	key(KEY_SPACE)
	var history := ""
	var warn_frames := 0
	var safe_frames := 0
	var backed := false
	var first := Vector3.ZERO
	var possible := false
	var pending := false
	var mark = p.glide.shadow
	for k in 320:
		if p.is_on_floor() and k>15:
			first=p.position
			possible=true
			break
		if p.position.y<13.:break
		if mark._pending:pending=true
		if mark.visible and mark._alpha>.20 and mark.eta>0.:
			var token := "!" if mark._warning else "."
			if not history.ends_with(token):history+=token
			if mark._warning:warn_frames+=1
			else:safe_frames+=1
		if not backed and p.position.z< -15.2 and i>=5:
			backed=true
			if i==5:
				key(KEY_W,false)
				key(KEY_S)
			else:key(KEY_SPACE,false)
		await physics_frame
	release()
	await ticks(46)
	var on_target: bool = possible and p.is_on_floor() and absf(p.position.y-15.2)<.15
	print("RUNOUT ",i," signs:",history," warning:",warn_frames," stable:",safe_frames," contact:",first," stopped:",p.position," pending:",pending)
	match i:
		0: check(history=="." and safe_frames>35 and on_target,"large flat deck stays open")
		1: check(history=="!" and warn_frames>35 and pending and possible and not on_target,"drift would carry runner over lip")
		2: check(history.is_empty() and not on_target,"unsupported strip leaves mark off")
		3: check(history.is_empty() and on_target,"wall near braking strip is not a cliff")
		4: check(history.is_empty() and not mark.visible,"clean view excludes chevron")
		5: check(history=="!." and warn_frames>15 and safe_frames>4 and on_target,"braking restores three petals without chatter")
		6: check(history=="!" and on_target and not mark.visible,"fold hides hint while dropping onto the roof")

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	platform = Node3D.new()
	root.add_child(platform)
	for i in DECKS.size():
		var depth := float(DECKS[i])-16.
		box(Vector3(i*16,17.82,7.),Vector3(9,1,14))
		box(Vector3(i*16,14.7,-16.-depth*.5),Vector3(9.,1.,depth))
	box(Vector3(48.,16.7,-25.35),Vector3(7.,3.,.18))
	p=Player.new()
	platform.add_child(p)
	p.set_comfort({"toggle_sprint":false})
	p.configure_glide(true)
	for i in DECKS.size():await approach(i)
	release()
	p.configure_glide(false)
	platform.queue_free()
	await ticks(10)
	print("V64_GLIDE_RUNOUT ",checks-errors,"/",checks)
	quit(1 if errors else 0)
