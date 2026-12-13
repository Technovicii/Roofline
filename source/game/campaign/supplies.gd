extends RefCounted
## Shared by map markers, radar, inventory and the chapter archive.
## The single-slot inventory only spends a charge on a successful use.
const ALL := ["speed", "jump", "step", "pin", "lens"]
const NAMES := {
	"speed":"疾速芯", "jump":"跃升芯", "step":"空踏芯",
	"pin":"回溯钉", "lens":"拾音镜"
}
const HUES := {
	"speed":Color("b5fa79"), "jump":Color("dfb4ff"), "step":Color("ffe77a"),
	"pin":Color("ff937a"), "lens":Color("64e7ff")
}
const USES := {
	"speed":"提速 8 秒", "jump":"跳高 8 秒", "step":"空中借力一次",
	"pin":"平地设一次回退点", "lens":"吸收 12 米内的回声"
}

static func name_of(kind:String) -> String:
	return NAMES.get(kind, "空")

static func tint(kind:String) -> Color:
	return HUES.get(kind, Color("b0c8c8"))
