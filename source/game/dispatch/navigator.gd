extends RefCounted
## North-up advice, never a mandatory route. Only the fixed city structure is
## indexed. The line solver ignores the runner, other visual markers and gear.
var _bridge := {}
var _size := 21.4
var _radius := 10
var _roofs := {}
var _cache := {}
var _blocked := {}
var _last := Vector2i(99,99)

func setup(city: Node) -> void:
	_size = city.PITCH
	_radius = city.RADIUS
	_roofs = city.get("_sizes")
	for b in city.bridges:
		var a := cell(b.a)
		var z := cell(b.b)
		_bridge[Vector4i(a.x,a.y,z.x,z.y)] = true
		_bridge[Vector4i(z.x,z.y,a.x,a.y)] = true
	# Some off-course rooftops have a tall side wall or training barrier.
	# Exclude those particular approaches, not the whole rooftop. Inspect
	# the authored shapes directly; this is also safe while physics is paused.
	for body in city.get_children():
		if not body is StaticBody3D or not str(body.name).begins_with("Roof_"): continue
		var center := cell(body.position)
		for shape in body.get_children():
			if not shape is CollisionShape3D or not shape.shape is BoxShape3D: continue
			var extent: Vector3 = shape.shape.size*.5
			var p: Vector3 = shape.position
			if p.y + extent.y<.55 or p.y-extent.y>1.92: continue
			var axes: Basis = shape.basis
			var half := axes.x.abs()*extent.x + axes.z.abs()*extent.z + axes.y.abs()*extent.y
			if absf(p.z)-half.z<.64 and absf(p.x)>1.0:
				_block(center,center+Vector2i(int(signf(p.x)),0))
			if absf(p.x)-half.x<.64 and absf(p.z)>1.0:
				_block(center,center+Vector2i(0,int(signf(p.z))))

func _block(a: Vector2i, b: Vector2i) -> void:
	_blocked[Vector4i(a.x,a.y,b.x,b.y)] = true
	_blocked[Vector4i(b.x,b.y,a.x,a.y)] = true

func cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(p.x/_size),-_radius,_radius),clampi(roundi(p.z/_size),-_radius,_radius))

func xy(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)/_size

func bridge(a: Vector2i,b: Vector2i) -> bool:
	return _bridge.has(Vector4i(a.x,a.y,b.x,b.y))

static func _blocks(a: Vector2i,b: Vector2i) -> int:
	return absi(a.x-b.x)+absi(a.y-b.y)

func path(p: Vector3, q: Vector3) -> Array:
	var a := cell(p)
	var z := cell(q)
	if a != _last:
		_last = a
		_cache.clear()
	if _cache.has(z): return _cache[z]
	var costs := {a:0.0}
	var queue: Array[Vector2i] = [a]
	var prev := {}
	while not queue.is_empty():
		var cheapest := INF
		var pick := 0
		for n in queue.size():
			var value := float(costs[queue[n]])+float(_blocks(queue[n],z))
			if value<cheapest:
				cheapest=value
				pick=n
		var cur: Vector2i = queue.pop_at(pick)
		if cur==z: break
		for dir in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var nxt: Vector2i = cur+dir
			if not _roofs.has(nxt) or _blocked.has(Vector4i(cur.x,cur.y,nxt.x,nxt.y)): continue
			var step := 1.0 if bridge(cur,nxt) else 1.21
			if prev.has(cur) and cur-prev[cur]!=dir: step += .24
			var sum := float(costs[cur])+step
			if sum>=float(costs.get(nxt,INF)): continue
			costs[nxt] = sum
			prev[nxt] = cur
			if nxt not in queue: queue.append(nxt)
	var route := [z]
	while prev.has(route[0]): route.push_front(prev[route[0]])
	if route[0]!=a: route = [a]
	_cache[z] = route
	return route

func extent(orders: Array, player: Vector3, live: bool, route: Array) -> Rect2:
	var low := Vector2.INF
	var high := -Vector2.INF
	for o in orders:
		for p in [o.src,o.dst]:
			var q := xy(p)
			low = low.min(q)
			high = high.max(q)
	for cell_id in route:
		low = low.min(Vector2(cell_id))
		high = high.max(Vector2(cell_id))
	if live:
		low = low.min(xy(player))
		high = high.max(xy(player))
	var bounds := Rect2(low,high-low)
	return bounds.grow(1.06)
