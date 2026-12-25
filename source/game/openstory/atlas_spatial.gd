extends RefCounted
## Draw candidates, in original paint order, for the part of a district on paper.
## The atlas still does its normal exact clipping and puzzle-dependent visibility.
const TILE := 38.
const WIDE := 26
var tiles := {}
var broad := PackedInt32Array()
var entries: Array[Dictionary] = []
var all := PackedInt32Array()
var _last_origin := Vector2i(100000, 100000)
var _last_end := Vector2i(100000, 100000)
var _last := PackedInt32Array()
var _seen := PackedInt32Array()
var _epoch := 0

static func cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / TILE),floori(point.y / TILE))

func build(list: Array[Dictionary]) -> void:
	tiles.clear()
	broad.clear()
	all.resize(list.size())
	_seen.resize(list.size())
	_seen.fill(0)
	_epoch = 0
	entries = list
	_last_origin = Vector2i(100000,100000)
	for i in entries.size():
		all[i] = i
		var shape := entries[i]
		var a: Vector2 = shape.a
		var b: Vector2 = shape.b
		var lo := cell(a.min(b))
		var hi := cell(a.max(b))
		if (hi.x-lo.x+1)*(hi.y-lo.y+1)>WIDE:
			broad.append(i)
			continue
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var key := Vector2i(x,y)
				if not tiles.has(key): tiles[key]=[]
				tiles[key].append(i)

func inside(rect: Rect2) -> PackedInt32Array:
	var lo := cell(rect.position)
	var hi := cell(rect.end)
	if lo==_last_origin and hi==_last_end: return _last
	_last_origin = lo
	_last_end = hi
	var bins := (hi.x-lo.x+1)*(hi.y-lo.y+1)
	if bins>=maxi(9,ceili(tiles.size()*.43)):
		_last=all
		return _last
	_epoch+=1
	if _epoch>=2000000000:
		_seen.fill(0)
		_epoch=1
	var order := PackedInt32Array()
	for index in broad:
		_seen[index]=_epoch
		order.append(index)
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key := Vector2i(x,y)
			if not tiles.has(key): continue
			for index: int in tiles[key]:
				if _seen[index]==_epoch: continue
				_seen[index]=_epoch
				order.append(index)
	order.sort()
	_last=order
	return _last
