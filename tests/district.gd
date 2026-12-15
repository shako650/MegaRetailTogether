extends SceneTree
const Till = preload("res://tests/till.gd")
const Store = preload("res://src/store.gd")
const District = Store.District
const Fresh = Store.Fresh
const SAVE = "user://district-test.bin"
var failures := 0
var checks := 0

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	_legacy()
	_expiration()
	_regulars()
	_week()
	DirAccess.remove_absolute(SAVE)
	print("District: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _legacy():
	var m := Store.new()
	m.s.version = 4
	for rack in m.s.racks: rack.erase("dates")
	m.s.floor[1].items = ["lime","corn","pasta","milk","beans","water"]
	m.s.floor[1].erase("dates")
	m.s.guests[71] = {"id":71,"mode":"ready","cart":[{"sku":"milk","price":10}],"scanned":0,"queue_wait":21.0}
	m.s.queue.append(71)
	check(m.save(SAVE) and m.restore(SAVE) and m.s.version==7,"migrate v4")
	check(m.front().cart[0].date==3 and m.queue_remaining()==7 and Till.finish(m) and m.s.cash==1010,"resume old sale")
	check(m.s.floor.size()==6 and m.s.floor[1].items==["lime"] and m.s.floor[4].dates==[3] and Fresh.list_stock(m.s).milk.total>1,"date old supply and shelves")
	var calm := Store.new(true)
	var counts := calm.inventory_counts()
	for i in 6:
		calm.act("close")
		calm.act("next")
	check(calm.inventory_counts()==counts and not Fresh.list_stock(calm.s),"relax never expires")

func _expiration():
	var m := Store.new()
	check(m.act("install","cart") and m.act("basket","milk",3) and m.act("checkout"),"buy wholesale milk")
	check(m.act("lift",2) and m.act("stow","cart",0) and m.act("order","corn") and m.act("lift",m.s.next-1) and m.act("stow","cart",1),"bottom carton expires first")
	check(m.act("unpack",3) and m.act("slot",0,5) and m.act("straighten",0,0),"straighten new milk")
	check(m.s.racks[0].dates[3]==3 and m.s.racks[0].costs[3]==5 and m.slot_pos(0,3).z>Store.Layout.slot_point(0,3).z,"front and keep cost and date")
	check(m.act("unpack",3) and m.act("drop",Vector3(0,0,6)) and m.act("lift",4) and m.act("split",Vector3(-1,0,6)),"loose and held units")
	var counts := m.inventory_counts()
	var expected:int = counts.milk.reserve+counts.milk.shelf
	for day in 3:
		check(m.act("open") and m.act("close"),"advance")
		if day<2:
			check(m.s.stats.waste==0 and m.act("next"),"safe through yesterday")
			check(m.save(SAVE) and m.restore(SAVE),"resume before expiry")
	check(m.s.stats.discarded=={"milk":expected} and m.s.stats.waste==expected*6-18,"actual purchase loss")
	check(m.s.cash==1000-95-90-36 and m.operating_profit(m.s.stats)==-m.s.stats.waste-14 and m.delta(m.s.stats)==0,"no second charge")
	check(m.s.floor[1].items.count("cola")==6 and not m.hand(),"starter and held")
	check(m.storage_at("cart",0)>0 and m.storage_at("cart",1)==-1 and m.save(SAVE) and m.restore(SAVE),"cart compacts correctly")
	check(m.act("next") and m.act("order","milk") and m.s.floor[m.s.next-1].dates[0]==6,"new lot fresh")
	var price := m.supply_price("milk")
	check(m.s.stats.purchases==6*price and m.s.floor[m.s.next-1].get("costs",[6])[0]==price,"supplier invoice")
	check(m.act("deal","milk") and m.retail("milk")==9 and not m.act("deal","robot"),"player sale")
	m.act("open")
	m.tick(0.1)
	var g:Dictionary = m.s.guests.values()[0]
	m.arrived(g.id)
	check(m.demand_summary().stock==1 and g.mode=="shop","out of stock milk despite new warehouse case")

func _regulars():
	var m := Store.new()
	m.act("deal","milk")
	m.act("open")
	m.tick(0.1)
	var g:Dictionary = m.s.guests.values()[0]
	check(g.style==7 and g.budget==26 and g.regular=="watch","scheduled visitor")
	for i in 4: m.arrived(g.id)
	check(m.front() and g.cart[0].price==9 and g.cart[0].date==3 and m.act("deal","milk") and m.cart_total(g)==20,"discount locked")
	m.s.delay = INF
	m.tick(19)
	check(m.queue_remaining()==7 and m.save(SAVE) and m.restore(SAVE),"resume warning")
	m.tick(7)
	check(m.s.stats.walkouts==1 and not m.demand_summary().stock and Fresh.list_stock(m.s).milk.total==Fresh.list_stock(Store.new().s).milk.total,"return dated basket")
	m.arrived(g.id)
	m.act("close")
	check(m.reputation()<50 and m.act("next"),"reputation follows service")
	m.act("price","milk",25)
	for day in 2:
		m.act("open")
		m.tick(0.1)
		g = m.s.guests.values()[0]
		m.arrived(g.id)
		check(m.s.neighbors.watch.reason=="price" and m.demand_summary().price==1,"remembers refusal")
		for i in 4:
			if m.front(): Till.finish(m)
			m.arrived(g.id)
		m.act("close")
		m.tick(0.1)
		m.act("next")
		check(m.save(SAVE) and m.restore(SAVE),"save regular")
	m.act("open")
	m.tick(0.1)
	check(m.s.neighbors.watch.skip==4 and not m.s.guests.values()[0].has("regular"),"skip next visit")
	check(District.traffic(6,50)>District.traffic(1,50) and District.traffic(1,80)>District.traffic(1,40),"traffic response")
	check(District.weekday(8)==District.weekday(1) and District.rainy(2) and not District.rainy(1),"week and rain")

func _week():
	var m := Store.new()
	m.rng.seed = 987
	for day in 7:
		var cash:int = m.s.cash
		var stock := m.inventory_counts()
		var delivered := {}
		for sku in stock:
			if not m.available(sku) or stock[sku].correct>=4: continue
			if not m.act("order",sku): continue
			m.act("lift",m.s.next-1)
			delivered[sku] = Store.Catalog.pack_size(sku)
			for i in delivered[sku]:
				var at := m.facing(sku,Vector3.ZERO)
				if not at:
					m.act("drop",Vector3.ZERO)
					break
				m.act("slot",at.id,at.slot)
		m.act("take_mop")
		for task in m.care_tasks():
			if task.type=="mud": m.act("mop",task.id)
		m.act("return_mop")
		m.act("open")
		for t in 240:
			m.tick(1.0)
			for id in m.s.guests.keys():
				m.s.guests[id].pos = m.destination(m.s.guests[id])
				m.arrived(id)
			if m.front(): Till.finish(m)
			if m.s.phase=="report": break
		check(m.s.phase=="report" and m.s.cash==cash+m.delta(m.s.stats),"daily cash")
		var after := m.inventory_counts()
		for sku in stock:
			var sold:int = m.s.stats.sales.get(sku,{}).get("qty",0)
			var loss:int = m.s.stats.discarded.get(sku,0)
			check(stock[sku].shelf+stock[sku].reserve+delivered.get(sku,0)==after[sku].shelf+after[sku].reserve+sold+loss,"weekly inventory "+sku)
		print("Day %d: tickets %d, sold %d, lost %d ₽, profit %d ₽, cash %d ₽, rating %d" % [m.s.day,m.s.stats.visits,m.s.stats.sold,m.s.stats.waste,m.operating_profit(m.s.stats),m.s.cash,m.reputation()])
		m.act("next")
