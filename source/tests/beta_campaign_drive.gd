extends "d2_campaign_drive.gd"
## Real player and inputs; no transform, velocity or progress writes.
## B → End → Enter, then nine times Enter on each finish card.
## --collect-all drives the side trips; --from-gates tests 122 R recoveries.
func _run() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file=path
	root.add_child(game)
	player=game.player
	player.action_performed.connect(_act)
	for i in 5: await physics_frame
	tap(KEY_B)
	tap(KEY_END)
	var passed:=0
	for ch in range(12,22):
		chapter=ch
		planned=0
		tap(KEY_ENTER)
		for i in 8: await physics_frame
		if game.phase!="play" or game.campaign.index!=ch:
			printerr("FAIL: cannot launch ",ch+1)
			fail+=1
			break
		if tight or ch%2==1: tap(KEY_V)
		await physics_frame
		var data:Dictionary=game.campaign.data
		seen.clear()
		await _race(data)
		_stop()
		if game.phase!="chapter_done" or game.current_gate!=data.gates.size() or game._total_falls!=planned or (reset_each and planned!=game.current_gate-1):
			printerr("FAIL: chapter ",ch+1," gate=",game.current_gate," retries=",game._total_falls,
				" phase=",game.phase," pos=",player.global_position," elapsed=",game.elapsed)
			fail+=1
			break
		passed+=game.current_gate
		print("Ch. %02d  %s  %d gates  %d legs  %.1f m  %.2f s  %d retries  supplies pressed=0  clues=%d  actions=%s"%
			[ch+1,game.campaign.ui.info.title,game.current_gate,data.moves.size(),data.length,game.elapsed,game._total_falls,
			game.campaign.archive.count(ch),seen])
		if reset_each: print("Planned R restarts: ",planned,"; unplanned: ",game._total_falls-planned)
		if collect_all and game.campaign.archive.count(ch)!=3: fail+=1
		if not seen.has("蹬墙跑") or not seen.has("蓄力远跳") or not seen.has("滑铲"):
			printerr("FAIL: missing skill ",ch+1)
			fail+=1
		if not collect_all and not reset_each and game.elapsed>game.campaign.ui.info.par:
			printerr("FAIL: missed par ",ch+1)
			fail+=1
		if collect_all and ch==21 and game.campaign.ui.info.outro!=preload("res://game/campaign/chronicle.gd").COAST_END:
			fail+=1
	if fail==0:
		tap(KEY_ENTER)
		if game.phase!="chapter_select" or game.campaign.ui.index!=21 or passed!=132: fail+=1
		tap(KEY_ESCAPE)
		if game.phase!="menu" or not game.city.is_inside_tree(): fail+=1
		print("Postal campaign end-to-end: ",passed," gates, city restored=",game.city.is_inside_tree())
	var archive:String=game.campaign.archive.path
	game.queue_free()
	for i in 3: await physics_frame
	for file in [path,archive,archive+".prev",archive+".new"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("Postal campaign failures: ",fail)
	quit(int(fail>0))

