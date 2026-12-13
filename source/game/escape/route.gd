extends RefCounted
## Deterministic 32 m roof grammar. Each cell owns its approach, landing,
## physical geometry and collectibles. x is lateral and z is distance ALONG
## the route. Do not use a second RNG to guess where a collider will be.
const LENGTH := 32
const SHIFT := 6.4
const WIDTH := 8.6
const JUMP_MARK := 2.78 # leave a full extra 60 Hz input tick at 24 m/s
const DISTRICTS := ["白鹭港","霓虹站","赤铜厂","云上庭"]
const ACCENTS := [Color("60e9d5"),Color("92bfff"),Color("ffad68"),Color("b7e883")]
const ITEMS := ["索扣","空踏","脉冲","磁环","护盾","定心","炽芯","抓钩"]
const COLORS := [Color("82ffc8"),Color("a3d6ff"),Color("ff9c8d"),Color("ffe68b"),Color("deb0ff"),Color("75e5ff"),Color("ffa85c"),Color("fdecbc")]
const SHARD := -1
const HOOK := 0
const STEP := 1
const PULSE := 2
const MAGNET := 3
const SHIELD := 4
const FOCUS := 5
const BOOST := 6
const GRIP := 7

# Deliberate progression. Later slots require a route decision as well as a
# jump / slide / grip. Never draw a three-obstacle combo unless the start
# positions leave room for a real ballistic landing and another input.
const INTRO := ["gap","slide","vault","shift","fork","beam","shift","gap_slide"]
const HARD_INTRO := ["gap","slide","vault_gap","shift_vault","fork_gap","beam_vault","shift_slide","gap_slide"]
const PAIRS := ["gap_slide","slide_gap","vault_slide","vault_gap","gap_vault","twin","slide_vault"]
const TRIPLES := [
	"slide_gap_vault","vault_gap_slide","gap_vault_slide","vault_slide_gap",
	"slide_vault_gap","gap_slide_vault","gap_slide_gap","gap_vault_gap"]
const CUTS := ["pass_gap","pass_slide","pass_vault","weave","beam_slide","beam_vault"]
const STACKS := ["pass_gap_slide","pass_slide_gap","pass_gap_vault","pass_vault_slide",
	"chicane","weave_vault","weave_gap","weave_slide","beam_slide_gap","beam_vault_slide",
	"slide_pass_gap","slide_pass_vault","vault_pass_gap","vault_pass_slide",
	"gap_pass_vault","gap_pass_slide"]
const SPLITS := ["fork_vault","fork_gap","high_gap","high_vault"]
# The limbs of a lock alternate: choose a side, duck or plant, cross to the
# opposite opening, then jump or duck. They are NOT four jumps in 32 m.
const LOCKS := ["pass_slide_pass_gap","pass_slide_pass_vault","pass_vault_pass_gap","pass_vault_pass_slide"]
const SQUEEZE := ["fork_under_gap","fork_under_vault","high_under_gap","high_under_vault"]
const ELBOW := ["thread_shift_gap","thread_shift_vault","thread_shift_slide"]

static func entrance(code: int,n: int) -> float:
	if n<0 or n%8 not in [4,5,6]: return 0.0
	return SHIFT if hash(Vector2i(code,n>>3))%2==0 else -SHIFT

static func district(n: int) -> int:
	return maxi(0,n)>>3 & 3

static func difficulty(n: int,tight: bool) -> int:
	# Milestones count roofs, not elapsed time, so resting on a ledge never
	# causes an unannounced change to the already visible route.
	if n<8: return 1 if tight and n>=2 else 0
	if n<(10 if tight else 12): return 1
	if n<(15 if tight else 19): return 2
	if n<(24 if tight else 30): return 3
	if n<(39 if tight else 52): return 4
	return 5

static func _pick(rng: RandomNumberGenerator,bag: Array) -> String:
	return bag[rng.randi_range(0,bag.size()-1)]

