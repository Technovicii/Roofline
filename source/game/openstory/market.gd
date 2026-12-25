extends RefCounted
## 铃市 / 镜川三岸. Survey is east, north, up; gameplay uses east, up, −north.
## Build artwork with assets/v63/market/source/market_model.py.
const Shuttle=preload("res://game/openstory/market_loom.gd")
const Ropeway=preload("res://game/openstory/market_ropeway.gd")
const Isles=preload("res://game/openstory/market_quays.gd")
const ART := "res://assets/v63/market/market.glb"
const Morning = preload("res://game/openstory/market_morning.gd")
const LoomMaterial=preload("res://game/openstory/market_silk.gdshader")
# Draw actual east/west canals, including the public aprons on the south.
const ATLAS_REGIONS := [
    ["water",-180,-139,180,-108,"北水巷"],["water",-180,110,180,131,"南水巷"],
    ["water",-128,-108,-111,110,""],["water",111,-108,128,110,""],
    ["park",-178,-105,-132,-23,"西岛花圃"],["court",130,-51,179,56,"东岛盐楼"],
    ["yard",-106,-101,0,106,"旧钟街"],["court",46,-95,105,-15,"东街染坊"],
    ["park",-170,138,-93,175,"听风坡"],["yard",-88,135,-18,176,"南岸"],
    ["roof",-70,75,-10,107,"南仓"],["roof",8,74,59,108,"叠纱街"],
    ["roof",73,25,105,89,"纸伞行"],["roof",8,-175,64,-142,"北岸书屋"],
    ["yard",111,51,115.6,59,"纸盐埠"],["roof",131,69,144.2,80,"晒盐行"],["roof",-106,8,-84,43,"汲水台"],["roof",0,138,154,175,"南窑"],
    ["roof",128,138,142,154,"瓷铃坊"],
    ["yard",-220,19,-180,58,"西岸丝栈"],["roof",-217,25,-202.20,50.70,""]
]
const PLACES := {
    "spawn": Vector3(-2.5,0,8),
    "coordinator": Vector3(1.66,0,2),
    "contact": Vector3(10,0,-5),
    "task_a": Vector3(80,14.5,-86),
    "task_b": Vector3(80,17.4,-161),
    "optional_npc": Vector3(-10,0,-5),
    "optional_a": Vector3(-93,14.95,39),
    "optional_b": Vector3(-148,11.75,-74),
    "optional_npc2": Vector3(11,0,12),
    "optional2_a": Vector3(96,14.65,81),
    "optional2_b": Vector3(-62,10.75,145),
    "local1": Vector3(-60,0,134),
    "local2": Vector3(76.5,0,-15),
    "lookout": Vector3(-146,24.74,146),
    "echo_0": Vector3(75.5,7.4,-40),
    "echo_1": Vector3(18,11.9,-155),
    "echo_2": Vector3(154,28.6,15),
    "visitor_0": Vector3(84,0,-15),
    "visitor_1": Vector3(50.4,0,-66),
    "market_line_0": Vector3(86.2,7.4,-38),
    "market_line_1": Vector3(85.9,8.15,-58.8),
    "market_line_2": Vector3(96.3,9.85,-71),
    "market_flight_0": Vector3(59,8.98,-81),
    "market_flight_1": Vector3(62.8,18.5,-103),
    "market_flight_2": Vector3(80,13.6,-146),
    "market_vista_0": Vector3(-172.235,9.5,-75.91),
    "market_vista_1": Vector3(29,11.1,171),
    "market_vista_2": Vector3(136.5,24.98,35),
    "exit": Vector3(0,0,48)
}
const LOTS := [
	["HighStreet", -68, 68, -68, 68, -2.7, 0, "ground"],
	["BellApproach", -6, 6, 17, 26, 0, 5.8, "copper"],
	["SouthArcadeL", -15, -6, 18, 22, 5.38, 5.8, "deck"],
	["SouthArcadeR", 6, 15, 18, 22, 5.38, 5.8, "deck"],
	["BelfryHouse", -9, 9, 29.5, 49, 0, 6, "rose"],
	["BellParapet", -6, 6, 35, 48, 6, 8.02, "lip"],
	["ClockCore", -3.5, 3.5, 41, 47, 8.02, 15, "clock"],
	["E_Mint", 15, 30.7, 15, 30.7, 0, 5.9, "teal"],
	["E_Ledger", 35, 49, 15, 29, 0, 6.2, "rose"],
	["E_Bath", 36, 47, 3, 10.8, 0, 5.9, "cream"],
	["E_Nook", 54, 64, 12, 27, 0, 4.95, "teal"],
	["E_Observatory", 17, 32, 34.7, 48, 0, 6.6, "ochre"],
	["E_Braids", 36, 49, 34, 48, 0, 6.4, "cream"],
	["E_Press", 53, 62, 32, 46, 0, 5.93, "rose"],
	["W_Loom", -28, -15, 15, 27, 0, 5.9, "cream"],
	["W_Garden", -47, -32, 15, 28, 0, 6.4, "teal"],
	["W_Bath", -48, -34, 0, 11, 0, 6, "ochre"],
	["W_Service", -43, -38, -12.55, 0, 5.40, 5.8, "deck"],
	["W_Water", -47, -34, -26, -12.55, 0, 5.65, "teal"],
	["W_Valve", -45, -36, -24, -17, 5.65, 7.35, "lip"],
	["W_Loggia", -62, -52, -24, -12, 0, 5.2, "cream"],
	["W_ForestHouse", -62, -52, 0, 16, 0, 5, "teal"],
	["W_Roastery", -30, -16, 31.4, 45, 0, 6, "rose"],
	["W_Dryer", -48, -36, 36, 48, 0, 6.8, "cream"],
	["W_Cistern", -62, -52, 32, 48, 0, 6.7, "ochre"],
	["WestBridge", -16, -9, 37, 40, 5.6, 6, "deck"],
	["SW_Chili", -27, -13, -23.8, -12, 0, 5.4, "rose"],
	["SW_Noodles", -26, -13, -42, -28, 0, 5.8, "ochre"],
	["SW_Loft", -49, -30, -46, -32, 0, 5.6, "teal"],
	["SW_Sun", -48, -31, -60, -50, 0, 5.35, "cream"],
	["SW_Cup", -27, -12, -57, -50, 0, 5.4, "teal"],
	["SE_Silk", 16, 29, -31, -15, 0, 5.95, "ochre"],
	["SE_Parasol", 34, 50, -30, -15, 0, 6.5, "teal"],
	["SE_Hook", 38, 46, -25, -18, 6.5, 8.4, "lip"],
	["SE_Theatre", 35, 49, -45, -34, 0, 6.4, "rose"],
	["SE_Reed", 15, 30, -45, -35, 0, 6.1, "teal"],
	["SE_Deck", 30, 35, -42, -38, 5.87, 6.25, "deck"],
	["SE_Sunhouse", 54, 64, -42, -21, 0, 6.3, "cream"],
	["S_Kiosk", -7, 7, -57, -52, 0, 4.45, "cream"],
	["N_Station", -9, 9, 54, 63, 0, 6.28, "teal"],
	["N_Provisions", 14, 32, 53, 61, 0, 6.2, "cream"],
	["N_Depot", -30, -14, 50, 62, 0, 6.44, "teal"],
	["N_Sun1", -29, -25, 53, 61, 6.44, 8.34, "stack"],
	["N_Sun2", -25, -22, 53, 61, 6.44, 10.24, "stack"],
	["N_Sun3", -22, -16, 53, 61, 6.44, 12.14, "stack"],
	["NE_Cooperage", 51, 62, 53, 62, 0, 5.92, "ochre"],
	["NE_Courtyard", 55, 62, 53, 62, 5.92, 7.71, "lip"],
	["NW_Chimes", -63, -53, 53, 63, 0, 5.88, "teal"],
	["SW_Ferry", -63, -57, -63, -49, 0, 2.38, "stack"],
	["SW_Pier", -57, -53, -63, -59, 0, 1.02, "stack"],
	["SE_Naval", 11, 22, -63, -51, 0, 5.84, "cream"],
	["SE_Trade", 26, 34, -62, -52, 0, 5.31, "teal"],
	["SE_Scales", 26, 31, -58, -54, 5.31, 6.34, "stack"],
	["SouthShadeW", -13, -2.3, -22, -18, 4.92, 5.32, "deck"],
	["SouthShadeE", 2.3, 16, -22, -18, 5.35, 5.75, "deck"],
	["SouthDock", 26, 29, -52, -45, 5.67, 6.08, "deck"],
	["SouthHubBar", 11.2, 11.88, -22, -18, 5.75, 6.65, "vault"],
	["NE_Hop", 53, 61, 6, 12, 0, 2.98, "stack"],
	["NE_Hop2", 53, 61, 2, 6, 0, 1.1, "stack"],
	["NW_Hop", -60, -54, 28, 32, 0, 4.74, "stack"],
	["NW_Hop2", -60, -54, 24, 28, 0, 2.8, "stack"],
	["NW_Hop3", -60, -54, 20, 24, 0, 0.96, "stack"],
	["SW_Hop", -50, -48, -58, -52, 0, 3.36, "stack"],
	["SW_Hop2", -53, -50, -58, -52, 0, 1.36, "stack"],
	["SE_Hop", 54, 62, -46, -42, 0, 4.34, "stack"],
	["SE_Hop2", 54, 62, -49, -46, 0, 2.38, "stack"],
	["SE_Hop3", 54, 62, -52, -49, 0, 0.91, "stack"],
	["LinkW", -34, -27, -16, -13, 5, 5.4, "deck"],
	["N_Courier", -28, -23, 31.4, 32.15, 6, 6.89, "vault"],
	["E_Bar", 36, 37, 36, 43.5, 6.4, 7.29, "vault"],
	["E_GateL", 39, 39.4, 43.9, 44.9, 6.4, 9.16, "gate"],
	["E_GateR", 46, 46.4, 43.9, 44.9, 6.4, 9.16, "gate"],
	["E_Gate", 39.4, 46, 43.9, 44.9, 7.6, 9.16, "gate"],
	["SW_Vault", -36, -32, -36, -35.3, 5.6, 6.47, "vault"],
	["WestPoolRack", -62, -54, -3, 0, 0, 3.15, "stack"],
	["ShopWest", -16.8, -12.2, 1.4, 8.6, 0, 3.9, "stall"],
	["ShopEast", 12.2, 16.8, 1.4, 8.6, 0, 3.9, "stall"],
	["ShopUmbrella", 13.2, 17.8, -13.5, -7.5, 0, 3.9, "stall"],
	["ShopTea", -16.8, -12.2, -9.6, -3.4, 0, 3.9, "stall"]
]

