extends SceneTree
## Structural fuzz of complete chunks across late district seams. The
## separate input-driven test exercises actual contact and hand placement.
const Route = preload("res://game/escape/route.gd")
const Drone = preload("res://game/escape/pursuer.gd")
const Roof = preload("res://game/escape/roof.gd")
var failures := 0
var counts := {}
var longest := 0.
var min_bridge := 32.
var closest := 32.
var filled := {}
var largest := PackedInt32Array([0,0,0,0,0])
var peak_bodies := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool,descr: String) -> void:
	if not ok:
		failures += 1
		if failures<=10: printerr("FAIL ",descr)

func _shape(plan: Dictionary,prior: float) -> void:
	var first: Vector4 = plan.floors[0]
	var last: Vector4 = plan.floors[-1]
	_check(absf(first.x-prior)<.001 and first.y==0 and last.z==32 and absf(last.x-plan.b)<.001,"edge continuity")
	counts[plan.kind] = counts.get(plan.kind,0)+1
	var slots: int = plan.floors.size()
	var last_beat := -32.
	var last_kind := ""
	for f: Vector4 in plan.floors:
		min_bridge = minf(min_bridge,f.w)
		_check(f.w>=2.259 and f.z-f.y>.69 and f.y>=0 and f.z<=32.,"walkable decks")
	if plan.kind.begins_with("fork"):
		var mouth: Vector4 = plan.floors[1]
		var landing: Vector4 = plan.floors[2]
		var low: Vector4 = plan.floors[3]
		longest = maxf(longest,landing.y-mouth.z)
		_check(landing.y-mouth.z<=5.616 and landing.y-mouth.z>3.3,"fork gap")
		_check(low.y==9 and low.z==23 and absf(low.x-mouth.x)>6.2 and absf(plan.hurdles[1 if plan.kind in Route.SQUEEZE else 0].x-low.x)<.001,"distinct branches")
	if plan.a!=plan.b:
		# In the shortest late transition the runner needs 6.4 m lateral
		# travel over 14.9 m forward, accounting for acceleration on entry.
		_check(absf(plan.b-plan.a)<(plan.floors[1].z-plan.floors[1].y)*.46,"steering allowance")
	for g in plan.hurdles:
		slots += 3 if g.kind=="slide" else 1
		if g.kind=="slide":
			_check(g.base>.94 and g.base<1.76 and g.w-.44>=2.0,"slide clearance")
		if g.kind=="vault": _check(g.top<1.15 and g.top>.5,"vaultable barrier")
		if g.kind=="wall": _check(Route.WIDTH-g.w>=3.075 or plan.kind in Route.ELBOW,"switchback opening")
	for e in plan.events:
		if last_kind=="beam":
			# A beam is approached over the previous nine metres. The player
			# is centred before it, then keeps that line under the shutter.
			_check(e.z-last_beat>=6.0 and e.kind in ["slide","vault"],"catwalk timing")
		elif plan.kind in Route.LOCKS:
			# Exactly two longitudinal and two lateral inputs. Each pair has
			# over 12 metres, even though they interleave at half that spacing.
			_check(plan.events[2].z-plan.events[0].z>13.4 and plan.events[3].z-plan.events[1].z>12.5,"lock cadence")
			_check(e.z-last_beat>5.7,"lock collision clearance")
		elif e.kind=="fork" and plan.kind in Route.SQUEEZE:
			_check(e.z-last_beat>=4.39 and last_kind=="slide","steer under entry shutter")
		elif e.kind!="turn":
			closest = minf(closest,e.z-last_beat)
			_check(e.z-last_beat>=8.299 or (last_kind=="cut" and e.z-last_beat>=7.59),"independent control windows")
		else:
			_check(e.z-last_beat>=2.64 and e.end-e.z>14.8,"slide exit and shoulder clearance")
		_check(e.end<=30.80 and e.end>e.z and e.z>=4.3,"clear deck before next cell")
		if last_kind=="gap": _check(e.z-last_beat>9.39,"land before relaunch")
		if e.kind=="gap":
			longest = maxf(longest,e.end-e.z)
			_check(e.end-e.z<=5.616,"jump envelope")
		last_beat = e.z
		last_kind = e.kind
	var reserve := 0
	var panels := 0
	for item in plan.items:
		var b: int = item.id
		_check(b>=-1 and b<Route.ITEMS.size(),"item IDs")
		reserve += (2 if b<0 else [5,5,5,5,5,6,8,7][b]) as int
		if b>=0: panels += 1
	_check(slots<=12 and reserve<=Roof.MAX_COUNTS[4] and panels<=4,"pool bounds")
	peak_bodies = maxi(peak_bodies,slots)

