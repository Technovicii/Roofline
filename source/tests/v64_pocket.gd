extends "res://tests/v64_photo_notes.gd"
## Low-resolution presentation check for optional map photos and letters.
## SIMULATED INBOX: all note flags below are isolated UI fixtures.
## See v64_correspondence for actual three-process receipt progression.
func _visible() -> String:
	var words:=PackedStringArray()
	for n in s.ui.screen.find_children("*","Label",true,false):
		if n.is_visible_in_tree(): words.append(n.text)
	return "\n".join(words)

func _exercise(i:int,id:String) -> void:
	await super._exercise(i,id)
	if id!="task_b":return
	var jump:String=s.nav.Keys.caption("jump")
	var back:String=s.nav.Keys.caption("back")
	var crouch:String=s.nav.Keys.caption("crouch")
	var skill:String=s.nav.movement(id)
	_check(skill.contains(jump) and skill.contains(back) and skill.contains(crouch) and skill.contains("滑铲"),"bound glide controls "+str(i))
	var state: Array=s.marks.duplicate(true)
	var found: int=s.found_mail[i]
	var replied: int=s.thanked_mail[i]
	var told: int=s.told_mail[i]
	for j in 3:
		var person:String=s.Letters.RESIDENTS[j]
		var who:String=s.Letters.addressee(s,j)
		s.chart_pin(person,s.stage.anchors[person])
		await _step(6)
		_check(_visible().contains("等着送的信") and _card()==null,"inquiry not a goal "+who)
		s.told_mail[i]|=1<<j
		s.open_journal()
		await _step(5)
		_check(_visible().contains("线索已记") and not _visible().contains(s.Letters.REACTIONS[i][j]),"known clue no spoiler "+who)
		s.found_mail[i]|=1<<j
		s.open_journal()
		await _step(5)
		_check(_visible().contains("你带着") and _visible().contains(who) and _visible().contains(s.Letters.NAMES[i][j]),"in transit "+who)
		_check(s.nav.caption(person)=="交回执" and s.nav.caption(s.Letters.key(j))=="重读回执","two compass states")
		if j==0 and i==0: await _frame("pocket-entrusted",true)
		s.thanked_mail[i]|=1<<j
		s.open_journal()
		await _step(5)
		_check(_visible().contains(s.Letters.REACTIONS[i][j]) and not _visible().contains("你带着"),"local reply remembered "+who)
		_bounds("reply "+who)
	s.found_mail[i]=found
	s.thanked_mail[i]=replied
	s.told_mail[i]=told
	if i==2:
		s.chart_pin("station_cook",s.stage.anchors.station_cook)
		await _step(5)
		_check(_visible().contains("夜饭") and _card()==null,"incidental cook has no suggested main job")
	s.chart_pin(id,s.stage.anchors[id])
	await _step(5)
	_check(s.marks==state,"pinning a person never advances a job")
