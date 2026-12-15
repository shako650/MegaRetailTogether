extends SceneTree

const Store = preload("res://src/store.gd")
const Layout = preload("res://src/layout.gd")
const PATH = "user://test_state.tmp"
var checks := 0
var failures := 0

func check(value:bool,what:String):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ",what)

func stock(m) -> int:
	var n:int = m.metrics().count
	for obj in m.s.floor.values()+m.s.hands.values():
		n += obj.items.size()
	for g in m.s.guests.values():
		n += g.cart.size()
	return n

func _initialize():
	_test_breakfast()
	var m := Store.new()
	m.rng.seed = 1874
	check(m.s.cash==1000 and m.goods.size()==64,"start and unique catalog")
	var original := stock(m)
	check(not m.act("order","bear") and not m.act("order","unknown"),"locked catalog")
	check(m.act("order","corn") and m.s.cash==964 and stock(m)==original+6,"order")
	var id:int = m.s.next-1
	check(m.act("lift",id) and not m.act("lift",id,null,2),"atomic box transfer")
	check(not m.act("slot",0,0) and m.act("slot",0,3),"avoid overwrite, snap")
	check(m.act("split",Vector3(1,0,6)) and m.hand().items==["corn"],"unpack")
	check(not m.act("turn") and m.act("slot",0,4) and m.s.racks[0].angles[4]==0,"fixed orientation")
	check(m.act("slot",0,4,2) and not m.act("slot",0,4,1),"one owner")
	check(m.act("drop",Vector3(0,0,7),null,2) and stock(m)==original+6,"conservation")
	check(not m.act("order","mix") and stock(m)==original+6,"mixed delivery rejected")
	check(m.act("unlock",4) and not m.act("unlock",4) and m.act("order","bear"),"license once")
	check(m.act("rack") and m.act("rack") and not m.act("rack"),"rack limit")
	check(m.act("order","bear") and not m.act("unlock",3) and m.s.cash==190,"overspend")
	check(m.act("price","bear",39) and not m.act("price","bear",-1),"price bounds")
	check(m.save(PATH),"write")
	var saved := Store.new()
	check(saved.restore(PATH) and saved.s==m.s,"exact restore")
	var busy := Store.new()
	for i in 11:
		check(busy.act("order","water"),"dock "+str(i))
	var amount:int = busy.s.cash
	check(not busy.act("order","water") and busy.s.cash==amount,"full dock")
	m = Store.new()
	m.rng.seed = 288
	var expected := stock(m)
	check(m.act("open") and not m.act("open"),"open once")
	m.tick(1.0)
	var first:int = m.s.guests.keys()[0]
	for step in 12:
		if not m.front().is_empty(): break
		m.arrived(first)
	check(not m.front().is_empty() and not m.act("pay"),"require scanning")
	check(m.act("scan") and m.save(PATH) and saved.restore(PATH) and saved.s==m.s,"save in checkout")
	m = saved
	for line in m.front().cart.size()-1:
		m.act("scan")
	var total := m.receipt(m.front())
	check(not m.act("scan") and m.act("pay") and not m.act("pay"),"settle once")
	check(m.s.cash==1000+total and stock(m)==expected-m.s.stats.sold,"revenue")
	check(m.act("close") and m.s.phase=="closing","closing")
	m.arrived(first)
	m.tick(0.1)
	check(m.s.phase=="report" and m.act("next") and m.s.day==2 and m.s.history[0].revenue==total,"next day")
	var calm := Store.new(true)
	check(calm.act("order","robot") and calm.act("rack") and calm.s.cash==1000,"relax unlocked and free")
	for sku in calm.goods:
		if not calm.available(sku): continue
		check(calm.act("order",sku),"order "+sku)
		var carton:int = calm.s.next-1
		check(calm.s.floor[carton].items.count(sku)==Store.Catalog.pack_size(sku),"single SKU "+sku)
		calm.s.floor.erase(carton)
	calm.tick(1000)
	check(not calm.act("open") and calm.s.guests.is_empty() and calm.act("close"),"relax")
	# Several busy days. Move each customer to their requested destination.
	m = Store.new()
	m.rng.seed = 182
	for day in 3:
		m.act("open")
		for t in 240:
			m.tick(1.0)
			for guest in m.s.guests.keys():
				m.s.guests[guest].pos = m.destination(m.s.guests[guest])
				m.arrived(guest)
			if not m.act("scan"):
				m.act("pay")
		expected -= m.s.stats.sold
		for qty in m.s.stats.discarded.values(): expected -= qty
		check(m.s.phase=="report" and stock(m)==expected,"day stock "+str(day))
		m.act("next")
	check(m.metrics().wrong+m.metrics().loose>0,"disorder")
	var corrupt := FileAccess.open(PATH,FileAccess.WRITE)
	corrupt.store_string("incomplete")
	corrupt.close()
	check(not m.restore(PATH),"reject corrupted data")
	DirAccess.remove_absolute(PATH)
	print("Logic: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _test_breakfast():
	var m := Store.new()
	m.rng.seed = 132
	for i in 5: check(m.act("order","corn"),"trial order")
	check(m.s.cash==820 and m.act("open"),"trial balance")
	m.tick(1.0/30)
	check(m.s.guests.has(7) and m.s.guests[7].goal==2,"watch customer")
	var before := stock(m)
	var guest:Dictionary = m.s.guests[7]
	guest.mess = false
	for i in 4:
		guest.pos = m.destination(guest)
		m.arrived(7)
	check(guest.mode=="ready" and guest.cart.size()==2,"breakfast collected")
	check(guest.cart[0].sku=="milk" and guest.cart[1].sku=="corn","breakfast order")
	check(stock(m)==before and not m.act("pay"),"no free items")
	check(m.act("scan") and m.act("scan") and m.act("pay"),"complete usual sale")
	check(m.s.cash==842 and stock(m)==before-2 and not m.act("pay"),"exact receipt once")
	check(Store.customer_style(19)==Store.WATCH_STYLE,"recurring appearance")
