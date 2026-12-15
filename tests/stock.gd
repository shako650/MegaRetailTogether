extends SceneTree

const Store = preload("res://src/store.gd")
const SAVE = "user://stock-cost-test.sav"
var failures := 0

func check(passed:bool,what:String):
	if not passed:
		printerr("FAIL ",what)
		failures += 1

func buyer(m,rack:int,slot:int,id:int) -> Dictionary:
	var guest := {"id":id,"pos":Vector3.ZERO,"mode":"shop","cart":[],"rack":rack,"slot":slot,
		"wants":[{"sku":"corn","limit":11}],"want_index":0,"mess":false,"scanned":0}
	m.s.guests[id] = guest
	m.arrived(id)
	m.arrived(id)
	return guest

func _initialize():
	var m := Store.new()
	check(m.quote({"corn":2}).total==72 and m.quote({"corn":3}).total==90,"threshold")
	check(not m.quote({"mix":3}) and Store.new(true).quote({"corn":4}).total==0,"reject mix, retain free orders")
	check(m.act("install","bays") and m.act("basket","corn",3) and m.act("checkout"),"discounted checkout")
	check(m.s.stats.purchases==90 and m.s.cash==785,"exact money charged")
	check(m.act("lift",2) and m.act("stow","bay",4),"stow discounted box")
	var item_id := m.storage_at("bay",4)
	check(m.act("unpack",item_id) and m.act("slot",0,3),"stock shelf from bay")
	check(m.s.floor[item_id].costs.size()==5 and m.s.racks[0].costs[3]==5,"allocation per unit")
	check(m.save(SAVE) and m.restore(SAVE),"restore stock")
	m.act("open")
	var guest := buyer(m,0,3,80)
	check(guest.cart[0].cost==5,"basket retains purchase cost")
	m._advance_queue(29)
	var returned := -1
	for slot in m.s.racks[0].get("costs",{}):
		returned = slot
	check(returned!=-1 and guest.cart.is_empty(),"walkout keeps cost")
	if returned!=-1:
		buyer(m,0,returned,81)
		check(m.save(SAVE) and m.restore(SAVE) and m.act("scan") and m.act("pay"),"settle restored checkout")
		check(m.s.stats.cost==5 and m.s.stats.sales.corn.cost==5 and m.operating_profit(m.s.stats)==6,"real margin")
	DirAccess.remove_absolute(SAVE)
	print("Stock cost: ",failures," failed")
	quit(1 if failures else 0)
