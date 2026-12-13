extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "邮袋站", "rise vault twin", "pin", "上坡后撑过箱子，向短岛连续起跳。"],
	[45, "初升台", "left climb", "lens-", "靠左墙疾跑跳，再抓住高台攀上。"],
	[90, "风标", "launch rail right", "step", "撑跃接跳，走细梁，靠右墙跑。"],
	[135, "捆扎室", "weave skid", "jump", "绕开三架网箱，过低闸松开 Ctrl 接空格。"],
	[180, "配重台", "charge shutter rise", "speed", "蓄满 Q 飞跃，过活动闸后上坡。"],
	[180, "开舱口", "break left", "lens+", "红板末端起跳。落地贴左墙继续跑。"],
	[135, "气囊廊", "twin launch", "step", "两次跳过吊舱，撑过矮箱在黄线起跳。"],
	[90, "南吊点", "climb right rail", "pin", "抓攀高台，靠右墙跑，再过窄梁。"],
	[45, "系泊架", "skid break", "speed", "低闸之后连跳，冲过易坠板再跳。"],
	[0, "风向塔", "rise left charge", "jump", "上坡，贴左墙跑，在脚印处站定后蓄力远跳。"],
	[0, "候机厅", "weave twin", "lens+", "从隔断之间左右穿过，对准小平台连续起跳。"],
	[45, "甲板口", "shutter skid right", "step", "低姿过活动门，过低闸接跳，贴右墙飞越。"],
	[90, "栈桥", "rail break launch", "pin", "窄梁后疾跑穿过红板，越过矮箱再接一次跳跃。"],
	[135, "飞邮艇", "left twin charge", "step", "靠左墙跑，小岛两连跳。最后蓄满 Q 跳上邮艇。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(21, SECTIONS)