# East, north, top Y, same for the other end, clear width. All of these
# slopes work either way. A lost jump returns to a street, not a kill volume.
const SLOPES := [
	[0, 6, 0, 0, 17, 5.8, 5.2],
	[22, 4, 0, 22, 15, 5.9, 4.1],
	[41, -9, 0, 41, 3, 5.9, 4.5],
	[42, 60, 0, 42, 48, 6.4, 4.2],
	[-22, 4, 0, -22, 15, 5.9, 4.1],
	[-35.8, -9, 0, -35.8, 0, 6, 3.5],
	[-20, 0, 0, -20, -12, 5.4, 4.7],
	[-57, -8, 0, -57, -3, 3.15, 3.5],
	[-42, 60, 0, -42, 48, 6.8, 4.3],
	[23, -3, 0, 23, -15, 5.95, 4.6],
	[42, -58, 0, 42, -45, 6.4, 4.4],
	[0, -65, 0, 0, -57, 4.45, 4.1],
	[-20, -67, 0, -20, -57, 5.4, 4.8]
]

func guidebook() -> Dictionary:
    return {
        "market_vista_0":{
            "landmark":"西堤晨渡","approach":"从果园西坡登高，向北跳过两道巷子。",
            "retry":"过了温室，可从西侧屋檐跳下。",
            "via":Vector3(-166,0,-25),"via_name":"果园西坡","skill":"jump"},
        "market_vista_1":{
            "landmark":"南窑天际","approach":"从南桥尽头上坡，朝东跳到绿檐，再攀上红屋。",
            "retry":"先退到坡顶西侧的屋面，留足助跑距离。",
            "via":Vector3(0,0,142),"via_name":"南桥窑坡","skill":"climb"},
        "market_vista_2":{
            "landmark":"盐楼天井","approach":"沿盐窑坡上房，向西再绕南侧的高楼跳攀。",
            "retry":"从高灯台向西飞，落在西南的青檐上。",
            "via":Vector3(171,0,-27),"via_name":"盐窑坡","skill":"climb"},
        "task_a":{
            "landmark":"红檐茶楼账房","approach":"沿蓝布找染布廊，滑过半帘，再跃起抓青边。",
            "retry":"掉进巷子可攀西边的木箱，从侧面再上屋顶。",
            "via":Vector3(80,0,-17),"via_name":"染布廊南坡","skill":"climb"},
        "task_b":{
            "landmark":"北岸金钟塔","approach":"向左攀上双旗台，朝右前方的金钟斜飞。",
            "retry":"过花桥，在左侧风井站定长按跳跃借风，贴檐抓攀。",
            "via":Vector3(71,20,-108),"via_name":"双旗起飞台","skill":"glide"},
        "optional_a":{
            "landmark":"西南青铜水塔","approach":"从蓝棚上屋面，跨过水巷，抓住水塔的矮墙。",
            "retry":"东边还有一排错层的平台，能接上水塔。",
            "via":Vector3(-93,0,-4),"via_name":"水塔北坡","skill":"climb"},
        "optional_b":{
            "landmark":"西岛玻璃温室","approach":"水塔往北偏西，沿着花架木坡上房，翻过花圃朝西飞。",
            "retry":"落到岛上，可沿西边果园的木坡重返屋顶。",
            "via":Vector3(-102,0,-.65),"via_name":"花架木坡","launch":Vector3(-104,16.12,-74),"skill":"glide"},
        "optional2_a":{
            "landmark":"东南晾伞台","approach":"从陶家伞铺南侧窄巷往东。认准红伞木坡，翻杆跳攀。",
            "retry":"伞行西侧的竹器铺也能登高。",
            "via":Vector3(96,0,10),"via_name":"纸伞行北坡","skill":"vault"},
        "optional2_b":{
            "landmark":"南岸面馆","approach":"往西找南仓屋坡，上房后朝西跳攀，在双旗台向南飞。",
            "retry":"落到南岸也能从面馆东侧上木坡，西跳再北跳。",
            "via":Vector3(-12,0,62),"via_name":"南仓屋坡","launch":Vector3(-62,15.86,104),"skill":"glide"},
        "lookout":{
            "landmark":"听风台","approach":"从西南的长坡起步，沿风筝架逐层跳攀。",
            "retry":"西侧风井站定展翼，升到顶向南抓住双纸鸢木架。",
            "via":Vector3(-100,0,170),"via_name":"风筝街","skill":"climb"},
        "echo_0":{
            "landmark":"染布廊","approach":"沿木坡上到屋顶，看看西边的靛蓝布匹。",
            "retry":"认准长长的蓝幡，沿南侧的木坡上去。",
            "via":Vector3(80,0,-17),"via_name":"郭会计旁","skill":"walk"},
        "echo_1":{
            "landmark":"玻璃水车房","approach":"从北岸木坡上房，东跳到书屋，再朝南攀上水车房。",
            "retry":"东侧是另一处风井，也能借风靠近。",
            "via":Vector3(-3,0,-147),"via_name":"水车房西坡","skill":"jump"},
        "echo_2":{
            "landmark":"东岛高灯台","approach":"从东岛北侧上房，沿高台折返跳攀。",
            "retry":"从矮井斜穿两墙，快到高井时松开前进、按住减速，升高再飞向海边。",
            "via":Vector3(171,0,-27),"via_name":"盐窑坡","skill":"climb",
            "alternate":{"via":Vector3(134.72,0.,66.51),"via_name":"晒盐行北门",
                "approach":"从北门攀上柜台。向东出货窗，连续两次左转抓檐，跳上东边盐床。",
                "retry":"朝北跳到风井，站定展翼。升到顶向前抓接风台，失手从架下回去。","skill":"climb"}}
    }

