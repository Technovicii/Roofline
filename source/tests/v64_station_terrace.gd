extends "res://tests/v64_station_diner.gd"
## Two turns on the shift roof. From mobile lunch to the sawtooth
## factory; back through the north ring to the outdoor movie steps.
## Native uses F5 and real input, no character placement or edits.
const NW=[[-132.,174.72,12.],[-132.,181.88,12.],[-151.3,181.88,9.7,{"jump":12.57}],[-161.21,168.07,9.7],[-161.21,159.63,10.98,{"jump":8.4,"grip":6.4}],[-161.21,142.63,16.34]]

const FIRE=[[-161.21,142.63,16.34],[-161.21,133.5,18.08,{"jump":7.4,"grip":6.}],[-161.21,128.52,19.966,{"jump":4.11,"grip":3.8}],[-161.21,114.,23.843]]
const FLUE=[[-161.21,114.,23.843],[-161.21,82.5,17.77,{"jump":29.9,"wing":5.21}],"station_vista_1"]
const FLUE_RETURN=[[-164.,82.5,17.77],[-159.9,82.5,17.77],[-156.15,127.,10.25,{"jump":40.2,"wing":7.4}]]
const THEATRE=[[-132.,174.72,12.],[-118.,179.327,12.],[-101.5,179.327,14.4,{"jump":10.4,"grip":7.3}],[-95.,177.,14.4],[-68.,177.,10.1,{"jump":15.5}],[-43.,177.,8.6,{"jump":16.7}]]
const FOOTBRIDGES=[[-132.,174.72,12.],[-118.,185.66,12.],[-95.,185.66,14.4],[-95.,168.17,14.4],[-68.,168.17,10.1],[-68.,185.43,10.1],[-43.,185.43,8.6]]
const WINDROOF=[[-43.,177.,8.6],[-51.852,177.,8.6],[-51.852,180.81,8.6],[-34.123,180.81,15.22],[-34.123,168.18,15.22],[-7.6,165.,10.71,{"jump":24.9,"wing":4.8}]]
const ARCRET=[[-3.7,165.,10.71],[-29.964,166.71,7.52,{"jump":20.67,"wing":3.8}],[-42.,166.7,8.6,{"grip":12.1}]]
const RINGBACK=[[-156.15,127.,10.25],[-171.34,127.,10.25],[-171.34,142.63,16.34],[-161.21,142.63,16.34],[-161.21,159.63,10.98],[-161.21,172.27,9.7,{"jump":11.1}],[-151.3,181.88,9.7],[-132.,181.88,12.,{"jump":13.8,"grip":11.89}],[-132.,174.72,12.]]
const UNDER=[[-43.,177.,8.6],[-46.46,173.,8.6],[-46.46,185.6,8.6,{"slide":7.69,"require":"slide"}],[-43.,185.6,8.6],[-43.,174.32,8.6],[-51.853,174.32,8.6],[-51.853,180.81,8.6],[-34.123,180.81,15.22]]
const EASTBACK=[[-42.,166.7,8.6],[-48.99,166.6,8.6],[-49.,147.,6.9],[-50.,127.,10.25]]

func _run()->void:
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	native=true
	args.append("promenade")
	await _native()
	print("Station terrace ",assertions-failures,"/",assertions," metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)

func _promenade()->void:
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	meal=w.get_node("NightMeal")
	route="from station"
	if not await run_route(START.slice(1)+WEST.slice(0,4)+INTERCHANGE.slice(0,2)+THROUGH,false):return
	route="lunch"
	if not await run_route(LOW+WIND_RISE.slice(1),false):return
	if not check(meal.rolling,"dinner started"):return
	await wait(244)
	check(meal.served and meal._bowls.is_visible_in_tree(),"meal on the table")
	route="factory"
	if not await run_route(NW.slice(1)+FIRE.slice(1)+FLUE.slice(1),false):return
	route="back to night train"
	if not await run_route(FLUE_RETURN.slice(1)+RINGBACK.slice(1),false):return
	route="cinema"
	var route_in:=FOOTBRIDGES.slice(1)+[[-51.852,185.43,8.6]] if "walk" in args else THEATRE.slice(1)+[WINDROOF[1]]
	if "under" in args:route_in=THEATRE.slice(1)+UNDER.slice(1)
	if not await run_route(route_in+WINDROOF.slice(4 if "under" in args else 2),false):return
	var film:Node3D=w.get_node("NorthLine").starlight
	if not check(is_instance_valid(film),"theatre on the roof"):return
	var initial:=film.position.x
	await wait(24)
	check(is_equal_approx(initial,film.position.x)==("still" in args),"train runs unless motion is reduced")
	route="tower to northern apron"
	if not await run_route(ARCRET+EASTBACK.slice(1),false):return
	check(meal.served and s.current==2 and s.flow=="play","normal free play after perimeter walk")
