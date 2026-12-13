extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "山麓站", "rise rail", "jump", "从缓坡起步，过缆下的窄梁，跳过第一道山口。"],
	[45, "支索", "climb vault", "lens-", "抓攀高台后撑过矮箱，别松开前进。"],
	[90, "悬吊架", "left rise", "step", "贴左墙起跳，不必额外蹬墙。沿山坡向上。"],
	[90, "松林口", "launch rail", "speed", "撑跃矮箱，出手后在黄线起跳越沟，落地走窄梁。"],
	[135, "逆风口", "charge climb", "pin", "在脚印处站稳蓄力。抓上高台后再转弯。"],
	[90, "换乘台", "shutter rise twin", "lens+", "看灯过闸。上坡后对准中间的小平台，连跳两次。"],
	[45, "峭壁索", "right rail jump", "step", "贴右墙跑过长缝，沿梁接跳。"],
	[0, "雾线", "rise launch", "jump", "上坡后按住 E 撑跃。看黄线，出手后接跳。"],
	[315, "下行厢", "drop slide right", "speed", "直落翻滚，过闸后松开 Ctrl，靠右墙疾跑跳。"],
	[270, "张力轮", "climb twin", "lens-", "上高台后疾跑，两次起跳之间不要收速。"],
	[270, "缓冲塔", "skid rise left", "pin", "滑铲接跳。到坡顶后向左墙靠拢再跳。"],
	[315, "云岭站", "rail launch charge", "step", "沿细梁冲出，撑过箱子接跳。最后一个断口需蓄满 Q。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(15, SECTIONS)
