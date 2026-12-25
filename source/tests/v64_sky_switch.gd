extends "res://tests/v64_vista_film.gd"
## Production F5 + F4, before the next physics or rendered frame. Use a fresh
## user-data directory at an unlocked quality setting. No comparison hooks.
var changes:=0
func budget()->void:
	changes+=1
func step(code:Key)->void:
	key(code)
	key(code,false)
func owns(i:int,quality:int,quiet:bool)->void:
	var fine:=quality==2 and not quiet
	var lean:=quality==3
	var grade:Dictionary=v._film.negative(i,v.STOCK[i]) if fine and v._film else v.STOCK[i]
	check(owner.environment.sky.sky_material==v._sky_mat and v.is_film_active()==fine,"immediate sky "+str([i,quality,quiet]))
	check(is_equal_approx(owner.sun.light_energy,float(grade.key_e)) and owner.environment.fog_light_color==Color(grade.fog),"immediate sun and fog")
	check(owner._low_spec==lean and owner._quiet==quiet and owner.environment.sky.radiance_size==(Sky.RADIANCE_SIZE_32 if lean else Sky.RADIANCE_SIZE_128),"actual preferences and budget")
	if i==1:
		check(v._harbor_glass!=null and v._harbor_glass._film==fine,"port lamps on the same frame")
	if i==2:
		check(v._night_shift!=null and v._night_shift.film_enabled==fine,"station lamps on the same frame")

func run()->void:
	await launch_game()
	owner=game.world
	await profile(2,false)
	var saved:Dictionary=game.settings.options.duplicate(true)
	var base_sky:Sky=owner.environment.sky
	var outside:=owner_state()
	owner.visual_budget_changed.connect(budget)
	for i in 3:
		if i>0:await tap(KEY_F5)
		if not await visit(i):continue
		v=story.stage.vista
		check(owner.visual_budget_changed.get_connections().size()==2,"one district watcher")
		await tap(KEY_F4)
		check(game.settings._open and paused,"real F4 settings overlay")
		await tap(KEY_TAB)
		check(game.settings._index==5,"quality row")
		for quality in [3,2,3,2]:
			var old:=changes
			step(KEY_RIGHT if quality==3 else KEY_LEFT)
			check(int(game.settings.options.quality)==quality and changes==old+1,"one key, one quality submission")
			owns(i,quality,false)
			var stock=v._film
			await ticks(12)
			check(changes==old+1 and v._film==stock,"no delayed second update")
		await tap(KEY_UP)
		await tap(KEY_UP)
		check(game.settings._index==3,"accessibility row")
		for value in [true,false]:
			var old:=changes
			step(KEY_RIGHT)
			check(bool(game.settings.options.reduced_motion)==value and changes==old+1,"one motion submission")
			owns(i,2,value)
		await tap(KEY_ENTER)
		await tap(KEY_ESCAPE)
		check(not paused and story.flow=="play","resume without sky flash")
		var district_preset: int = owner.preset
		step(KEY_F6)
		check(owner.preset==district_preset and owner.environment.sky.sky_material==v._sky_mat,"story keeps its own sky on F6")
		game._show_menu()
		await ticks(9)
		check(owner.visual_budget_changed.get_connections().size()==1,"old district unsubscribed")
		check(not story.active and owner.chapter_profile==-1 and owner.environment.sky==base_sky and different(outside,owner_state()).is_empty(),"exact ordinary city restored")
		check(game.settings.options==saved,"same settings as before")
	var city_preset: int = owner.preset
	step(KEY_F6)
	check(owner.preset==posmod(city_preset+1,3),"ordinary city can still cycle its sky with F6")
	step(KEY_F6)
	step(KEY_F6)
	check(owner.preset==city_preset and owner.environment.sky==base_sky,"city weather cycle restores its prior sky")
	owner.visual_budget_changed.disconnect(budget)
	await report("SKY_SWITCH")
