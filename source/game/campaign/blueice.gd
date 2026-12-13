extends RefCounted
const Kit := preload("res://game/campaign/post_kit.gd")

# Bearing clockwise from north, checkpoint, elements in order, pickup, hint.
# A trailing +/- locates an optional archive landing to the right / left.
const SECTIONS := [
	[0, "观冰台", "twin slide", "step", "对齐两次起跳，过闸时采取低姿。"],
	[315, "冰脊", "rail jump left", "lens-", "过细梁，疾跑跳，紧贴左侧冰墙疾跑起跳。"],
	[270, "蓝洞", "skid shutter", "pin", "出闸立刻跳，过第二道闸时再滑铲一次。"],
	[225, "横断层", "drop twin", "jump", "直线落下，翻滚后保持疾跑再连跳两次。"],
	[270, "冰隙", "right left rail", "speed", "第一面靠右，落稳后再对准左面，沿窄梁跑。"],
	[315, "冰舌", "break charge", "lens+", "红板末端起跳。后面的宽缝要在稳定地面上蓄力。"],
	[0, "补给所", "weave launch", "step", "左右穿过冰壁，出弯后撑过箱子起跳。"],
	[45, "回压带", "climb rise right", "pin", "抓边上行，跑上斜坡后沿右墙疾跑跳。"],
	[90, "冰川口", "twin break", "speed", "两次疾跑跳，落稳后冲上红板，在边缘起跳。"],
	[135, "融水沟", "slide skid vault", "jump", "第一闸滑出后先松开。第二闸滑出后跳，再撑越矮箱。"],
	[90, "旧营地", "left rail charge", "lens-", "贴左墙通过，过梁后在脚印处蓄力。"],
	[45, "冰湖", "break break", "pin", "连过两块红板。每次落地后把镜头对准下一条黄线。"],
	[0, "桅灯", "right climb launch", "step", "右墙跑到高台下，抓攀上台，撑跃接跳。"],
	[315, "课桌", "twin skid left", "jump", "两次起跳，滑过低梁接跳，最后贴左墙冲刺跳。"],
]

static func build(stage:Node3D) -> Dictionary:
	return Kit.new(stage).course(20, SECTIONS)