static func _pattern(rng: RandomNumberGenerator,n: int,rank: int,tight: bool,turn: bool) -> String:
	if n<0: return "launch"
	if n<8: return HARD_INTRO[n] if tight else INTRO[n]
	var roll := rng.randf()
	if turn:
		if rank==1: return _pick(rng,["shift_slide","shift_vault"])
		if rank>=4 and roll<(.86 if tight else .58): return _pick(rng,ELBOW)
		if rank>=3 or tight: return _pick(rng,["under_shift_gap","under_shift_vault"])
		return _pick(rng,["shift_slide","shift_gap","shift_vault"])
	if n%8==4:
		if rank<2: return _pick(rng,["fork","high"])
		if rank>=4 and roll<(.84 if tight else .55): return _pick(rng,SQUEEZE)
		return _pick(rng,SPLITS)
	if rank==1:
		if roll<.16: return _pick(rng,["slalom","beam","fork","high"])
		return _pick(rng,PAIRS) if roll<.53 else _pick(rng,CUTS)
	# Leave a dual-action cadence after the last elbow in some districts.
	# This also prevents the end of a long combination from turning into an
	# unreadable wall of four shutters in a row across a district seam.
	if n%8==7 and rank>=4 and roll<(.32 if tight else .56):
		return _pick(rng,CUTS)
	var chance: float = [0.,0.,.58,.84,.95,1.][rank] if tight else [0.,0.,.40,.68,.88,1.][rank]
	if roll>=chance: return _pick(rng,CUTS) if rng.randf()<.58 else _pick(rng,PAIRS)
	if rank>=4 and n%8!=7 and roll<(.57 if tight else .36)*(1. if rank==5 else .48):
		return _pick(rng,LOCKS)
	return _pick(rng,STACKS) if rng.randf()<.72 else _pick(rng,TRIPLES)

static func make(code: int,n: int,tight := false) -> Dictionary:
	var a := entrance(code,n)
	var b := entrance(code,n+1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(code,n,147))
	var rank := difficulty(n,tight)
	var kind := _pattern(rng,n,rank,tight,a!=b)
	var side := 1 if rng.randf()<.5 else -1
	var gap := 3.45 + rank*(.385 if tight else .325) + (rng.randf_range(-.16,.24) if n>7 else 0.0)
	var data := {"n":n,"a":a,"b":b,"kind":kind,"side":side,"zone":district(n),
		"rank":rank,"tight":tight,"floors":[],"hurdles":[],"events":[],"items":[]}
	if kind=="launch":
		_floor(data,a,0,32,WIDTH)
		return data
	if a!=b:
		_dogleg(data,gap)
	elif kind.begins_with("fork") or kind.begins_with("high"):
		_split(data,gap,rng)
	elif kind.begins_with("beam"):
		_catwalk(data,gap)
	elif kind in ["slalom","weave","chicane","weave_gap","weave_vault","weave_slide"]:
		_switchbacks(data,gap)
	else:
		_straight(data,gap)
	# The first district is an item sampler, including one lure on the gold
	# branch. Later safety nets have a real opportunity cost: favour the
	# scoring items and don't put an automatic rescue at every blind turn.
	if n==0: _item(data,a,7,HOOK)
	elif n==1: _item(data,a,5.2,STEP)
	elif n==2: _item(data,a,5.2,GRIP)
	elif n==3: _item(data,a,4.2,BOOST)
	elif n==5: _item(data,a,4.0,SHIELD)
	elif n==6: _item(data,a,4.1,MAGNET)
	elif n==7: _item(data,a,3.4,PULSE)
	elif n==8: _item(data,a,3.5,FOCUS)
	elif n>=9 and n%2==1 and not kind.begins_with("under") and not kind.begins_with("thread"):
		var offers := [HOOK,STEP,PULSE,MAGNET,SHIELD,FOCUS,BOOST,GRIP,BOOST,MAGNET,STEP,FOCUS]
		_item(data,a,3.6,offers[rng.randi_range(0,offers.size()-1)])
	elif not kind.begins_with("fork") and not kind.begins_with("high"):
		_shard(data,a,2.8)
		if kind not in ELBOW and not kind.begins_with("under"): _shard(data,a,4.7)
	# Only decorate an exit which is real pavement; never put a pickup
	# over a hole except the deliberately elevated arc of jump tokens.
	var last: Dictionary = data.events[-1]
	if last.end<27.5:
		_shard(data,b,28.7)
	if last.end<30.: _shard(data,b,30.7)
	return data

