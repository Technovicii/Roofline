extends RefCounted
## All five runs are unlocked and independent of story saves. The letters are
## client identities, not checkpoints. A legal plan may start at any sender.
const BOOK := [
	{"id":"loop", "name":"北环早报", "zone":"中央街区", "code":"AM  /  06:30", "secs":53, "quota":2,
	 "tip":"先取 A，直走过桥时捎上 B。两件同背，每件多赚 30 分。",
	 "cargo":[
		["晨报","信件",0,1,0,-1,180],
		["车票","信件",0,0,2,-1,220],
		["底片","信件",2,-2,0,-2,220]]},
	{"id":"docks", "name":"海风冷链", "zone":"东港船坞", "code":"AM  /  09:20", "secs":72, "quota":3,
	 "tip":"冷链从取件才计时。先送近的，赶在冷藏失效前多赚 100 分。",
	 "cargo":[
		["冰盒","冷链",6,4,7,1,220,15],
		["船单","信件",6,2,9,2,210],
		["海藻","冷链",9,1,9,-2,200,11],
		["鱼苗","冷链",8,-1,6,0,220,12]]},
	{"id":"orchid", "name":"玻璃花房", "zone":"西山花园", "code":"PM  /  01:40", "secs":82, "quota":3,
	 "tip":"易碎件有两格保护，每格值 60 分。落地前翻滚能保住它。",
	 "cargo":[
		["花瓶","易碎",-4,1,-8,1,220],
		["种子","信件",-6,0,-9,-1,240],
		["灯罩","易碎",-7,-3,-5,-2,200],
		["兰花","冷链",-6,-2,-4,-1,230,12]]},
	{"id":"summit", "name":"高地检修", "zone":"北岸高地", "code":"PM  /  05:50", "secs":94, "quota":3,
	 "tip":"重件一次占满背包。可先送工具，也可空手去接两张小单。",
	 "cargo":[
		["工具","重件",-4,-6,-2,-9,420],
		["线路图","信件",-3,-7,1,-7,220],
		["镜片","易碎",-2,-8,0,-6,230],
		["电机","重件",1,-8,3,-6,400],
		["胶片","冷链",3,-7,2,-9,230,12]]},
	{"id":"sleeper", "name":"末班列车", "zone":"南站新城", "code":"PM  /  11:45", "secs":110, "quota":4,
	 "tip":"最后一班车。两件一起背，接连送达；时间不够就先结算。",
	 "cargo":[
		["样片","易碎",0,9,-2,7,230],
		["晚餐","冷链",-1,8,-4,8,230,11],
		["行李","重件",-4,7,-2,5,410],
		["车灯","易碎",-1,5,2,7,270],
		["信封","信件",1,7,4,8,230],
		["点心","冷链",3,8,3,5,240,10]]}
]
const LETTERS := ["A","B","C","D","E","F"]
const LOAD := 2
const DAY_TINTS := [Color("ffbe75"),Color("79d9fc"),Color("aedfa5"),Color("e6b4fe"),Color("ff9979")]

static func plans(city: Node) -> Array:
	var built := []
	for n in BOOK.size():
		var contract: Dictionary = BOOK[n].duplicate(true)
		contract.tint = DAY_TINTS[n]
		contract.number = n
		var orders := []
		for i in contract.cargo.size():
			var entry: Array = contract.cargo[i]
			var a: Vector3 = city.roof_point(entry[2],entry[3])
			var b: Vector3 = city.roof_point(entry[4],entry[5])
			orders.append({"name":entry[0], "kind":entry[1], "tag":LETTERS[i],
				"src":a, "dst":b,"size":2 if entry[1]=="重件" else 1,
				"base":entry[6], "expiry":float(entry[7]) if entry.size()>7 else 0.0})
		contract.cargo = orders
		built.append(contract)
	return built
