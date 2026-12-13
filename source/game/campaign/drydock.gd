extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "裁帆台", "jump right", "step", "疾跑跳过首道船槽，沿右墙继续跑。"],
	[0, "一号龙骨", "rail twin", "lens+", "看正窄梁再加速，两次起跳之间踩实小平台。"],
	[0, "扣缆槽", "drop skid", "jump", "下落翻滚后松开 Ctrl，滑过帆架立刻接跳。"],
	[90, "桅杆架", "climb vault right", "pin", "抓攀、撑跃、贴右墙疾跑跳，三个动作一气呵成。"],
	[180, "二号龙骨", "rail rail charge", "speed", "连续通过两道窄梁，再到脚印处蓄力。"],
	[180, "索眼", "launch left", "lens+", "撑过矮箱后起跳，靠左墙疾跑通过。"],
	[180, "缝纫台", "weave shutter", "jump", "看箭头左右绕过帆板，绿灯直行，黄灯滑铲。"],
	[90, "导轨", "break rise", "pin", "红板末端起跳，沿坡上行。"],
	[0, "三号龙骨", "twin rail skid", "step", "两连跳，过窄梁后滑过帆架，再接跳。"],
	[0, "绞盘", "vault right break", "speed", "撑过工具箱、靠右墙跑，再冲过红色踏板。"],
	[0, "帆布廊", "weave launch", "lens-", "左、右、左绕开迎风板，出弯后撑跃接跳。"],
	[90, "滑车槽", "left slide climb", "jump", "靠左墙跑，滑过低架，再按住 E 抓边上台。"],
	[180, "船尾梯", "break twin", "pin", "易坠板之后对准窄平台，连续两次疾跑跳。"],
	[180, "白帆", "skid charge right", "step", "滑铲接跳，蓄满 Q 越过长沟，贴右墙跑进帆顶。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(19, SECTIONS)
