extends SceneTree
const Store = preload("res://src/store.gd")
const L = Store.Layout
const SAVE = "user://enterprise-15-test.sav"
var failures := 0
var checks := 0

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	_accounts()
	_fixtures()
	_assignments()
	_stocks()
	DirAccess.remove_absolute(SAVE)
	print("Enterprise: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _accounts():
	var m := Store.new()
	check(m.act("borrow") and not m.act("borrow") and m.s.cash==1600 and m.s.business.debt==660,"single loan")
	check(m.operating_profit(m.s.stats)==-60 and m.delta(m.s.stats)==600,"principal is not profit")
	for i in 21:
		var cash:int = m.s.cash
		check(m.act("open") and m.act("close"),"open and close")
		var paid := 318 if i%7==6 else 0
		check(m.s.cash==cash-paid and m.s.stats.get("payments",0)==paid,"weekly installments")
		check(m.s.cash==(1000 if i==0 else cash)+m.delta(m.s.stats),"daily delta")
		check(m.operating_profit(m.s.stats)==-14-(60 if i==0 else 0)-m.s.stats.waste,"daily expenses")
		if i==6:
			check(m.save(SAVE) and m.restore(SAVE) and m.s.business.debt==440,"weekly save")
		check(m.act("next") and not m.act("next"),"close charged once")
	check(m.s.business.debt==0 and m.s.cash==646 and not m.act("repay","debt"),"loan settled")
	m = Store.new()
	m.s.cash = 3
	m.s.day = 7
	m.act("open")
	m.act("close")
	check(m.s.business.overdue==11 and m.s.cash==0,"carry unpaid bill")
	m.act("next")
	check(m.act("borrow") and m.act("repay","overdue") and not m.act("repay","overdue") and m.s.cash==589,"pay after borrowing")
	check(m.act("repay","debt") and m.s.business.debt==71 and m.s.cash==0,"partial payment")
	m = Store.new(true)
	check(not m.act("borrow") and not m.act("book","clean",540) and m.act("close") and m.s.cash==1000 and not m.s.business.rent,"relax")
	m = Store.new()
	m.s.version = 5
	m.s.erase("business")
	for sku in m.goods:
		if m.goods[sku].group>5: m.s.prices.erase(sku)
	m.s.prices.corn = 22
	check(m.save(SAVE) and m.restore(SAVE) and m.s.version==7 and m.s.prices.corn==22 and m.s.prices.rye==10,"migrate v5")
	check(m.act("decor","lights",1) and m.act("decor","lights",2) and m.s.cash==890,"switch lighting")
	check(m.act("install","sales") and m.act("open") and m.act("close") and m.s.stats.energy==6 and m.s.stats.rent==16,"equipment costs")

func _fixtures():
	var m := Store.new()
	check(not m.act("sell_rack",0) and m.act("rack") and m.act("sell_rack",10) and m.s.cash==936,"resale")
	check(not m.act("sell_rack",10) and not m.act("sell_rack",-1),"no phantom money")
	check(not m.act("move_grid",1,m.site_at(0)) and not m.act("move_grid",8,Vector3.ZERO),"overlap and cold")
	var at := Vector3(-7.5,0,-0.5)
	check(m.act("move_grid",0,at) and m.site_at(0)==at,"quarter grid")
	check(not m.act("move_grid",0,at+Vector3.RIGHT*0.1) and not m.act("move_grid",0,Vector3(2,0,7)),"outside grid")
	check(m.act("deep") and not m.act("deep") and m.capacity()==48,"deep upgrade")
	check(m.act("order","corn") and m.act("lift",2) and m.act("slot",0,24),"second facing")
	check(not m.act("slot",0,30) and not m.act("slot",0,48),"only same product")
	check(m.slot_pos(0,24).z<m.slot_pos(0,0).z and m.slot_pos(0,24).y==m.slot_pos(0,0).y,"depth alignment")
	check(m.save(SAVE) and m.restore(SAVE) and m.site_at(0)==at and m.s.racks[0].slots[24]=="corn","restore grid and depth")
	check(m.act("drop",Vector3(0,0,7)) and m.act("slot",0,0) and m.act("slot",0,0),"same SKU in front")
	m._put(0,3,"rice",1,9,7)
	m._put(0,4,"milk",2,4,8)
	m._put(0,5,"pasta",3)
	m._put(0,28,"milk",0,2,9)
	m._remove(0,0)
	check(m.act("straighten",0,0),"first column empty, mixed depth")
	var row:Dictionary = m.s.racks[0]
	check(row.slots[28]=="milk" and row.slots[4]=="milk" and row.dates[28]==9 and row.costs[28]==2,"mixed row pairs and provenance")
	m.act("open")
	check(not m.act("move_grid",0,at) and not m.act("sell_rack",0),"guard live customers")
	m.act("close")

func _assignments():
	var m := Store.new()
	check(not m.act("book","cashier",540) and not m.act("book","loader",540),"require facilities")
	check(m.act("install","till") and m.act("install","bays") and m.act("train","cashier") and not m.act("train","cashier"),"training")
	check(m.act("book","cashier",960) and m.act("book","stock",540) and not m.act("book","stock",960) and not m.act("book","clean",901),"no double booking")
	check(m.act("open") and not m.staffed() and not m.act("hire"),"reserved late shift")
	var shift:Dictionary = m.s.stats.shifts.stock
	shift.job = m.find_job("stock")
	var id:int = shift.job.id
	check(m.act("lift",id),"player got there first")
	m.complete_leg("stock",true)
	check(not shift.job and m.hand().items.size()==6,"job canceled")
	m.act("drop",Vector3(0,0,6))
	shift.job = m.find_job("stock")
	id = shift.job.id
	m.complete_leg("stock",true)
	check(shift.job.carrying and not m.act("lift",id) and m.save(SAVE) and m.restore(SAVE),"reserve across reload")
	m.act("close")
	check(not m.s.floor[id].has("carrier") and m.act("next") and m.act("lift",id),"release on early close")
	m = Store.new()
	m.act("install","till")
	m.act("book","cashier",960)
	m.act("open")
	m.s.delay = INF
	m.tick(105)
	check(m.staffed() and m.s.stats.wages==18,"late shift starts")
	m.tick(60)
	check(not m.staffed() and m.s.stats.wages==18,"late shift ends")

func _stocks():
	var m := Store.new()
	check(m.act("unlock",6) and m.act("basket","corn",1),"manual draft")
	var before:int = m.s.cash
	check(m.act("restock") and m.s.basket.corn==1 and m.s.basket.baton==1 and m.s.cash==before,"suggest no charge")
	var total:int = m.quote(m.s.basket).total
	check(not m.act("restock") and m.act("checkout") and m.s.cash==before-total,"confirm exactly once")
	check(m.act("deep") and m.act("rack"),"expand")
	var id:int = -1
	for obj in m.s.floor:
		if m.s.floor[obj].items[0]=="baton": id = obj
	check(m.act("lift",id) and m.act("slot",10,0) and m.act("slot",10,24),"dated stock in depth")
	for i in 2:
		m.act("open")
		m.act("close")
		if i==0: m.act("next")
	check(m.s.stats.discarded.baton==6 and not m.s.racks[10].labels[0],"discard both layers and partial box")