static func _dogleg(d: Dictionary,gap: float) -> void:
	var a: float = d.a
	var b: float = d.b
	var kind: String = d.kind
	var sign_x := signi(int(b-a))
	var split := kind.begins_with("under") or kind in ELBOW
	var exit := 21.9 if d.rank>=3 else 24.0
	_floor(d,a,0,7,WIDTH)
	_floor(d,(a+b)*.5,7,exit,WIDTH+SHIFT)
	if split:
		_beat(d,"slide",a,4.35)
	_event(d,"turn",7,exit,b,sign_x)
	if kind in ELBOW:
		# A real shuttered shoulder closes the inside of the bend at 17.4 m.
		# Its lead edge requires a 2.0 m cut after the entry shutter, not the
		# full 6.4 m jog. The outside lane still has 9.1 m of safe pavement.
		var width := 5.95 if d.tight else 5.65
		_block(d,"wall",a+sign_x*(width-WIDTH)*.5,17.4,width)
		_event(d,"cut",17.4,19.19,(a+b)*.5,sign_x)
	for i in 5:
		_shard(d,lerpf(a,b,i*.25),8+i*3.2)
	if kind=="shift":
		_floor(d,b,exit,32,WIDTH)
	elif kind.ends_with("gap"):
		_gap(d,b,exit,25.,gap)
		_floor(d,b,25.+gap,32,WIDTH)
	else:
		_floor(d,b,exit,32,WIDTH)
		_beat(d,"slide" if kind.ends_with("slide") else "vault",b,25.45)

static func _split(d: Dictionary,gap: float,rng: RandomNumberGenerator) -> void:
	var a: float = d.a
	var kind: String = d.kind
	var high := kind.begins_with("high")
	var last := 0.0
	if kind in SQUEEZE:
		_beat(d,"slide",a,4.60,WIDTH if high else 10.4)
	if high:
		_block(d,"high",a+d.side*2.15,15,4.30)
		_block(d,"slide",a-d.side*2.15,15,4.30)
		_event(d,"high",15,19,a,d.side)
		_item(d,a+d.side*2.15,16,SHIELD,2.75)
		for i in 3: _shard(d,a-d.side*2.15,12+i*3,.53)
	else:
		# Two separate walkable platforms, never a fake central floor.
		var w: float = 4. - d.rank*(.12 if d.tight else .076)
		var gap_x: float = a + d.side*3.20
		var low_x: float = a - d.side*3.20
		_floor(d,a,0,9,10.4)
		_floor(d,gap_x,9,14,w)
		_floor(d,gap_x,14+gap,23,w)
		_floor(d,low_x,9,23,w)
		_block(d,"slide",low_x,14.6,w)
		_event(d,"fork",9,22.5,a,d.side)
		for x in [gap_x,low_x]:
			_shard(d,x,10.)
			_shard(d,x,12.2)
			_shard(d,x,20.5)
		_item(d,gap_x,20.20,FOCUS if d.n==4 else rng.randi_range(0,7))
		last = 23.
	if kind.ends_with("gap"):
		_gap(d,a,last,25.,gap)
		last = 25.+gap
	elif kind.ends_with("vault"):
		_beat(d,"vault",a,26.1)
	_floor(d,a,last,32,WIDTH if high else 10.4)

static func _catwalk(d: Dictionary,gap: float) -> void:
	var a: float = d.a
	var kind: String = d.kind
	var x: float = a+d.side*(1.65+d.rank*.16)
	var bridge: float = 3.65-d.rank*(.278 if d.tight else .22)
	if kind.begins_with("beam_slide"): bridge = maxf(bridge,2.48)
	_floor(d,a,0,9.,WIDTH)
	_floor(d,x,9.,21.3,bridge)
	# Keep the alignment target through the span even when a hurdle is
	# present. HUD need not encourage a premature return to the middle.
	_event(d,"beam",9.,21.25 if kind=="beam" else 13.,x,d.side)
	if kind!="beam":
		_beat(d,"slide" if kind.begins_with("beam_slide") else "vault",x,15.,bridge)
	if kind=="beam_slide_gap":
		_gap(d,a,21.3,25.,gap)
		_floor(d,a,25.+gap,32,WIDTH)
	else:
		_floor(d,a,21.3,32,WIDTH)
		if kind=="beam_vault_slide": _beat(d,"slide",a,26.35)

