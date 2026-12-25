extends "res://tests/v64_station_walk.gd"
# Repeat the two crossings in either direction from the historical starts.
# This is an independent-offset fixture, not a complete story playthrough.
# Four lanes outside the deck are tested both without and with the jumps.
# Forward alone must stay a miss; the actions still allow a deliberate clear.
const A=[[48.31991,-96.77996,5.9],[37.68009,-92.22004,7.]]
const B=[[161.48,-49.,8.3],[154.52,-49.,10.9]]
func scenario(label:String,rows:Array,offset:float,sprint:bool):
	var d:Vector3=(point(rows[1])-point(rows[0])).slide(Vector3.UP).normalized()
	var start:Vector3=point(rows[0])+d.cross(Vector3.UP)*offset
	var goal:Vector3=point(rows[1])+d.cross(Vector3.UP)*offset
	p.respawn(start+Vector3.UP*.055,Vector3.FORWARD)
	await wait(12)
	aim(d)
	await wait(1)
	key(KEY_SHIFT,sprint)
	key(KEY_W,true)
	var low:=minf(goal.y,start.y)-.54
	var prev:Vector3=p.position
	var passed:=false
	for j in 198:
		await physics_frame
		if p.position.y<low:break
		metres+=prev.distance_to(p.position)
		prev=p.position
		if (goal-p.position).dot(d)<(.78 if sprint else .43):
			passed=true
			break
	relax()
	await wait(20)
	route=label+" offset "+str(offset)+(" run" if sprint else " walk")
	var err:=absf(float(p.position.y)-goal.y)
	var gap:=goal.distance_to(p.position)
	if not check(passed and err<.19 and gap<.92 and p.is_on_floor(),"finish at "+str(goal)):
		print("   stopped short ",snappedf(gap,.01)," at ",p.position)
	elif detailed:print("PASS ",route," ",p.position)
func approach(row:Array,bias:float,fast:bool,leap:bool):
	var start:Vector3=point(row[0])+Vector3.BACK*bias
	var goal:Vector3=point(row[1])+Vector3.BACK*bias
	p.respawn(start+Vector3.UP*.055,Vector3.FORWARD)
	await wait(13)
	var dir:=Vector3.LEFT
	aim(dir)
	await wait(1)
	key(KEY_SHIFT,fast)
	key(KEY_W,true)
	var min_height:float=p.position.y
	var prev:Vector3=p.position
	var jumped:=false
	var frames:=0
	var hanging:=0
	var history:=""
	var last:=""
	for j in 182:
		await physics_frame
		var pos:Vector3=p.position
		metres+=prev.distance_to(pos)
		prev=pos
		if p.state!=last:
			last=p.state;history+=last+"@%.2f "%pos.x
		min_height=minf(min_height,pos.y)
		if min_height<start.y-.72:break
		if pos.x<goal.x+.68 and p.is_on_floor():break
		if leap and not jumped and pos.x<row[2]:
			jumped=true;frames=3
		if p.state=="hang":
			hanging+=1
			if hanging==9:frames=3
		else:hanging=0
		var busy:bool=p.state in ["vault","hang","climb"]
		key(KEY_E,leap and jumped and not busy)
		key(KEY_SPACE,frames>0)
		frames-=1
	relax()
	await wait(18)
	route=str(row[2])+" bias="+str(bias)+" fast="+str(fast)+" leap="+str(leap)
	print("CROSS ",route," end ",p.position," low ",snappedf(min_height,.01)," ",history)
	if leap:
		check(jumped and (row[2]<100. or "hang" in history) and min_height>=start.y-.12 and p.position.x<goal.x+1.32 and p.is_on_floor() and absf(p.position.y-goal.y)<.22,"action can clear")
	else:
		check(min_height<start.y-.72,"out of width does not auto-cross")

func _run()->void:
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	w.build(2,CASES.districts()[2])
	p=PILOT.new()
	root.add_child(p)
	p.configure_glide(true)
	w.apply_results([0,0,0])
	await wait(6)
	for k in 2:
		var rows=([A,B][k]).duplicate()
		for n in 2:
			for fast in [true,false]:
				for bias in [-.84,-.42,0.,.42,.84]:
					await scenario(["East viaduct","Dormitory"][k]+str(n),rows,bias,fast)
			rows.reverse()
	# The position where the capsule meets the lip depends on its
	# approach phase. Do not test only one convenient starting point.
	for i in 12:
		for fast in [true,false]:
			for rev in [false,true]:
				var trial:=B.duplicate(true)
				if rev:trial.reverse()
				trial[0][0]+=(-1 if rev else 1)*i*.025
				await scenario("Exit phase "+str(i)+(" down" if rev else " up"),trial,0.,fast)
	for row in [
		[[51.51991,-95.057,5.9],[38.796,-95.057,7.],47.21],
		[[164.72,-49.,8.3],[153.832,-49.,10.9],160.074]]:
		for bias in [-2.48,2.48]:
			await approach(row,bias,true,false)
			await approach(row,bias,false,false)
			await approach(row,bias,true,true)
	p.queue_free()
	w.queue_free()
	await wait(7)
	print("Two landings ",assertions-failures,"/",assertions," checks, metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)
