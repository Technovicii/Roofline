extends RefCounted
## Offline-only courier split rehearsal. The movie contains numerical poses,
## not inputs or screenshots; nothing from it reaches the real player motor.
## Header: YR64, schema, district, assignment, Hz, duration (ms), frame count,
## bytes/frame, reserved, revision/anchors fingerprint. Every frame is XYZ cm
## (s16), facing (8 bits), folded figure pose + stride phase (4 bits each).
## SHA-256 covers header + frames. Paths are chosen by the game, not by data.
const MAGIC := 0x34365259
const FORMAT := 1
const MAP_REV := "yh64-district-1"
const STEP := 50
const STRIDE := 8
const HEADER := 20
const DIGEST := 32
const MAX_TIME := 240000
const MAX_FRAMES := 4801
const MAX_BYTES := HEADER+MAX_FRAMES*STRIDE+DIGEST
enum Action { STILL, STRIDE_RUN, LEAP, TUCK, HOLD, MANTLE, GLIDE, BRAKE, SLIDE }
var district := -1
var job := -1
var ms := 0
var count := 0
var start := Vector3.ZERO
var finish := Vector3.ZERO
var map_id := 0
var valid := false
var _open := false
var _data := PackedByteArray()
var _t := 0.
var _last := Vector3.ZERO
var _angle := .0
var _phase := .0
var _pose := 0

func plan(d: int, j: int, a: Vector3, b: Vector3) -> void:
	district = d
	job = j
	start = a
	finish = b
	var signature := "%s:%d:%d:%d,%d,%d:%d,%d,%d"%[MAP_REV,d,j,roundi(a.x*100),roundi(a.y*100),roundi(a.z*100),roundi(b.x*100),roundi(b.y*100),roundi(b.z*100)]
	map_id = signature.hash() & 0xffffffff
	_open = false
	valid = false
	ms = 0
	count = 0
	_data = PackedByteArray()

func _route() -> bool:
	return district in [0,1,2] and (job==1 or (district<2 and job==2))

func _inside(pos: Vector3) -> bool:
	return pos.is_finite() and absf(pos.x)<=247. and absf(pos.z)<=247. and pos.y>=-20. and pos.y<120.

