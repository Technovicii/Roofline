extends SceneTree
## Adversarial fixtures for the local numerical courier replay format.
const Tape = preload("res://game/openstory/paper_log.gd")
const A := Vector3(-44.615,13.,-17.2)
const B := Vector3(32.85,7.,43.)
var checks := 0
var fails := 0

func _initialize() -> void: run.call_deferred()
func check(pass_test: bool, label: String) -> void:
	checks += 1
	if not pass_test: fails += 1
	print("OK " if pass_test else "FAIL ",label)

func setup():
	var p := Tape.new()
	p.plan(0,2,A,B)
	return p

func path(t: float) -> Vector3:
	return A.lerp(B,t)+Vector3(.3,5.,-1.6)*sin(t*TAU)

func capture(rate: int, ms: int, reset: int):
	var p = setup()
	p.begin(A,3.06,Tape.Action.STILL)
	var end := ms*.001
	for step in range(1,ceili(rate*end)+1):
		var t := minf(end,float(step)/rate)
		var x := t/end
		p.put(t,path(x),lerp_angle(3.06,-3.06,x),Tape.Action.GLIDE if x>.45 and x<.66 else Tape.Action.STRIDE_RUN)
	p.seal(ms,reset)
	return p

func run() -> void:
	var sample_file := "user://v64-tape-test-%d.bin"%Time.get_ticks_usec()
	for hz in [15,30,60,144,240]:
		for ms in [15350,15351,15374,15399]:
			var p = capture(hz,ms,0)
			check(p.valid and p.ms==ms and p.count==ceili(ms*.02)+1,"sealed %dhz %dms"%[hz,ms])
			check(p.save_file(sample_file),"write/replace 1 file")
			var loaded = setup()
			check(loaded.load_file(sample_file) and loaded._data==p._data and loaded.valid,"read verified")
			if not loaded.valid: continue
			var worst := .0
			var angle_error := .0
			var wings := 0
			for step in 1001:
				var x := step*.001
				var t: float = x*ms*.001
				var k: int = loaded.base_index(t)
				var q: float = loaded.blend(k,t)
				var at: Vector3 = loaded.position_at(k).lerp(loaded.position_at(k+1),q)
				var angle_now := lerp_angle(loaded.angle_at(k),loaded.angle_at(k+1),q)
				worst = maxf(worst,at.distance_to(path(x)))
				angle_error = maxf(angle_error,absf(angle_difference(angle_now,lerp_angle(3.06,-3.06,x))))
				if loaded.code_at(k)>>4==Tape.Action.GLIDE: wings+=1
			check(worst<.012 and angle_error<.014 and wings>189 and wings<234,"interp max %.2fmm / %.3fdeg"%[worst*1000.,rad_to_deg(angle_error)])
	var first = capture(60,15350,0)
	var ref = setup()
	check(ref.read_bytes(first._data),"accept good buffer")
	var note := PackedByteArray()
	note.resize(Tape.MAX_BYTES+1)
	check(not ref.read_bytes(note),"oversized")
	check(first.valid and first._data.size()>128,"an external buffer is not cleared")
	for i in [0,2,4,5,6,7,8,12,14,15,16,20,27,63,first._data.size()-1]:
		var broken: PackedByteArray = first._data.duplicate()
		broken[i] = int(broken[i])^1
		check(not ref.read_bytes(broken),"single corruption "+str(i))
	var packet: PackedByteArray = first._data.slice(0,first._data.size()-Tape.DIGEST)
	packet[27] = 242
	packet.append_array(first._digest(packet))
	check(not ref.read_bytes(packet),"invalid pose even with a fresh seal")
	packet = first._data.slice(0,first._data.size()-Tape.DIGEST)
	packet.encode_s16(100,20222)
	packet.append_array(first._digest(packet))
	check(not ref.read_bytes(packet),"warp even with a fresh seal")
	check(not ref.read_bytes(first._data.slice(0,first._data.size()-1)),"truncated")
	ref.plan(0,2,A+Vector3.RIGHT,B)
	check(not ref.read_bytes(first._data),"changed anchor")
	ref.plan(0,1,A,B)
	check(not ref.read_bytes(first._data),"different job")
	ref.plan(1,2,A,B)
	check(not ref.read_bytes(first._data),"different district")
	for d in 3:
		for j in 3:
			ref.plan(d,j,A,B)
			ref.begin(A,0.,1)
			check(ref._open==(j==1 or (j==2 and d<2)),"only supported jobs %d-%d"%[d,j])
	ref = capture(20,Tape.MAX_TIME,0)
	check(ref.valid and ref._data.size()==Tape.MAX_BYTES,"bounded longest capture")
	ref = capture(20,Tape.MAX_TIME+1,0)
	check(not ref.valid and ref._data.is_empty(),"one millisecond over budget")
	ref = capture(20,14350,1)
	check(not ref.valid and ref._data.is_empty(),"reset disqualifies")
	ref = setup()
	ref.begin(A,0.,1)
	ref.put(.1,B,0.,2)
	check(not ref.seal(100,0),"teleport")
	ref.begin(A,0.,1)
	ref.put(.1,Vector3(NAN,0,0),0.,1)
	check(not ref._open,"non-finite value")
	ref.begin(A,0.,1)
	ref.put(.1,A,0.,1)
	ref.put(.01,A,0.,1)
	check(not ref._open,"clock reversal")
	ref.begin(A,0.,1)
	ref.put(.50,A,0.,1)
	check(not ref._open,"no data for excessive gap")
	check(not first.save_file("res://story-tape.bin"),"never saves outside local profile")
	print("V64_PAPER_LOG %d/%d"%[checks-fails,checks])
	quit(1 if fails else 0)
