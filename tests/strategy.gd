extends SceneTree
const Till = preload("res://tests/till.gd")

# A controlled comparison with the same demand and player checkout cadence.
# Routes are advanced immediately. The full scene smoke test covers walking.
const Store = preload("res://src/store.gd")
const DAYS := 5

func _initialize():
	for policy in ["daily","bulk","cashier"]:
		if not _simulate(policy):
			printerr("FAIL five-day reconciliation ",policy)
			quit(1)
			return
	quit()

func _restock(model):
	for task in model.supplies():
		if task.sku!="corn": continue
		if not model.act("lift",task.id): return false
		while model.hand():
			var target:Dictionary = model.facing("corn",Vector3.ZERO)
			if not target or not model.act("slot",target.id,target.slot): return false
	return true

func _simulate(policy:String) -> bool:
	var m := Store.new()
	m.rng.seed = 420
	if policy=="cashier" and not m.act("install","till"): return false
	var totals := {"sold":0,"walkouts":0,"margin":0,"salary":0,"staff_sales":0,"purchases":0,"stockouts":0}
	for day in DAYS:
		var cash_start:int = 1000 if day==0 else m.s.cash
		var stock:Dictionary = m.inventory_counts().corn
		var qty := 1 if policy=="daily" else (3 if stock.shelf+stock.reserve<12 else 0)
		if qty>0:
			if not m.act("basket","corn",qty) or not m.act("checkout") or not _restock(m): return false
		for task in m.care_tasks():
			if task.type=="cardboard": m.act("tidy_cardboard",task.id)
			if task.type=="wipe": m.act("wipe")
		if not m.act("open"): return false
		if policy=="cashier" and not m.act("hire"): return false
		m.s.delay = INF
		for second in 165:
			# Twelve requests. A rush of six starts each of two periods.
			if second<35 and second%6==0 or second>=51 and second<80 and (second-51)%5==0:
				var id:int = m.s.next
				m.s.next += 1
				var g := {"id":id,"pos":Vector3.ZERO,"mode":"enter","cart":[],"scanned":0,"rack":0,"slot":0,
					"mess":false,"wants":[{"sku":"corn","limit":11}],"want_index":0}
				m.s.guests[id] = g
				m.arrived(id)
				if g.mode=="shop": m.arrived(id)
			for id in m.s.guests.keys():
				if m.s.guests[id].mode in ["queue","staff","leave"]: m.arrived(id)
			if second%15==0 and m.front(): Till.finish(m)
			m.tick(1.0)
		for id in m.s.guests.keys():
			if m.s.guests[id].mode=="leave": m.arrived(id)
		for step in 90:
			if m.s.phase=="report": break
			for id in m.s.guests.keys():
				if m.s.guests[id].mode in ["queue","staff","leave"]: m.arrived(id)
			if step%15==0 and m.front(): Till.finish(m)
			m.tick(1.0)
		if m.s.phase!="report" or m.s.cash!=cash_start+m.delta(m.s.stats): return false
		totals.sold += m.s.stats.sold
		totals.walkouts += m.s.stats.walkouts
		totals.stockouts += m.demand_summary().stock
		totals.margin += m.operating_profit(m.s.stats)
		totals.salary += m.s.stats.wages
		totals.staff_sales += m.s.stats.staff_sales
		totals.purchases += m.s.stats.purchases
		if day+1<DAYS and not m.act("next"): return false
	print("Strategy ",policy,": ",totals," cash=",m.s.cash," corn on shelf=",m.inventory_counts().corn.shelf)
	return true
