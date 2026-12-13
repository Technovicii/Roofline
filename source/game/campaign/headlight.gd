extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "潮尺", "vault jump", "step", "靠近矮箱按住 E 撑跃，再在黄线处疾跑跳。"],
	[0, "防浪堤", "rail slide jump", "lens+", "对正细梁，过闸后松开 Ctrl，恢复疾跑再跳。"],
	[45, "灯油栈", "rise right", "pin", "转向右前方上坡，贴着右墙疾跑起跳，保持向前。"],
	[90, "浅滩", "drop vault jump", "speed", "径直跑下落差，落地翻滚。过箱再跳。"],
	[90, "分潮台", "twin rail", "jump", "越过两处断口。中间的短岛只容几步助跑。"],
	[135, "红白航标", "climb skid", "lens-", "按住 E 抓边，空格攀上。滑过闸门后立刻跳过缺口。"],
	[180, "东堤", "jump slide vault", "step", "过断口后滑铲，再撑跃矮箱。"],
	[180, "配光室", "shutter left", "pin", "绿灯可直行，黄灯滑铲。第二段贴左墙疾跑起跳。"],
	[135, "对标梁", "rail twin", "speed", "对正中线，落在短岛后看准第二道黄线。"],
	[90, "海蚀洞", "skid jump", "lens+", "贴地滑出洞口，松开 Ctrl 接空格。后面还有一道断口。"],
	[45, "迎风台", "rise left vault", "step", "上坡后靠左墙飞越海沟，落稳再撑跃。"],
	[0, "引航灯", "slide charge", "pin", "穿过低闸。在脚印处站稳，按住 Q 蓄满松开。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(13, SECTIONS)
