extends "res://tests/v64_receipt_live.gd"
## The cook is present once per visit; she's not a challenge or a main
## issuer. The positions below are body fixtures, not a movement replay.
const Folk = preload("res://game/openstory/street_folk.gd")
func _run() -> void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-night-meal-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	await _tap(KEY_F5)
	_check(s.flow=="shelf","F5 opens normal shelf")
	var data:Dictionary=s.districts[2].npcs.duplicate(true)
	for i in [2,1,2,0,2]:
		await _menu(i)
		_check(s.trials.enabled()==[2,3,2][i],"no extra challenge")
		_check(s.districts[2].npcs==data,"cast table not mutated")
		if i!=2:
			_check(not s.stage.residents.has(Folk.COOK),"no cook in another district")
			continue
		var meal=s.stage.get_node_or_null("NightMeal")
		_check(meal!=null,"real cable and kitchen")
		if meal==null:continue
		Folk.build(s)
		Folk.build(s)
		var actor=s.stage.residents.get(Folk.COOK)
		_check(is_instance_valid(actor) and s.stage.residents.size()==9,"one extra independent resident")
		if actor==null:continue
		var count:=0
		for n in s.stage.find_children("*","Node3D",true,false):
			if n.get_script()==actor.get_script() and n.actor_id=="florist":count+=1
		_check(count==1,"single instance even after rebuilding")
		var before:String=s.nav.current()
		var flags:Array=s.marks.duplicate(true)
		await _use(Folk.COOK)
		if not s.flow=="dialog":
			_check(false,"could not open real conversation")
			continue
		await _step(14)
		var text:=_visible()
		_check(text.contains("禾婆婆") and text.contains("橙色翼标") and text.contains("接饭台"),"motivated hint")
		_check(s.ui._focus.text=="继续探索" and s._face==Folk.COOK,"ordinary optional conversation; not a job")
		_frame("night-cook")
		await _tap(KEY_ENTER)
		_check(s.flow=="play" and s.p.visible and not meal.started and not meal.ordered,"no premature trigger or hidden body")
		_check(flags==s.marks and s.trials.active==-1 and before==s.nav.current(),"no compass, job or challenge disruption")
	s.leave()
	await _step(8)
	g.queue_free()
	await _step(6)
	print("V64_NEIGHBOR %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
