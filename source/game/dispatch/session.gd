extends RefCounted
## A pure rule model. The session owns a fresh copy of each manifest so a
## retry cannot inherit cargo, a hidden timer or the preceding run's payouts.
const Catalog = preload("res://game/dispatch/catalog.gd")
const WAIT := 0
const LOAD := 1
const SENT := 2
const WINDOW := 12.0
const RECOVER_COST := 3.0
const SWEEP_BONUS := 250
const PAIR_BONUS := 30
const CLOCK_RATE := 3
const CHILL_BONUS := 100
const SHOCK_BONUS := 60
const CLOCK_EPS := 0.00001

var plan: Dictionary = {}
var orders: Array = []
var started := false
var elapsed := 0.0
var delivered := 0
var score := 0
var occupied := 0
var falls := 0
var chain := 0
var best_chain := 0
var track := 0
var last_sent := -999.0
var checkpoint := Vector3.ZERO
var spawn := Vector3.ZERO
var notice := ""
var notice_until := 0.0
var cold_total := 0
var glass_total := 0
var pair_total := 0
var chain_total := 0
var base_total := 0

func begin(contract: Dictionary, heading := Vector3.ZERO) -> void:
	plan = contract
	orders = contract.cargo.duplicate(true)
	for o in orders:
		o.state = WAIT
		o.time = -1.0
		o.guard = 2 if o.kind == "易碎" else 0
		o.pair = false
		o.reward = 0
		o.extra = ""
	var f: Vector3 = orders[0].dst - orders[0].src
	f = Vector3(signf(f.x),0,0) if absf(f.x)>absf(f.z) else Vector3(0,0,signf(f.z))
	if not heading.is_zero_approx(): f = heading.normalized()
	spawn = orders[0].src - f * 1.95
	checkpoint = spawn

func left() -> float:
	return maxf(0.0, float(plan.secs)-elapsed)

func quota_met() -> bool:
	return delivered >= int(plan.quota)

func swept() -> bool:
	return delivered == orders.size()

func cold_left(i: int) -> float:
	var o: Dictionary = orders[i]
	return maxf(0.0,float(o.expiry) - (elapsed - float(o.time) if o.state==LOAD else 0.0))

func notify(text: String, seconds: float = 2.35) -> void:
	notice = text
	notice_until = elapsed + seconds

func tick(dt: float) -> void:
	if not started: return
	elapsed = minf(float(plan.secs),elapsed+dt)
	if elapsed-last_sent>WINDOW+CLOCK_EPS: chain = 0
	if elapsed>=notice_until: notice = ""

func position(i: int) -> Vector3:
	return orders[i].src if orders[i].state == WAIT else orders[i].dst

func valid(i: int) -> bool:
	if i < 0 or i >= orders.size(): return false
	var o: Dictionary = orders[i]
	return o.state == LOAD or (o.state == WAIT and occupied + int(o.size) <= Catalog.LOAD)

func next_target(p: Vector3) -> int:
	var best := -1
	var dist := INF
	for i in orders.size():
		if not valid(i): continue
		var d := position(i).distance_to(p)
		# Prefer deliveries already on the back, but pick up a small parcel
		# nearby when that is the shorter, more productive move.
		if orders[i].state == LOAD: d *= 0.64
		if d < dist:
			best = i
			dist = d
	return best

func cycle() -> void:
	for i in range(1,orders.size()+1):
		var n := posmod(track+i,orders.size())
		if valid(n):
			track = n
			return

func pickup(i: int) -> bool:
	if i<0 or i>=orders.size() or orders[i].state != WAIT: return false
	var o: Dictionary = orders[i]
	if not valid(i):
		notify("背包放不下 · 先送出手里的急件",1.6)
		return false
	started = true
	o.state = LOAD
	o.time = elapsed
	if occupied>0:
		for other in orders:
			if other.state==LOAD: other.pair=true
	occupied += int(o.size)
	checkpoint = o.src
	track = i
	# When an extra pickup fits a route, stay on the nearer delivery instead
	# of redirecting a runner past the first recipient. Tab always overrides.
	var best_distance: float = o.src.distance_squared_to(o.dst)
	for j in orders.size():
		if orders[j].state!=LOAD or j==i: continue
		var closer: float = o.src.distance_squared_to(orders[j].dst)
		if closer<best_distance:
			track = j
			best_distance = closer
	notify("接到 %s  %s" % [o.tag,o.name])
	return true

func fragile_mask() -> int:
	var mask := 0
	for i in orders.size():
		if orders[i].state == LOAD and orders[i].guard > 0: mask |= 1<<i
	return mask

func hard_landing(mask: int) -> void:
	var n := 0
	for i in orders.size():
		if not (mask & (1<<i)): continue
		var o: Dictionary = orders[i]
		if o.state == LOAD and o.guard > 0:
			o.guard -= 1
			n += 1
	if n:
		notify("保护减少 · 落地前翻滚，保住易碎奖励",1.55)

func drop(i: int) -> int:
	if i<0 or i>=orders.size() or orders[i].state!=LOAD: return 0
	var o: Dictionary = orders[i]
	chain = chain+1 if elapsed-last_sent<=WINDOW+CLOCK_EPS else 1
	best_chain = maxi(best_chain,chain)
	last_sent = elapsed
	var speed := 50 * mini(3,chain-1)
	var cold := CHILL_BONUS if o.kind=="冷链" and cold_left(i)>0.0 else 0
	var glass := int(o.guard) * SHOCK_BONUS
	var pair := PAIR_BONUS if o.pair else 0
	base_total += int(o.base)
	chain_total += speed
	pair_total += pair
	cold_total += cold
	glass_total += glass
	var add := int(o.base)+cold+glass+speed+pair
	o.reward = add
	o.state = SENT
	score += add
	delivered += 1
	occupied -= int(o.size)
	checkpoint = o.dst
	if not swept() and (track==i or not valid(track)):
		track = next_target(checkpoint)
	var tips := []
	if cold: tips.append("冷链")
	if glass: tips.append("保护")
	if pair: tips.append("捎带")
	if speed: tips.append("%d 连送" % chain)
	o.extra = " + ".join(tips)
	var label := "送达 %s  +%d 分" % [o.tag,add]
	if not tips.is_empty(): label += "   /   " + o.extra
	notify(label)
	return add

func recover(fell: bool) -> void:
	if not started: return
	falls += 1
	chain = 0
	last_sent = -999.0
	tick(RECOVER_COST)
	hard_landing(fragile_mask())
	notify(("坠落" if fell else "返回上站") + "  /  扣 3 秒，连送中断")

func payout(timeout: bool) -> Dictionary:
	var cleared := quota_met()
	var clock := int(floorf(left() + CLOCK_EPS))*CLOCK_RATE if cleared else 0
	var full := SWEEP_BONUS if swept() else 0
	var lost := ceili(float(score)*0.25) if timeout and cleared and not swept() else 0
	var net := score + clock + full - lost if cleared else 0
	var rank := "S" if swept() and falls==0 else ("A" if swept() else ("B" if cleared else "C"))
	var title := "全部送达" if swept() else ("主动收班" if not timeout else ("超时收班" if cleared else "未达起送量"))
	return {"success":cleared,"timeout":timeout,"rank":rank,"title":title,"clock":clock,
		"full":full,"lost":lost,"points":net,"best":false,"fastest":false,"saved":true}
