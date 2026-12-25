extends "res://tests/v64_vista_film.gd"
## Use the real pause buttons and F9 after leaving Story. The district
## lighting owner must not follow the runner into older gameplay modes.
func menu_from_story()->void:
	await tap(KEY_ESCAPE)
	var back:Button
	for b:Button in story.ui.screen.find_children("*","Button",true,false):
		if b.visible and b.text=="返回主界面":
			back=b
			break
	check(is_instance_valid(back) and story.flow=="pause","real Story pause offers menu")
	if back:
		back.grab_focus()
		await tap(KEY_ENTER)
		await ticks(7)
	check(not story.active and game.phase=="menu","pause button returns to main menu")

func run():
	await launch_game()
	game._show_menu()
	owner=game.world
	for settings in [[2,1],[3,2]]:
		var quality: int = settings[0]
		var index: int = settings[1]
		await profile(quality,false)
		var city:=owner_state()
		var sky:Sky=owner.environment.sky
		var starting_preset:int=owner.preset
		await tap(KEY_F5)
		if not await visit(index):continue
		v=story.stage.vista
		check(v.is_film_active()==(quality==2),"quality-specific story atmosphere")
		check(owner.visual_budget_changed.get_connections().size()==1,"one mounted district listener")
		await menu_from_story()
		check(owner.visual_budget_changed.get_connections().is_empty(),"no stale scene listener")
		check(owner.environment.sky==sky and different(city,owner_state()).is_empty(),"exact base city after Story")
		await tap(KEY_F9)
		check(game.escape.active and game.phase=="escape_select","ordinary F9 still opens")
		await tap(KEY_ENTER)
		await ticks(27)
		check(p._escape_run and game.phase=="play" and game.escape.distance>0.,"actual chase still flows")
		check(owner.visual_budget_changed.get_connections().is_empty(),"escape never owns a district view")
		await tap(KEY_ESCAPE)
		check(game.phase=="pause","real F9 pause")
		await tap(KEY_UP)
		await tap(KEY_ENTER)
		await ticks(8)
		check(not game.escape.active and not p._escape_run and game.phase=="menu","pause exit to city remains playable")
		check(owner.environment.sky==sky and owner.chapter_profile==-1 and owner.preset==starting_preset,
			"city lighting and chosen weather recovered")
	await report("FILM_MODE_RETURN")
