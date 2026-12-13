extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "阀门台", "vault break", "pin", "撑过工具箱后保持疾跑，红板末端起跳。"],
	[45, "热井", "right break", "lens-", "靠右墙飞越，再冲过红板。红板不能停步。"],
	[90, "蒸汽孔", "skid climb", "step", "滑出隔热闸立刻接跳，按住 E 抓高台再攀上。"],
	[135, "回流弯", "rail weave", "jump", "沿细梁跑过，贴青色开口左右绕行。"],
	[180, "试压室", "shutter break jump", "speed", "绿灯直过，黄灯滑铲。冲过红板起跳，落地再跳。"],
	[225, "余热阀", "drop launch", "lens-", "直落翻滚。撑过矮箱，盯住黄线起跳。"],
	[270, "黑岩层", "left rise twin", "pin", "靠左墙跑，上坡后连续两跳。"],
	[225, "集气井", "break break", "step", "两处易坠板之间有稳定平台。保持疾跑，在每道黄线起跳。"],
	[180, "沸石道", "charge skid", "jump", "长沟先蓄力远跳，低闸后滑铲接跳。"],
	[135, "暖风塔", "climb break", "lens+", "攀到高处再加速。踏上红板后直冲到板尾再跳。"],
	[90, "测温台", "rail right launch", "speed", "沿梁靠右墙跑，过矮箱后接疾跑跳。"],
	[45, "减压槽", "weave shutter", "pin", "左、右、左绕过立板。闸门黄灯时滑铲。"],
	[45, "回流阀", "break left charge", "step", "快速冲过红板，贴左墙跑。在脚印处蓄力跳到阀台。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(18, SECTIONS)
