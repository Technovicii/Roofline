extends "res://tests/v64_glide_pause.gd"
## The film budget switch is visual only, also when F4 is opened
## while a story glide is still underway.
func run()->void:
	await launch_game()
	game.settings.options.quality=2
	game.settings._apply("quality")
	if not await visit(0):
		await report("FILM_AIRBORNE_SETTINGS")
		return
	var vista=story.stage.vista
	await takeoff()
	await tap(KEY_F4)
	check(paused and story.flow=="pause" and game.settings_open() and p.glide.active,"F4 freezes a real glide")
	var then:Vector3=p.position
	var meters:float=p.glide.distance
	var landings:int=p.glide.last_landing.get("count",0)
	await tap(KEY_TAB)
	check(game.settings._index==5,"real settings selects quality")
	await tap(KEY_RIGHT)
	check(game.settings.options.quality==3 and not vista.is_film_active(),"integrated profile takes effect mid-glide")
	await ticks(15)
	check(p.position==then and is_equal_approx(p.glide.distance,meters) and p.glide.active,
		"graphics switching neither advances nor cancels a glide")
	check(p.glide.last_landing.get("count",0)==landings,"no artificial landing while paused")
	await tap(KEY_ESCAPE)
	check(not game.settings_open() and paused and game.settings.options.quality==2 and vista.is_film_active(),
		"cancel restores quality without resuming early")
	await tap(KEY_ESCAPE)
	check(not paused and story.flow=="play" and p.glide.active,"return to actual flight")
	await ticks(14)
	check(p.position.distance_to(then)>1.0 and p.glide.distance>meters+1.0,
		"held flight inputs continue moving the runner after F4")
	await report("FILM_AIRBORNE_SETTINGS")
