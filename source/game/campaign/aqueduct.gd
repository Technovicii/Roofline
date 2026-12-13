extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "水准仪", "shutter rail", "speed", "绿灯直过，黄灯滑铲。走窄梁时别急着调整方向。"],
	[90, "一号溢洪口", "jump drop slide", "lens-", "过断口后跑下落差，翻滚后松开再滑铲。"],
	[90, "沉砂池", "weave vault", "pin", "按青色箭头从左、右、左三个缺口绕过隔水墙。"],
	[45, "倒虹吸", "rise left jump", "step", "上坡后沿左墙疾跑起跳，落地再跳。"],
	[0, "渠首", "skid shutter", "speed", "滑过闸后跳过缺口。下一道闸可看灯通过。"],
	[315, "分水岭", "twin climb", "lens+", "两连跳后按住 E 抓边，用空格接上攀爬。"],
	[270, "节流板", "shutter skid", "jump", "先看门灯，第二道闸出口有断口，松开滑铲接跳。"],
	[270, "旧堰桥", "right rail vault", "step", "靠右墙越过水道。过窄梁，按住 E 撑跃。"],
	[315, "检修梯", "weave rise", "pin", "看准墙边的青色开口，左、右、左绕行后上坡。"],
	[0, "二号溢洪口", "drop shutter jump", "lens+", "下落时按 Ctrl，翻滚结束后再过闸，最后疾跑跳。"],
	[45, "浮钟", "charge twin", "jump", "脚印处蓄力远跳。后面是两处连续短跳。"],
	[90, "滤水池", "slide skid left", "step", "过第一闸先松开 Ctrl。滑出第二闸接跳，再贴左墙跑。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(14, SECTIONS)