func _pool(fixture: Node,plan: Dictionary,code: int) -> void:
	var key: String = plan.kind+("-" if plan.side<0 else "+")+str(plan.zone)
	if filled.has(key): return
	fixture.fill(plan,0,code)
	for i in 5:
		largest[i] = maxi(largest[i],fixture.used[i])
		_check(fixture.used[i] <= Roof.MAX_COUNTS[i],"multimesh limit "+key)
	_check(fixture.bodies<=fixture.slots.size(),"collision pool "+key)
	filled[key] = true

func _density(code: int,hard: bool,km: int) -> Vector3:
	var events := 0
	var combinations := 0
	var total := 0
	var start := km*1000
	for k in range(floori(start/32.),ceili((start+1000.)/32.)):
		var d := Route.make(code,k,hard)
		for e in d.events:
			if k*32+e.z>=start and k*32+e.z<start+1000:
				events+=1
		if k*32>=start and k*32<start+1000:
			total+=1
			if d.events.size()>=3: combinations+=1
	return Vector3(events,combinations,total)

func _test() -> void:
	var fixture := Roof.new()
	root.add_child(fixture)
	var material := StandardMaterial3D.new()
	fixture.init([material,material,material,material,material],BoxMesh.new())
	var roof_count := 0
	var density := [Vector2.ZERO,Vector2.ZERO]
	var later := [{},{}]
	var medals := {}
	for j in 64:
		var code := 100000+posmod(467227*j+53891,900000)
		var prior := 0.
		var hard := j%2==1
		for n in 1024:
			var plan := Route.make(code,n,hard)
			roof_count += 1
			if n%47==0: _check(plan==Route.make(code,n,hard),"seed reproducibility")
			_shape(plan,prior)
			if n<256: _pool(fixture,plan,code)
			for item in plan.items:
				if item.id>=0 and n<9: medals[item.id] = true
			if n>=128: later[int(hard)][plan.kind] = true
			prior = plan.b
		var first := _density(code,hard,0)
		var late := _density(code,hard,4)
		_check(late.x>first.x and late.y>first.y,"late escalation")
		density[int(hard)] += Vector2(first.x,late.x)/32.
	_check(counts.size()>=62,"challenge diversity")
	_check(medals.size()==8 and Route.ITEMS.size()==8,"all gear exposed in first 9 roofs")
	_check(density[0].x>60. and density[1].x>72. and density[0].y>=96. and density[1].y>=104.,"V5.1 physical hazard density")
	_check(density[1].x>density[0].x and density[1].y>density[0].y,"storm density, early and late")
	for k in 2:
		_check(later[k].size()>=25,"late variety")
		var row := []
		for j in 5:
			var d := _density(387602,k==1,j)
			row.append("%d beats (%d/%d triple+)"%[int(d.x),int(d.y),int(d.z)])
		print("DENSITY seed=387602 ",("storm" if k else "classic")," 0→5km / ", "; ".join(row)," | 32 seeds mean first & fifth km=",density[k])
	fixture.queue_free()
	var hunter := Drone.new()
	root.add_child(hunter)
	var minimum := 100.
	var maximum := 0.
	for hard in [false,true]:
		hunter.reset(hard)
		var m := 0.
		for j in 24000:
			var pace := Drone.pace(m,hard)
			m += pace/60.
			if j%393==0: hunter.jam(Drone.PULSE_TIME)
			var caught := hunter.advance(1./60,m,0,0,true)
			_check(not caught and hunter.speed<=pace+2.3 and hunter.gap<65.,"sprint always survives")
			minimum = minf(minimum,hunter.gap)
			maximum = maxf(maximum,hunter.gap)
		hunter.reset(hard)
		var caught_at := 0
		for j in 550:
			if hunter.advance(1./60,0.,0,0,true):
				caught_at = j
				break
		_check(caught_at>64 and caught_at<150,"stationary runner captured")
	hunter.queue_free()
	print("ESCAPE stream %d cells / %d motifs | longest gap %.3f, minimum beam %.2f m, nearest independent beat %.2f m | pressure %.2f..%.2f m | %d mesh samples %s | max %d colliders | failures %d"%[roof_count,counts.size(),longest,min_bridge,closest,minimum,maximum,filled.size(),str(largest),peak_bodies,failures])
	quit(1 if failures else 0)
