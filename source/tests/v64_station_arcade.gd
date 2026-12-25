extends "res://tests/v64_station_walk.gd"
## F5, no relocation. Walk both streets, stairs, old upper room.
## The grip test also runs the two older loading-bay grabs from inside.
const ARRIVAL=[[0.,-16.,0.],[-22.,-16.,0.],[-22.,.2,0.],[-46.,.2,0.],[-46.,6.52,0.],[-69.83,6.52,0.],[-69.83,-84.,0.]]
const CROSSING=[[-69.83,-121.,0.],[-69.83,-101.5,0.],[-86.1,-101.5,0.],[-51.,-101.5,0.],[-51.,-86.,0.],[-60.42,-86.,0.]]
const TEA_STAIR=[[-60.42,-112.36,6.6],[-70.21,-112.36,6.6],[-70.21,-101.5,6.6],[-76.281,-101.5,6.6]]
const TURNING=[[-60.42,-112.36,6.6],[-53.63,-112.36,6.6],[-53.63,-101.29,9.7],[-63.,-101.29,9.7]]
const OLD=[[-63.,-130.,8.4],[-63.,-99.,9.7],[-63.,-70.,0.]]
var slow:=false
func _run()->void:
	args=OS.get_cmdline_user_args()
	native=true
	detailed="detail" in args
	slow="walk" in args
	args.append("promenade")
	await _native()
	print("Station arcade: ",assertions-failures,"/",assertions," checks, metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)

func walk(step:Variant)->bool:
	if not slow:return await super(step)
	var q:=point(step)
	var d:Vector3=(q-p.position).slide(Vector3.UP)
	if d.length()<.55 and absf(q.y-p.position.y)<.33:return true
	aim(d.normalized())
	await wait(1)
	key(KEY_W,true)
	var prev:Vector3=p.position
	var arrived:=false
	for tick in 100+int(d.length()*19):
		await physics_frame
		metres+=prev.distance_to(p.position)
		prev=p.position
		if p.is_on_floor() and (q-prev).slide(Vector3.UP).length()<.51 and absf(q.y-prev.y)<.33:
			arrived=true
			break
		if (q-prev).dot(d.normalized())< -1.45:break
	relax()
	await wait(19)
	if detailed:print("step ",q," → ",p.position)
	return check(arrived and p.position.distance_to(q)<.84,"no sprint: "+str(q))

func _promenade()->void:
	if "powered" in args:
		route="restore both circuits"
		slow=false
		if not await run_route(START+WEST+INTERCHANGE+EAST+RETURN.slice(0,10),false):return
		if not check(int(s.marks[2][0])&4!=0,"repair enabled normally"):return
		slow="walk" in args
	route="north road"
	if not await run_route(ARRIVAL,false):return
	if "back" in args:
		route="roof stairs"
		if not await run_route([[-69.83,-71.,0.],[-63.,-70.,0.],[-63.,-101.29,9.7]],false):return
		var down=TURNING.slice(0,3)
		down.reverse()
		if not await run_route(down+[[-60.42,-86.,0.],[-51.,-86.,0.],[-51.,-101.5,0.],[-86.1,-101.5,0.],[-86.1,-121.,0.],[-69.83,-121.,0.],[-69.83,-74.,0.]],false):return
	else:
		if not await run_route(CROSSING+TEA_STAIR,false):return
		if "grip" in args:
			slow=false
			for y in [-94.,-109.]:
				route="retained grab at "+str(y)
				if not await run_route([[-76.281,y,6.6],[-91.4,y,6.1],[-68.,y,9.7,{"jump":8.8,"grip":9.4,"require":"hang"}]],false):return
				if y== -94.:
					if not await run_route([[-68.,-101.5,9.7],[-53.63,-101.29,9.7],[-53.63,-112.36,6.6],[-70.21,-112.36,6.6],[-70.21,-101.5,6.6],[-76.281,-101.5,6.6]],false):return
			if not await run_route([[-63.,-109.,9.7]]+OLD,false):return
		else:
			if not await run_route([[-70.21,-101.5,6.6],[-70.21,-112.36,6.6]]+TURNING+OLD,false):return
	if "powered" in args:
		check(int(s.marks[2][0])&4!=0,"power remains on")
	else:
		check(int(s.marks[2][0])==0 and int(s.marks[2][2])==0,"public space remains unpowered")
	print("AT END ",p.position)