# Nominal "stone" rows select the atelier's custom Blender pass.
# Only the actual board decks sound like wood. Leave furnace bricks alone.
const PORCELAIN_WOOD := [
    "CeramicWest","CeramicNorth","CeramicSouth",
    "SpinningLoft","ThrowingSeat","CeramicWestStep","KilnRise",
    "FireHood","FireHoodCrest","ChimeDeck","RainEave","WingEave"
]
func _lots(w: Node3D,lots: Array,rendered: bool) -> void:
    var fallback := {"ground":"#b7aa93","copper":"#8a6761","rose":"#bb7858","cream":"#decaab","teal":"#4a8580","ochre":"#ba975d","lip":"#e69837","deck":"#c49e66","clock":"#34585c","stack":"#ac855d","vault":"#c88045","gate":"#275465","stall":"#934f3c","brick":"#bf6644","ink":"#295661","indigo":"#2a6185","hall":"#976048","court":"#debb82","lacquer":"#af4228","rail":"#efc77a","dock":"#c56143"}
    for row in lots:
        var dims:=Vector3(row[2]-row[1],row[6]-row[5],row[4]-row[3])
        var pos:=Vector3((row[2]+row[1])*.5,(row[6]+row[5])*.5,-(row[4]+row[3])*.5)
        if rendered:
            var body:CollisionShape3D=w.collider(pos,dims)
            if row[7] in ["deck","dock","hall","low","boat","slip","freight"] or (row[7]=="stone" and row[0] in PORCELAIN_WOOD):
                body.set_meta("v64_footstep",3)
            if dims.x>1.35 and dims.z>1.35:
                w.atlas.append({"a":Vector2(row[1],-row[4]),"b":Vector2(row[2],-row[3]),"level":float(row[6])})
        else:
            w.block(pos,dims,Color(fallback.get(row[7],"#946e53")))

