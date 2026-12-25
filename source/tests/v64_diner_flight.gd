extends "res://tests/v64_pilot.gd"
## Start on the elevated north loop, then drive the entire carriage roof,
## hot vent, loading apron and final catch without a reset or an injected move.
const PLATFORM := Vector3(-132.,10.25,-123.23)
func _initialize() -> void:run.call_deferred()

func run() -> void:
	await launch_game()
	if await visit(2):
		var order = story.stage.get_node_or_null("NightMeal")
		if check(is_instance_valid(order) and order.pilot==p,"public handoff follows actual pilot"):
			await through(order)
	await report("DINER_FLIGHT")

func through(order) -> void:
	await ready_at(PLATFORM,Vector3.FORWARD)
	if not check(p.is_on_floor() and p.position.distance_to(PLATFORM)<.08,"standing on north skywalk"):return
	key(KEY_W)
	key(KEY_SHIFT)
	var mode := 0
	var latch := 0
	var start := 0
	var plant := 0
	var slowest := 99.
	var final := false
	var takeoff := 125.5
	var release_at := 7.10
	var slip := false
	var entry := Vector3.ZERO
	var v_entry := 0.
	var distance := 0.
	var prior: Vector3=p.position
	var seen := {}
	var snap := false
	for i in 540:
		var north:float=-p.position.z
		var h:float=p.position.y
		var delta:float=p.position.distance_to(prior)
		if delta>1.:slip=true
		distance+=delta
		prior=p.position
		if i>90 and h<4.1:break
		if not seen.has(mode):
			seen[mode]=true
			print("DINER ",mode," #",i," ",prior," ",p.state)
		match mode:
			0:
				if north>takeoff:
					key(KEY_SPACE)
					mode=1
			1:
				if p.glide.active:
					key(KEY_S)
					mode=2
			2:
				if h<release_at:
					key(KEY_S,false)
					mode=3
				elif h<8.5 and not snap:
					snap=true
					photo("meal-01-approach")
			3:
				if h<5.04:
					key(KEY_C)
					start=i
					mode=4
			4:
				if p.is_on_floor():
					entry=p.position
					v_entry=p.get_speed()
					plant=i
					key(KEY_SPACE,false)
					mode=5
			5:
				slowest=minf(slowest,p.get_speed())
				if north>142.37 and snap:
					snap=false
					photo("meal-02-under")
				if north>143.4:
					key(KEY_C,false)
					mode=6
			6:
				if north>153.65:
					key(KEY_SPACE)
					mode=7
			7:
				if north>163.20:
					key(KEY_SPACE,false)
					key(KEY_E)
					mode=8
				elif north>160.6 and not snap:
					snap=true
					photo("meal-03-vent")
			8:
				if p.state=="hang":
					key(KEY_E,false)
					latch=i
					mode=9
				elif p.is_on_floor() and h>9.35:
					key(KEY_E,false)
					mode=10
			9:
				if i-latch==8:key(KEY_SPACE)
				if i-latch==12:key(KEY_SPACE,false)
				if p.is_on_floor() and h>9.35:mode=10
			10:
				if north>166.85:
					key(KEY_SPACE)
					mode=11
			11:
				if north>167.9:
					key(KEY_SPACE,false)
					key(KEY_E)
					mode=12
			12:
				if p.state=="hang":
					key(KEY_E,false)
					latch=i
					mode=13
				elif p.is_on_floor() and h>11.8:mode=14
			13:
				if i-latch==8:key(KEY_SPACE)
				if i-latch==12:key(KEY_SPACE,false)
				if p.is_on_floor() and h>11.8:mode=14
			14:
				if north>174.1:
					final=true
					break
		await physics_frame
	release()
	print("DINER FLIGHT touchdown %.2f / %.2f lag %d sill %.2f path %.2f "%[-entry.z,v_entry,plant-start,slowest,distance],record)
	check(plant-start in range(3,9) and absf(entry.y-4.78)<.06 and v_entry>7.,"held slide requested before actual roof contact")
	check(record.count("展翼减速")==1 and record.count("滑铲")==1 and slowest>7.,"brake, release, clear the shutter")
	check(record.count("开翼")==2 and record.count("借风")==1 and record.has("抓住屋檐"),"second flight and catch")
	check(final and not slip and distance>51. and p.is_on_floor() and not p.glide.active,"one continuous manual line to the upper roof")
	check(order.ordered and order.rolling and not order.missed,"meal travels only after the last catch")
	await ticks(90)
	var delay:float=order.elapsed
	await tap(KEY_TAB)
	await ticks(21)
	check(story.flow=="journal" and paused and order.elapsed==delay,"journal pauses cable")
	await tap(KEY_ESCAPE)
	await ticks(155)
	check(story.flow=="play" and order.served and not order.rolling and order._received.visible and not order._waiting.visible,"warm meal handed over")
	photo("meal-04-receipt")
