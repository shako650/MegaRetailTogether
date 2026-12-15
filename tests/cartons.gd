extends SceneTree
const Store = preload("res://src/store.gd")
const SAVE := "user://cartons-test.sav"
var failures := 0

func check(ok:bool,what:String):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	_delivery()
	var m := Store.new()
	check(not m.act("basket","mix",1) and not m.act("order","mix") and m.s.cash==1000,"no mixed purchases")
	check(m.act("lift",1) and not m.act("turn") and m.hand().angle==0,"carton cannot turn")
	m.s.hands[1] = {"box":true,"items":["milk","corn","milk"],"dates":[2,0,3],"costs":[4,6,5],"angle":3}
	m.s.basket = {"mix":2,"corn":1}
	m.s.racks[0].angles[1] = 2
	for i in Store.DOCKS:
		m._floor_add(["water"],true,Store.Layout.dock_point(i),0)
	var stock := m.inventory_counts()
	check(m.save(SAVE) and m.restore(SAVE),"legacy carton in hands")
	check(m.hand().items==["milk","milk"] and m.hand().dates==[2,3] and m.hand().costs==[4,5],"preserve both batches")
	check(m.hand().angle==0 and m.s.racks[0].angles[1]==0 and m.s.basket=={"corn":1},"legacy orientation and unpaid draft")
	check(m.s.floor[m.s.next-1].items==["corn"] and m.s.floor[m.s.next-1].costs==[6] and m.inventory_counts()==stock,"conservation")
	m._return_basket([{"sku":"bear","cost":9},{"sku":"robot","cost":12},{"sku":"bear","cost":11}])
	check(m.inventory_counts().bear.reserve==2 and m.inventory_counts().robot.reserve==1,"full dock returns")
	for obj in m.s.floor.values(): check(obj.items.count(obj.items[0])==obj.items.size(),"one SKU per box")
	var state := m.s.duplicate(true)
	check(m.save(SAVE) and m.restore(SAVE) and state==m.s,"restore twice")
	DirAccess.remove_absolute(SAVE)
	print("Cartons: ",failures," failed")
	quit(1 if failures else 0)

func _delivery():
	var m := Store.new()
	check(m.act("basket","water",1) and m.act("basket","wheat",1),"two different packs")
	check(m.quote(m.s.basket)=={"boxes":2,"total":76},"12 bottles and 10 wheat bags")
	var before := m.s.duplicate(true)
	m.s.cash = 75
	check(not m.act("checkout") and m.s.floor.size()==1 and m.s.cash==75 and m.s.basket==before.basket,"failed order is atomic")
	m.s.cash = 1000
	check(m.act("checkout") and not m.act("checkout") and m.s.cash==924,"single debit")
	for id in [2,3]:
		var box:Dictionary = m.s.floor[id]
		var count := 12 if id==2 else 10
		check(box.items.size()==count and box.items.count("water" if id==2 else "wheat")==count,"pack contents")
		check(Store.Layout.dock_name(box.pos)=="Р0"+str(id-1) and box.pos.z< -8,"numbered warehouse delivery")
	check(m.act("lift",3) and not m.act("take_mop") and m.act("slot",0,3),"hands are exclusive")
	check(m.save(SAVE) and m.restore(SAVE) and m.hand().items.count("wheat")==9,"partial pack reload")
	check(m.act("drop",Vector3.ZERO) and m.act("take_mop") and not m.act("lift",2),"mop occupies hands")
	check(m.save(SAVE) and m.restore(SAVE) and m.s.mop_owner==1 and m.act("return_mop"),"mop reload")
	m = Store.new()
	m.s.history.append({"sales":{"wheat":{"qty":10}}})
	check(m.restock_draft().get("wheat")==1,"restock counts ten bags")
	check(m.act("basket","wheat",3) and m.act("checkout") and m.s.cash==910,"per-unit discount")
	check(m.s.floor[2].costs.size()==10 and m.s.floor[2].costs.count(3)==10,"wholesale cost per bag")
	m.s.version = 6
	m.s.prices.erase("wheat")
	m.s.erase("mop_owner")
	m.s.floor[1].items.fill("water")
	check(m.save(SAVE) and m.restore(SAVE) and m.s.version==7 and m.s.prices.wheat==8 and m.s.mop_owner==0 and m.s.floor[1].items.count("water")==6,"legacy water remains six")