func _slopes(w: Node3D,rows: Array,rendered: bool) -> void:
    for row in rows:
        var a:=Vector3(row[0],row[2],-row[1])
        var b:=Vector3(row[3],row[5],-row[4])
        if rendered:
            var r:Dictionary=w._ramp_data(a,b,row[6],.25)
            w.collider(r.center,r.size,r.basis).set_meta("v64_footstep",3)
            if w.has_method("_surface_mark"):w._surface_mark(a,b,row[6],"rise")
        else:w.ramp(a,b,row[6],Color("#cd9d6b"))

class Silks extends Node:
    var morning:=Morning.new()
    var fabric: ShaderMaterial
    var laundry: Dictionary={}
    var director: Node
    var reduced:=false
    var activity: Array[Dictionary]=[]
    var phase:=0.
    var clock:=0.
    var wheel_phase:=0.
    var wheels:Array[Node3D]=[]
    var irrigation:Node3D
    var mirror:Node3D
    var guo_star:Node3D
    var chen_bun:Node3D
    var glint:Node3D
    var answer_age:=-1.
    func setup(w:Node3D,art:Node3D) -> void:
        name="BellMarketLoom"
        w.add_child(self)
        morning.name="PorcelainMorning"
        w.add_child(morning)
        fabric=ShaderMaterial.new()
        fabric.shader=LoomMaterial
        for piece in art.find_children("*","MeshInstance3D",true,false):
            if not piece.mesh: continue
            if piece.name.begins_with("Rotor_"):wheels.append(piece)
            if piece.name=="Lit_1_OrchardWheel":irrigation=piece
            if piece.name=="Lit_2_Lid":mirror=piece
            if piece.name=="ChenThirdBun":
                chen_bun=piece
                chen_bun.hide()
            if piece.name=="GuoHomeStar":
                guo_star=piece
                guo_star.hide()
            if piece.name=="ReplyHalo":
                glint=piece
                glint.hide()
            if piece.name.begins_with("Tide_") and piece.name!="Tide_Crank":piece.hide()
            if piece.name.begins_with("Laundry_"):
                laundry[int(piece.name.get_slice("_",1))]=piece
                piece.hide()
            if piece.name.begins_with("LoomSpin_") or piece.name.begins_with("LoomDip_"):
                activity.append({"part":piece,"offset":piece.position,"dip":piece.name.begins_with("LoomDip_"),"east":piece.name.begins_with("LoomSpin_EW")})
            for index in piece.mesh.get_surface_count():
                var slot:Material=piece.mesh.surface_get_material(index)
                if slot and slot.resource_name.begins_with("LoomSilk"):
                    piece.set_surface_override_material(index,fabric)
                    piece.extra_cull_margin=.34
                elif slot:morning.dress(piece,index,slot)
        w.set_meta("market_laundry",apply)
        director=w.get_parent()
        set_process(is_instance_valid(director) and director.has_method("reduce_motion"))
        if is_processing():
            morning.hang()
            process_mode=Node.PROCESS_MODE_ALWAYS
            _process(2.)
    func apply(bits:int) -> void:
        for k in laundry:laundry[k].visible=(bits&(1<<int(k)))!=0
    func _answer(delta:float)->void:
        if glint==null or mirror==null:return
        if not mirror.visible or reduced:
            glint.hide()
            mirror.rotation.x=0.
            answer_age=2.5 if reduced and mirror.visible else -1.
            return
        if answer_age>=2.5 or director.flow!="play" or get_tree().paused:return
        if answer_age<0.:
            var courier:Node3D=director.get("p")
            if not is_instance_valid(courier) or courier.global_position.distance_squared_to(Vector3(-62,10.75,145))>32.:return
            answer_age=0.
        # Two small, soft reflections after the dialogue, never a screen flash.
        answer_age+=delta
        var span:=minf(absf(answer_age-.59),absf(answer_age-1.72))
        var aperture:=1.-smoothstep(.039,.396,span)
        glint.visible=aperture>.001
        glint.scale=Vector3.ONE*maxf(.001,aperture)
        mirror.rotation.x=-.233*aperture
    func _process(delta:float) -> void:
        clock-=delta
        if clock<=0.:
            clock=.36
            var next:bool=director.reduce_motion()
            # Last star in the island register follows Guo's reply, not
            # mere collection of the letter or the unrelated relief count.
            if "thanked_mail" in director:
                var receipts:=int(director.thanked_mail[0])
                if is_instance_valid(guo_star):guo_star.visible=bool(receipts&4)
                if is_instance_valid(chen_bun):chen_bun.visible=bool(receipts&1)
            var game:Node=director.get("game")
            if is_instance_valid(game):
                var economy:=bool(game.get("_graphics_economy"))
                next=next or economy
                morning.set_low_spec(economy)
            if reduced!=next:
                reduced=next
                fabric.set_shader_parameter("motion",not reduced)
        _answer(delta)
        if reduced or get_tree().paused:return
        wheel_phase=fmod(wheel_phase+delta*TAU/9.,TAU)
        if is_instance_valid(irrigation) and irrigation.visible:irrigation.rotation.x=-wheel_phase*2.
        for wheel in wheels:wheel.rotation.z=wheel_phase
        phase=fmod(phase+delta*1.92,TAU)
        for item in activity:
            var part:Node3D=item.part
            if item.dip:part.position=item.offset+Vector3.UP*(.057*sin(phase*2.))
            elif item.east:part.rotation.x=phase
            else:part.rotation.z=-phase

