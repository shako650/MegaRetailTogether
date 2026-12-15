extends SceneTree
const Till = preload("res://tests/till.gd")

const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const SAVE := "user://checkout-test.sav"
var count := 0
var failed := 0

func check(ok:bool, what:String):
	count += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",what)

func model():
	var m := Store.new()
	m.rng.seed = 13
	m.act("open")
	m.s.delay = 500.0
	return m

func guest(m,id:int,mode:String,cart:Array,wait:float=-1.0) -> Dictionary:
	var g := {"id":id,"pos":Vector3.ZERO,"target":Vector3.ZERO,"mode":mode,
		"cart":cart,"goal":1,"scanned":0,"slot":0,"rack":0,"mess":false}
	if wait>=0: g.queue_wait = wait
	m.s.guests[id] = g
	if mode in ["queue","ready"]: m.s.queue.append(id)
	return g

# Same baskets, demand and timeline per pair. Only action order changes.
# At +3s the next buyer checks stock. The other station takes 5s to reach.
func compare(remaining:float, ring_first:bool) -> Dictionary:
	var m = model()
	for r in m.s.racks.size():
		for i in L.CAPACITY:
			if m.s.racks[r].slots[i]=="corn": m._remove(r,i)
	guest(m,100,"ready",[{"sku":"pasta","price":16},{"sku":"beans","price":13}],Store.QUEUE_PATIENCE-remaining)
	if ring_first: Till.finish(m)
	else: m._put(0,0,"corn",0)
	m.tick(3)
	var customer := guest(m,101,"enter",[])
	customer.wants = [{"sku":"corn","limit":11}]
	customer.want_index = 0
	m.arrived(101)
	m.tick(2)
	if ring_first: m._put(0,0,"corn",0)
	else: Till.finish(m)
	if customer.mode=="shop":
		m.arrived(101)
		m.arrived(101)
		Till.finish(m)
	return {"revenue":m.s.stats.revenue,"walkouts":m.s.stats.walkouts,"stock":m.demand_summary().stock}

func _initialize():
	var m = model()
	var a := guest(m,100,"queue",[{"sku":"corn","price":11},{"sku":"milk","price":19}])
	var b := guest(m,101,"queue",[{"sku":"pasta","price":12}])
	m.tick(100)
	check(not a.has("queue_wait") and not b.has("queue_wait"),"walking does not use patience")
	check(not Till.finish(m),"no checkout before arrival")
	m.arrived(101)
	m.tick(10)
	check(b.queue_wait==10 and not a.has("queue_wait"),"back of line starts waiting in place")
	m.arrived(100)
	m.s.hands[Store.LOCAL] = {"items":["corn"],"box":false,"angle":0}
	check(not Till.finish(m) and a.scanned==0,"hands full cannot settle")
	m.s.hands.clear()
	m.s.prices.corn = 2
	check(Till.finish(m) and m.s.cash==1030 and m.s.stats.sold==2 and m.s.stats.visits==1,"scan and pay at locked prices")
	check(not Till.finish(m) and m.s.queue==[101],"one action cannot charge twice")
	m.arrived(101)
	check(b.queue_wait==10 and m.queue_remaining()==18.0,"no reset when advancing to register")
	m.tick(10)
	check(m.queue_remaining()==8.0 and b.mode=="ready","eight seconds to act after warning")
	check(m.save(SAVE),"save with active patience")
	var restored := Store.new()
	check(restored.restore(SAVE) and restored.queue_remaining()==8.0,"patience persists")
	m = restored
	b = m.s.guests[101]
	m.act("close")
	var on_shelves:int = m.metrics().count
	m.tick(8)
	check(m.s.queue.is_empty() and b.cart.is_empty() and b.mode=="leave","timeout while closing")
	check(m.s.stats.walkouts==1 and m.s.stats.abandoned_value==12 and m.s.stats.revenue==30 and m.s.cash==1030,"missed sale distinct from realized revenue")
	check(m.metrics().count==on_shelves+1,"basket returns to stock")
	m.tick(1)
	check(m.s.stats.walkouts==1,"only count once")
	m.arrived(101)
	m.arrived(100)
	m.tick(1)
	check(m.s.phase=="report" and m.s.history.back().walkouts==1,"close drains and archives losses")
	check(m.act("next") and m.s.stats.walkouts==0,"reset daily, retain history")

	m = model()
	for i in Store.DOCKS:
		if m._free(L.dock_point(i),true): m._floor_add(["corn"],true,L.dock_point(i),0)
	m.s.stats.erase("walkouts")
	m.s.stats.erase("abandoned_value")
	var before := 0
	for box in m.s.floor.values(): before += box.items.size()
	guest(m,100,"ready",[{"sku":"robot","price":42}])
	check(m.save(SAVE) and restored.restore(SAVE),"v1 data without queue fields loads")
	restored.tick(Store.QUEUE_PATIENCE)
	var after := 0
	for box in restored.s.floor.values(): after += box.items.size()
	check(after==before+1 and restored.s.stats.walkouts==1,"overflow conserved when all docks full")

	var urgent_till := compare(4,true)
	var urgent_shelves := compare(4,false)
	var calm_till := compare(18,true)
	var calm_shelves := compare(18,false)
	check(urgent_till=={"revenue":29,"walkouts":0,"stock":1} and urgent_shelves=={"revenue":11,"walkouts":1,"stock":0},"urgent: register wins")
	check(calm_till=={"revenue":29,"walkouts":0,"stock":1} and calm_shelves=={"revenue":40,"walkouts":0,"stock":0},"calm: shelves win")
	print("Checkout: %d checks; urgent register/shelves %d/%d ₽, calm register/shelves %d/%d ₽" % [count,urgent_till.revenue,urgent_shelves.revenue,calm_till.revenue,calm_shelves.revenue])
	DirAccess.remove_absolute(SAVE)
	quit(1 if failed else 0)
