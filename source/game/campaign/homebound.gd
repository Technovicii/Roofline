extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "晨市", "vault skid", "step", "撑跃过箱，滑出低门后接跳。"],
	[45, "邮差巷", "weave rise left", "lens-", "左右穿行，冲上坡道后靠左墙跑。"],
	[90, "天桥", "twin right", "jump", "落上小岛再跳，贴右墙冲过长沟。"],
	[135, "旧校舍", "climb launch", "pin", "攀上窗台，收正方向。撑过矮箱接疾跑跳。"],
	[180, "屋脊", "rail break skid", "speed", "细梁后冲过红板。滑过低闸后跳向下一座屋顶。"],
	[225, "长桌街", "drop weave", "lens+", "径直下落翻滚，再从立屏之间左右穿过。"],
	[180, "电车站", "shutter left twin", "step", "过活动闸，紧贴左墙跑，在短岛上连续起跳。"],
	[135, "旧戏院", "charge climb", "pin", "脚印处蓄满 Q。过长沟后按住 E 抓边攀上。"],
	[90, "花市", "weave launch jump", "speed", "左右绕开立架，撑跃后起跳，落地再跳。"],
	[45, "街心桥", "break break", "step", "两块易坠板一前一后，保持节奏，跳两次。"],
	[0, "纸灯廊", "right slide left", "lens-", "贴右墙跑。滑过闸门后松开 Ctrl，靠左墙起跳。"],
	[0, "屋顶花园", "rise twin skid", "jump", "上坡，小岛两连跳，再滑过低门接跳。"],
	[0, "钟声", "rail charge", "pin", "走窄梁，把脚停在脚印处，按住 Q 蓄满再松开。"],
	[315, "归家路", "launch break right", "speed", "撑跃接跳，红板末端起跳，贴右墙跨过最后一条街。"],
	[270, "靠窗座", "skid twin charge", "step", "滑铲接跳，连续跳过两道缺口，蓄力飞向终点。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(22, SECTIONS)
