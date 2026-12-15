extends SceneTree
const Store = preload("res://src/store.gd")
const SAVE = "user://rush-hour-test.sav"
var failures := 0

func check(ok:bool,what:String):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func buyer(m) -> Dictionary:
	var g := {"id":101,"mode":"enter","pos":Vector3.ZERO,"target":Vector3.ZERO,"cart":[],"mess":false,"wants":[{"sku":"corn","limit":20}],"want_index":0,"scanned":0}
	m.s.guests[101] = g
	m.s.delay = INF
	m.arrived(101)
	m.arrived(101)
	return g

func _initialize():
	var m := Store.new()
	check(m.act("supplier",1) and m.box_cost("corn")==42 and m.act("supplier",2) and m.box_cost("water")==12*(m.goods.water.cost-1),"supplier switch")
	check(m.act("order","corn") and not m.act("supplier",0),"terms fixed")
	check(m.act("pin",0,0) and m.act("deal","corn") and m.act("pair","corn") and m.retail("corn")==11,"pair replaces discount")
	check(m.act("open"),"open")
	var before:int = m.metrics().count
	var cash:int = m.s.cash
	var g := buyer(m)
	check(g.cart.size()==2 and m.cart_total(g)==11 and m.metrics().count==before-2,"pair")
	m.arrived(101)
	m.tick(21)
	check(m.save(SAVE) and m.restore(SAVE) and m.queue_remaining()==7,"queue")
	check(m.act("scan") and not m.act("pay"),"partial receipt includes unscanned gift")
	m.tick(8)
	check(m.s.stats.walkouts==1 and m.s.cash==cash and m.metrics().count==before and not m.demand_summary().stock,"two returned")
	check(m.restore(SAVE) and m.act("scan") and not m.act("pay") and m.act("scan") and m.act("pay") and not m.act("pay") and m.s.cash==cash+11 and m.s.stats.gifts==1 and m.s.stats.cost==12,"both costs, one charge")
	for i in 6: m._remove(0,i)
	check(m.s.racks[0].labels[0]=="corn" and m.act("pin",0,0) and m.s.racks[0].labels[0]=="","keep and release sign")
	m = Store.new()
	check(not m.act("selfpay") and m.act("install","till") and m.act("selfpay") and not m.act("selfpay"),"module")
	m.act("open")
	g = buyer(m)
	check(g.mode=="staff","route to self checkout")
	m.arrived(101)
	m.tick(2)
	check(m.save(SAVE) and m.restore(SAVE) and m.s.cash==300,"save mid service")
	m.tick(3)
	m.tick(3)
	check(m.s.cash==311 and m.s.stats.self_sales==1 and m.s.stats.wages==0,"one receipt")
	check(Store.Market.rush(5,1020)==1.65 and Store.Market.rush(5,1140)==1 and Store.Market.season(8)==1,"calendar")
	m = Store.new()
	m.act("deep")
	m._put(0,24,"corn",2,4,8)
	m._remove(0,0)
	m._pull_forward(0,0)
	check(m.s.racks[0].slots[24]=="" and m.s.racks[0].dates[0]==8 and m.s.racks[0].costs[0]==4,"pull forward")
	DirAccess.remove_absolute(SAVE)
	print("Market: ",failures," failed")
	quit(1 if failures else 0)
