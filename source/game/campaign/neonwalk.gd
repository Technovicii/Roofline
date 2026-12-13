extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "走字屏", "weave jump", "speed", "沿箭头绕三块立屏，再直线加速跳过天井。"],
	[90, "配电间", "slide left rail", "lens+", "滑过低梁，靠左墙跑过灯带，窄道尽头右转。"],
	[180, "灯箱巷", "launch shutter", "step", "撑过矮箱冲刺跳。看灯通过广告牌下的活动门。"],
	[180, "冷光梯", "rise right vault", "pin", "沿坡上行，贴右墙跑，撑过配电箱。"],
	[90, "交错廊", "weave skid", "jump", "左、右、左绕开立屏。滑过门廊后起跳。"],
	[0, "午夜招牌", "left right", "lens-", "第一段靠左，第二段靠右，落地后再变向。"],
	[0, "绘字台", "jump climb rail", "speed", "断口后抓边攀上，沿中线前进。"],
	[45, "跳帧", "twin twin", "step", "两段短岛，一共四跳。不要在刚落地时抢跳。"],
	[90, "引线桥", "shutter launch", "pin", "过机械闸，撑跃后接一次疾跑跳。"],
	[135, "钟面背街", "right drop slide", "speed", "右墙跑，下落翻滚，过低闸。"],
	[180, "彩窗", "weave left", "lens+", "顺着箭头绕开三个立屏，最后靠左墙跑。"],
	[135, "冷却塔", "skid vault jump", "step", "滑出灯箱后跳，撑过矮箱再跳。"],
	[90, "字模间", "charge right skid", "pin", "在脚印处蓄满 Q。贴右墙飞越，滑过终点前的闸后接跳。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(16, SECTIONS)
