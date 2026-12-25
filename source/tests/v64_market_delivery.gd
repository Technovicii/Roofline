extends "res://tests/v64_market_story.gd"
const ROUTE=preload("res://tests/v64_market_routes.gd")
const TANK_EXIT:=[[-102.55,6.6,4.08,44.19,0,16.6]]
const PARASOL_EXIT:=[[78,-77,12.05,11.77,6.9],[61,-69.2,0],[-6,-69.3,0],[-8.5,-60,0],[-12,-59,0]]
func handover(job:int,first:String,last:String,route:Array)->void:
	if s.flow=="dialog":await tap(KEY_ESCAPE)
	await start(w.anchors[first],Vector3.FORWARD)
	await tick(48)
	check(s._nearest(p.position)==first,"Take "+first)
	await tap(KEY_E)
	if s.flow=="dialog":await tap(KEY_ESCAPE)
	await tick(12)
	check((int(s.marks[0][job])&1)!=0,"Received")
	if not await run_legs(route,last):return
	check(s._nearest(p.position)==last,"At "+last)
	await tap(KEY_E)
	check((int(s.marks[0][job])&4)!=0,"Delivered "+last)
	print("CLOCK ",job,": ",s.clocks[0][job]," seconds. Stored: ",s.best[0][job])
	if s.flow=="dialog":await tap(KEY_ESCAPE)
func _test()->void:
	if not await start_story():
		quit(1)
		return
	var args:=OS.get_cmdline_user_args()
	if not "paper" in args:await handover(1,"optional_a","optional_b",TANK_EXIT+ROUTE.ROUTES.glass.slice(1))
	if not "pool" in args:await handover(2,"optional2_a","optional2_b",PARASOL_EXIT+ROUTE.ROUTES.dinner.slice(1))
	print("MARKET_DELIVERY ",total-failures,"/",total)
	quit(1 if failures>0 else 0)