func build(w:Node3D) -> void:
    # Keep the desk, receiver, valves and delivery models beside the standing spot,
    # not directly on the player's boots. The actual handoff stays at the anchor.
    w.set_meta("v64_device_offsets",{
        "task_a":Vector3(1.269,0,-1.286),"task_b":Vector3(1.147,0,-1.429),
        "optional_a":Vector3(1.251,0,1.147),"optional_b":Vector3(-1.271,0,-.997),
        "optional2_a":Vector3(1.247,0,1.049),"optional2_b":Vector3(1.377,0,.871)})
    w.bounds=Vector2(182.,182.)
    w.fall_y=-6.
    w.spawn_heading=Vector3(.385,0,-1).normalized()
    w.view_heading=Vector3(.787981,.008727,-.615638).normalized()
    var art:Node3D=w.prop(ART,Vector3.ZERO)
    var modeled:=art.get_child_count()>0
    var quays:=modeled and art.find_child("MirrorQuay*",true,false)!=null
    _lots(w,LOTS,modeled)
    _lots(w,Isles.LOTS,quays)
    _slopes(w,SLOPES,modeled)
    _slopes(w,Isles.RAMPS,quays)
    for id in PLACES:w.anchor(id,PLACES[id])
    w.set_meta("v64_viewpoints",{
        "market_vista_0":["西堤晨渡","早船带走一船花，又给铃市捎来一船新米。",Vector3(-1.,-.246,.566)],
        "market_vista_1":["南窑天际","从窑顶朝西看，听风台的纸鸢比钟楼还高。",Vector3(-1.,-.031,-.127)],
        "market_vista_2":["盐楼天井","数一数，这片屋顶要绕几道弯才能回到染布廊？",Vector3(-1.,-.23,-.615)]
    })
    if modeled:
        Silks.new().setup(w,art)
        Shuttle.new().install(w,art)
        for node in art.find_children("*","Node3D",true,false):
            var key:=str(node.name)
            if key.begins_with("COL_"):w.collider(node.position,node.scale.abs(),node.basis.orthonormalized())
            elif key.begins_with("Lit_"):w.outcome(int(key.substr(4,1)),node)
            elif key.begins_with("Horizon"):node.hide()
    for row in Isles.LIFTS:
        var air:=Node3D.new()
        air.name="MarketThermal"
        air.position=Vector3(row[0],row[2],-row[1])
        air.set_meta("radius",float(row[3]))
        air.set_meta("height",float(row[4]))
        air.set_meta("rise",float(row[5]))
        w.add_child(air)
        air.add_to_group(&"v64_lift")
    w.repair_bridge(0,Vector3(84.75,13.6,-146),Vector3(90,9.85,-146),3.,Color("#a76550"))
    w.repair_bridge(1,Vector3(-155,11.75,-74),Vector3(-160,9.5,-74),3.,Color("#4c9485"))
    w.repair_bridge(2,Vector3(-62,10.75,153),Vector3(-62,9.85,158),3.1,Color("#ba6250"))
    w.repair_bridge(0,Vector3(9,6,-40),Vector3(17,6.6,-40),3.0,Color("#b77d5c"))
    w.repair_bridge(1,Vector3(-42,6.4,-28),Vector3(-42,6.8,-36),3.0,Color("#4c9485"))
    w.repair_bridge(2,Vector3(-18,5.8,42),Vector3(-18,5.4,50),3.1,Color("#ba6250"))
    Ropeway.new().install(w)
    w.water(Vector3(0,-4,0),Vector2(670,670))
    if modeled: preload("res://game/openstory/v7_market.gd").install(w, art)
    if modeled: preload("res://game/openstory/cinema_market_street_c.gd").install(w, art)
    if modeled: preload("res://game/openstory/cinema_market_d.gd").install(w)
    preload("res://game/openstory/cinema_silk_court.gd").install(w)