static func _switchbacks(d: Dictionary,gap: float) -> void:
	var a: float = d.a
	var kind: String = d.kind
	var multi := kind!="slalom"
	var entry := 6.15 if kind!="weave" else 9.2
	var second := 16.82 if kind!="weave" else 21.9
	_pass(d,entry if multi else 14.,d.side)
	if multi: _pass(d,second,-d.side)
	if kind=="chicane": _pass(d,27.4,d.side)
	if kind=="weave_gap":
		_gap(d,a,0,25.15,gap)
		_floor(d,a,25.15+gap,32,WIDTH)
	else:
		_floor(d,a,0,32,WIDTH)
		if kind=="weave_vault": _beat(d,"vault",a,26.45)
		if kind=="weave_slide": _beat(d,"slide",a,26.20)

static func _straight(d: Dictionary,gap: float) -> void:
	var a: float = d.a
	var kind: String = d.kind
	var beats := kind.split("_")
	if kind=="twin": beats = PackedStringArray(["gap","gap"])
	var prev := 0.0
	for i in beats.size():
		var beat := beats[i]
		var z := 16.0 if beats.size()==1 else (9.0 if i==0 else 22.0)
		if beats.size()==3: z = 6.20+i*9.42
		if beats.size()==4: z = [5.95,12.55,19.42,25.15][i]
		if beat=="gap":
			_gap(d,a,prev,z,gap)
			prev = z+gap
		elif beat=="pass":
			_pass(d,z,-d.side if i==2 else d.side)
		else:
			_beat(d,beat,a,z)
	_floor(d,a,prev,32,WIDTH)

static func _pass(d: Dictionary,z: float,side: int) -> void:
	var opening: float = 3.86-(.156 if d.tight else .108)*d.rank
	var offset: float = d.a+side*(WIDTH-opening)*.485
	_block(d,"wall",d.a-side*opening*.5,z,WIDTH-opening)
	_event(d,"pass",z,z+1.85,offset,side)
	_shard(d,offset,z-.4)
	_shard(d,offset,z+1.15)

static func _gap(d: Dictionary,x: float,prev: float,z: float,width: float) -> void:
	_floor(d,x,prev,z,WIDTH)
	_event(d,"gap",z,z+width,x)
	_shard(d,x,z+width*.5,2.06)

static func _beat(d: Dictionary,beat: String,x: float,z: float,w := WIDTH) -> void:
	_block(d,beat,x,z,w)
	_event(d,beat,z,z+(2.10 if beat=="slide" else 1.2),x)
	_shard(d,x,z+.64,.48 if beat=="slide" else 1.82)

static func _floor(d: Dictionary,x: float,from: float,to: float,w: float) -> void:
	d.floors.append(Vector4(x,from,to,w))

static func _block(d: Dictionary,kind: String,x: float,z: float,w: float) -> void:
	var base := 1.19 if kind=="slide" else 0.0
	var top := {"vault":.96,"slide":3.18,"wall":3.35,"high":1.86}
	var span := {"vault":1.20,"slide":2.10,"wall":1.79,"high":2.5}
	d.hurdles.append({"kind":kind,"x":x,"z":z,"w":w,"base":base,"top":top[kind],"depth":span[kind]})

static func _event(d: Dictionary,kind: String,z: float,end: float,x: float,side := 0) -> void:
	d.events.append({"kind":kind,"z":z,"end":end,"x":x,"side":side,"done":false})

static func _item(d: Dictionary,x: float,z: float,kind: int,y := 1.14) -> void:
	d.items.append({"p":Vector3(x,y,-z),"id":kind,"taken":false})

static func _shard(d: Dictionary,x: float,z: float,y := .85) -> void:
	_item(d,x,z,SHARD,y)