func _digest(body: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(body)
	return context.finish()

func position_at(n: int) -> Vector3:
	var base := HEADER+n*STRIDE
	return Vector3(_data.decode_s16(base),_data.decode_s16(base+2),_data.decode_s16(base+4))*.01

func angle_at(n: int) -> float:
	return int(_data[HEADER+n*STRIDE+6])*(TAU/256.)

func code_at(n: int) -> int:
	return _data[HEADER+n*STRIDE+7]

func base_index(seconds: float) -> int:
	return clampi(floori(seconds*1000./STEP),0,maxi(0,count-2))

func blend(n: int, seconds: float) -> float:
	var t := n*STEP
	return clampf((seconds*1000.-t)/maxi(1,mini(STEP,ms-t)),.0,1.)

func _append(pos: Vector3, yaw: float, action: int, cycle: float) -> void:
	if count>=MAX_FRAMES:
		_open = false
		return
	var base := HEADER+count*STRIDE
	_data.encode_s16(base,roundi(pos.x*100.))
	_data.encode_s16(base+2,roundi(pos.y*100.))
	_data.encode_s16(base+4,roundi(pos.z*100.))
	_data[base+6] = roundi(fposmod(yaw,TAU)*256./TAU)&255
	_data[base+7] = (action<<4)|(roundi(fposmod(cycle,1.)*16.)&15)
	count += 1

func begin(pos: Vector3, yaw: float, action: int) -> void:
	valid = false
	ms = 0
	count = 0
	_t = 0.
	_phase = 0.
	_open = _route() and _inside(pos) and pos.distance_to(start)<=3.1 and is_finite(yaw) and action>=0 and action<=Action.SLIDE
	if not _open: return
	_data.resize(MAX_BYTES)
	_data.fill(0)
	_last = pos
	_angle = yaw
	_pose = action
	_append(pos,yaw,action,0.)

func put(seconds: float, pos: Vector3, yaw: float, action: int) -> void:
	if not _open: return
	var t := seconds*1000.
	if not is_finite(t) or t>MAX_TIME+.0001 or t<_t-.0001 or not _inside(pos) or not is_finite(yaw) or action<0 or action>Action.SLIDE:
		_open = false
		return
	var delta := t-_t
	var difference := pos-_last
	# A recorded replay must not interpolate a warp or lost input interval.
	if delta>290. or difference.length()>maxf(2.65,.040*delta+.32):
		_open = false
		return
	if delta<=.0001: return
	var advance := Vector2(difference.x,difference.z).length()/3.06 if action==Action.STRIDE_RUN else 0.
	while _open and count*STEP<=t+.0001:
		var mix := clampf((count*STEP-_t)/delta,.0,1.)
		_append(_last.lerp(pos,mix),lerp_angle(_angle,yaw,mix),action if mix>=.5 else _pose,_phase+advance*mix)
	_t = t
	_last = pos
	_angle = yaw
	_phase = fposmod(_phase+advance,1.)
	_pose = action

func drop() -> void:
	_open = false
	valid = false
	_data = PackedByteArray()
	count = 0
	ms = 0

func seal(elapsed_ms: int, resets: int) -> bool:
	if not _open or resets!=0 or elapsed_ms<1000 or elapsed_ms>MAX_TIME or absi(elapsed_ms-roundi(_t))>1 or _last.distance_to(finish)>3.1:
		drop()
		return false
	_open = false
	# Only the final sample is not necessarily exactly 50ms after the previous one.
	var needed := ceili(elapsed_ms/float(STEP))+1
	if count==needed-1: _append(_last,_angle,_pose,_phase)
	if count!=needed or count<2 or count>MAX_FRAMES:
		drop()
		return false
	ms = elapsed_ms
	_data.resize(HEADER+count*STRIDE)
	_data.encode_u32(0,MAGIC)
	_data[4] = FORMAT
	_data[5] = district
	_data[6] = job
	_data[7] = int(1000./STEP)
	_data.encode_u32(8,ms)
	_data.encode_u16(12,count)
	_data[14] = STRIDE
	_data[15] = 0
	_data.encode_u32(16,map_id)
	_data.append_array(_digest(_data))
	valid = true
	return true

func read_bytes(bytes: PackedByteArray) -> bool:
	drop()
	if not _route() or bytes.size()>MAX_BYTES or bytes.size()<HEADER+2*STRIDE+DIGEST: return false
	if bytes.decode_u32(0)!=MAGIC or bytes[4]!=FORMAT or bytes[5]!=district or bytes[6]!=job or int(bytes[7])*STEP!=1000 or bytes[14]!=STRIDE or bytes[15]!=0: return false
	if bytes.decode_u32(16)!=map_id: return false
	var time := bytes.decode_u32(8)
	var frames := bytes.decode_u16(12)
	if time<1000 or time>MAX_TIME or frames!=ceili(time/float(STEP))+1 or bytes.size()!=HEADER+frames*STRIDE+DIGEST: return false
	if bytes.slice(-DIGEST)!=_digest(bytes.slice(0,bytes.size()-DIGEST)): return false
	_data = bytes
	var last := start
	for i in frames:
		var v := position_at(i)
		if not _inside(v) or v.distance_squared_to(last)>3.15*3.15 or code_at(i)>>4>Action.SLIDE:
			drop()
			return false
		last = v
	if last.distance_to(finish)>3.12:
		drop()
		return false
	ms = time
	count = frames
	valid = true
	return true

func load_file(path: String) -> bool:
	drop()
	if not path.begins_with("user://") or not FileAccess.file_exists(path): return false
	var f := FileAccess.open(path,FileAccess.READ)
	if f==null: return false
	var length := int(f.get_length())
	if length>MAX_BYTES or length<=0:
		f.close()
		return false
	var bytes := f.get_buffer(length)
	f.close()
	return read_bytes(bytes)

func save_file(path: String) -> bool:
	if not valid or not path.begins_with("user://"): return false
	var scratch := path+".pending"
	var f := FileAccess.open(scratch,FileAccess.WRITE)
	if f==null: return false
	f.store_buffer(_data)
	f.flush()
	var wrote := f.get_position()==_data.size() and f.get_error()==OK
	f.close()
	if not wrote: return false
	var verify := FileAccess.open(scratch,FileAccess.READ)
	if verify==null: return false
	var matches := verify.get_length()==_data.size() and verify.get_buffer(_data.size())==_data
	verify.close()
	if not matches: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(scratch),ProjectSettings.globalize_path(path))==OK
