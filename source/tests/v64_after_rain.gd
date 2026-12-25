extends "res://tests/v64_home_replies.gd"
## F5 and keyboard interactions at the real board. Save bits are controlled
## UI fixtures, not a gameplay speedrun. Check every subset for spoilers.
func _find(label:String) -> Button:
	for b: Button in s.ui.screen.find_children("*","Button",true,false):
		if b.visible and b.text==label: return b
	return null
func _press(label:String) -> bool:
	var b:=_find(label)
	_check(b!=null,"button "+label)
	if not b:return false
	b.grab_focus()
	await _tap(KEY_ENTER)
	await _step(17)
	return true
func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-after-rain-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	capture=DisplayServer.get_name()!="headless" and folder!=""
	await _tap(KEY_F5)
	await _step(15)
	_fake_jobs(63)
	await _menu(0)
	s.thanked_mail=[7,7,7]
	s.found_mail=[7,7,7]
	s.home.inspect(s)
	await _step(20)
	_check(not s.home.checked_in and s.home._pages(s).is_empty() and _find("雨停以后")==null,"no ending on the player's behalf")
	await _close()
	s.thanked_mail=[0,0,0]
	await _use("coordinator")
	await _step(18)
	if not await _press("我也平安"):
		quit(1)
		return
	_check(s.home.checked_in and _find("雨停以后")==null,"not a single pickup gives an ending")
	s.thanked_mail=[7,7,7]
	s.found_mail=[0,0,0]
	_check(s.home._pages(s).is_empty(),"orphaned reply bits never unlock anything")
	s.found_mail=[7,7,7]
	for flags in 512:
		s.thanked_mail=[flags&7,(flags>>3)&7,flags>>6]
		var mask:=0
		for entry in s.home._pages(s):mask|=1<<entry
		_check(mask==flags,"delivery subset "+str(flags))
	var before:Array=[s.marks.duplicate(true),s.thanked_mail.duplicate(),s.found_mail.duplicate(),s.home.visited]
	s.home.inspect(s)
	await _shot("coda-desk")
	if not await _press("雨停以后"):
		quit(1)
		return
	for i in 9:
		var line:String=s.home.CODAS[floori(i/3.)][i%3]
		_check(_visible().contains(line) and _visible().contains("雨停以后"),"page "+str(i))
		await _shot("after-%d"%i)
		if i<8 and not await _press("下一页"):break
	_check(not _find("下一页"),"no accidental wrap")
	await _press("上一页")
	_check(_visible().contains(s.home.CODAS[2][1]),"returns one page")
	await _press("回到告示板")
	_check(_visible().contains("留给林渡") and s.ui._focus.text=="继续探索","returns with safe default")
	_check(before==[s.marks,s.thanked_mail,s.found_mail,s.home.visited],"no tasks, replies or visits manufactured")
	await _close()
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(6)
	print("V64_AFTER_RAIN %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
