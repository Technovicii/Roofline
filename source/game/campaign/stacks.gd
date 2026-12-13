extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "借阅台", "slide drop rail", "pin", "滑过闸后直线下落。快落地时按 Ctrl，沿细梁走。"],
	[0, "文献区", "weave vault", "lens-", "左右穿行书架，矮匣前按住 E。"],
	[90, "藏书廊", "drop jump", "step", "走下落差接翻滚，再冲刺起跳。不要跳下第一段。"],
	[90, "装订室", "shutter skid", "jump", "低姿过闸。下一道低梁之后立刻接跳。"],
	[180, "目录架", "left drop rail", "speed", "左墙跑，向前下落翻滚，窄梁尽头左转。"],
	[90, "纸库", "twin vault", "lens-", "小平台两连跳，过箱后向左。"],
	[0, "回风井", "drop weave", "pin", "直跑下落，翻滚后左、右、左绕开隔板。"],
	[0, "报纸架", "launch right", "step", "矮箱后看清起跳线，跳过井口再靠右墙跑。"],
	[90, "印刷间", "drop shutter jump", "speed", "下落时按 Ctrl。落地松开，黄灯时再次滑铲，再接跳。"],
	[180, "封存柜", "skid rail", "lens+", "出闸立刻接跳，稳住方向再过梁。"],
	[180, "索引盘", "weave drop", "jump", "左右绕过隔板，出弯后径直下落翻滚。"],
	[225, "密档室", "left charge", "pin", "靠左墙跳过第一道断口，再在脚印处蓄力远跳。"],
	[270, "阅览灯", "slide climb launch", "step", "滑铲后抓攀书台，撑跃矮箱接跳到灯下。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(17, SECTIONS)
