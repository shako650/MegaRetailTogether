extends SceneTree
const Store = preload("res://src/store.gd")
const SAVE := "user://cartons-test.sav"
var failures := 0

func check(ok:bool,what:String):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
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
