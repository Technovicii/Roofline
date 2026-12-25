extends "res://tests/v64_pilot.gd"
## Real market: first vent to the lanterns, or turn back through both
## wind columns. No trajectory writes, jumps, teleports or clock skips
## between takeoff and touchdown. Pass -- stress for the offset matrix.
const LOW := Vector3(138.,0.,11.)
var bearing:=36.
var high:=0.
var span:=0
var walls:=0
var previous:=Vector3.FORWARD
var peak_bend:=0.
var maximum_speed:=0.
var held:={}
var ring_stable:=true

func _initialize() -> void:
	run.call_deferred()

func set_key(code:Key,down:=true) -> void:
	if down==held.get(code,false):return
	key(code,down)
	held[code]=down

func start_wind(course:=36.) -> void:
	held.clear()
	bearing=course
	await ready_at(LOW,Vector3.RIGHT.rotated(Vector3.UP,-deg_to_rad(course)))
	set_key(KEY_SPACE)
	await ticks(280)
	check(p.glide.hovering and absf(p.position.y-19.25)<.15 and record.count("风满")==1,"first vent reaches rest")
	previous=p.glide._heading
	peak_bend=0.
	maximum_speed=0.
	high=p.position.y
	span=0
	walls=0
	ring_stable=true
	set_key(KEY_W)

func step() -> void:
	turn(deg_to_rad(-90.-bearing),3.8)
	await physics_frame
	if p.is_on_wall():walls+=1
	if p.glide.active:
		high=maxf(high,p.position.y)
		if p.glide.lifting and p.position.x>148.:span+=1
		if p.glide.lifting and p.glide.shadow.visible:ring_stable=false
		if not p.is_on_wall():
			peak_bend=maxf(peak_bend,absf(rad_to_deg(previous.signed_angle_to(p.glide._heading,Vector3.UP))))
		previous=p.glide._heading
		maximum_speed=maxf(maximum_speed,p.get_speed())

func secure() -> void:
	set_key(KEY_E)
	for i in 105:
		if p.state=="hang" or p.is_on_floor() or p.position.y<5.:break
		await step()
	if p.state=="hang":
		set_key(KEY_E,false)
		set_key(KEY_SPACE,false)
		await ticks(7)
		if p.state=="hang":
			set_key(KEY_SPACE)
			await ticks(3)
			set_key(KEY_SPACE,false)
	for i in 100:
		if p.is_on_floor() or p.position.y<4.:break
		await step()
	release()

func ticket(place:int) -> bool:
	var q:Vector3=p.position
	if not p.is_on_floor():return false
	match place:
		3:return q.x>163. and q.z< -9. and absf(q.y-12.85)<.12
		5:return q.x>164. and q.z>14. and absf(q.y-17.6)<.12
		6:return q.x>164. and q.z>=31. and absf(q.y-20.15)<.12
		7:return q.x>=149. and q.x<=159. and q.z>=31. and absf(q.y-22.55)<.12
	return false

func launch_cross() -> void:
	await start_wind()
	for i in 170:
		if p.position.x>144.45:bearing=42.
		if p.position.x>=148.:break
		await step()
	set_key(KEY_S)
	set_key(KEY_W,false)

func cross(place:int,early:=false) -> void:
	await launch_cross()
	if early:set_key(KEY_W)
	match place:
		5:bearing=-20.
		6:bearing=40.
		7:bearing=90.
	for i in 160:
		if p.position.x>154. or p.position.y<8.:break
		await step()
	set_key(KEY_S,false)
	set_key(KEY_W)
	for i in 160:
		if p.position.y<7. or p.is_on_floor():break
		if (place==7 and p.position.z>=30.) or (place!=7 and p.position.x>=162.):break
		await step()
	set_key(KEY_SPACE,false)
	await secure()
	if early:
		check(not ticket(place) and span==0 and walls>0,"turning at the outer wall misses the rising air")
		return
	check(ticket(place),"pick roof %d while braking"%place)
	check(span>70 and high>22.7 and high<23.4 and walls==0,"second vent crossing is clear; final tower still higher")
	check(record.count("开翼")==1 and record.count("借风")==2 and ring_stable,"no fake touchdown or extra open")
	check(maximum_speed<11.23 and peak_bend<=3.02,"turn and speed caps")

func retreat(pivot:float,offset:float) -> bool:
	await launch_cross()
	for i in 175:
		if p.position.x>=pivot:break
		await step()
	# The route approaches the higher vent from the north-west. Brake
	# while turning clockwise; early roll-out runs into the pier.
	set_key(KEY_W)
	for i in 73:
		bearing=150. if i<21 else 233.+offset
		await step()
	set_key(KEY_S,false)
	for i in 140:
		if p.position.x<144.5:bearing=210.+offset*.35
		if p.position.x<141.5:break
		await step()
	var corner:Vector3=p.position
	var return_walls:=walls
	set_key(KEY_W,false)
	set_key(KEY_S)
	bearing=-42.
	for i in 49:
		if i>=14:set_key(KEY_W)
		await step()
	set_key(KEY_S,false)
	for i in 250:
		if p.position.x>=161.8 or p.position.z< -8.5 or p.position.y<5.:break
		await step()
	if p.position.x>=161.8:set_key(KEY_SPACE,false)
	await secure()
	var good:=ticket(3)
	print("RETURN %.2f %d: wall %d/%d height %.2f pivot "%[pivot,offset,return_walls,walls,high],corner," end ",p.position," ",record)
	if pivot==153. and offset==6.:
		check(good and record.has("攀上屋顶"),"backtrack, catch and climb")
		check(span>0 and walls==0 and peak_bend<3.02,"braked reversal and low-vent turn with clearance")
		check(record.count("开翼")==1 and record.count("借风")>=3 and record.count("风满")==1,"two vents, three contacts, one arc")
		check(maximum_speed<=11.21 and high<23.4 and ring_stable,"no acceleration or false landing mark")
	return good

func run() -> void:
	await launch_game()
	if await visit(0):
		for goal in [5,6,7]:await cross(goal)
		await cross(5,true)
		if "stress" in args:
			var successes:=0
			for at in [151.,152.,153.,154.,155.]:
				for angle in [-6.,0.,6.]:
					if await retreat(at,angle):successes+=1
			check(successes>=12,"turning window: %d/15 landed"%successes)
		else:
			await retreat(153.,6.)
	await report("DOUBLE_WIND")
