extends SceneTree
const FONT=preload("res://assets/ui-font.otf")
const Keys=preload("res://game/keybindings.gd")
const Fixed=preload("res://game/openstory/market_loom.gd")
var total:=0
var missed:=0
var widest:=0.
var words:=""
func sample(shuttle)->void:
    var text:String=shuttle.caption("market_loom")
    var width:=FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
    total+=1
    if width>widest:
        widest=width
        words=text
    if width>412. or (not shuttle.active and ((shuttle.best[0]>0 and not text.contains("红先")) or (shuttle.best[1]>0 and not text.contains("青先")))):
        print("FAIL ",width," ",text)
        missed+=1
func _initialize()->void:
    var shuttle=Fixed.new()
    var stored:=Keys._primary.duplicate()
    for key in ["E","Shift","Ctrl","空格","→"]:
        Keys._primary["grab"]=key
        shuttle.active=false
        for choice in [[0,0],[60000,0],[0,53087],[60000,52009]]:
            for reason in ["","另有委托","离开西堤或已复位","潮时已过","请重试","已停止","已复位","递梭成功"]:
                shuttle.best=choice
                shuttle.finish_reason=reason
                sample(shuttle)
        shuttle.active=true
        shuttle.elapsed=56.256
        for mark in 4:
            shuttle.touched=mark
            sample(shuttle)
    Keys._primary=stored
    shuttle.free()
    print("MARKET_LOOM_FIT ",total-missed,"/",total," wide=",widest," ",words)
    quit(1 if missed>0 else 0)
