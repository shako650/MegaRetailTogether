extends SceneTree

const Store = preload("res://src/store.gd")
const SAVE = "user://test-pad-08.bin"
const CFG = "user://test-pad-08.cfg"
var count := 0
var failed := 0
var game
var tab

func _initialize():
	call_deferred("_test")

func check(ok:bool,what:String):
	count += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",what)

func _trade():
	var m := Store.new()
	check(m.free_docks().size()==11 and m.s.basket.is_empty(),"first shipment")
	check(not m.act("basket","unknown",1) and not m.act("basket","wash",1),"locked or unknown item")
	check(not m.act("basket","corn",-1) and not m.act("basket","corn",1.5),"basket limits")
	check(m.act("basket","corn",11) and m.act("basket","cocoa",1),"basket max")
	check(not m.act("basket","milk",1),"max boxes exceeded")
	var before := m.s.duplicate(true)
	check(not m.act("checkout") and m.s==before,"no partial delivery if full")
	check(m.act("basket","corn",2) and m.act("basket","lime",1),"set quantities")
	check(m.quote(m.s.basket)=={"boxes":4,"total":144},"wholesale price")
	m.s.cash = 143
	before = m.s.duplicate(true)
	check(not m.act("checkout") and m.s==before,"no partial delivery if short")
	m.s.cash = 1000
	check(m.act("read","offer") and m.save(SAVE),"save unplaced purchase")
	m = Store.new()
	check(m.restore(SAVE) and m.s.read.offer and m.s.basket.lime==1,"restore draft and mail")
	var reserved:int = m.inventory_counts().corn.reserve
	check(m.act("checkout") and not m.act("checkout"),"exactly one delivery")
	check(m.s.stats.purchases==144 and m.s.cash==856 and m.s.floor.size()==5,"order posted")
	check(m.inventory_counts().corn.reserve>=reserved+12 and m.s.stats.ledger[0].lines.corn==2,"units and statement")
	check(m.act("advertise","corn") and not m.act("advertise","corn") and m.s.cash==844,"advertise once")
	check(m.act("unlock",2) and m.act("rack") and m.s.stats.investment==340,"investment")
	check(m.act("open") and not m.act("advertise","corn"),"campaign deadline")
	m.s.guests[71] = {"mode":"ready","cart":[{"sku":"corn","price":11}],"scanned":0}
	m.s.queue.append(71)
	check(not m.act("pay") and m.act("scan") and m.act("pay") and not m.act("pay"),"payment once")
	check(m.operating_profit(m.s.stats)==-7 and m.delta(m.s.stats)==-485 and m.s.cash==515,"cash vs profit")
	check(m.s.stats.sales.corn=={"qty":1,"cost":6,"revenue":11},"per-product report")
	check(m.s.stats.ledger.size()==5 and m.s.stats.ledger.back().balance==515,"ledger reconciles")
	m.arrived(71)
	check(m.act("close") and m.act("next") and m.s.history[0].ledger.size()==5,"history rollover")
	check(m.s.stats.ledger.is_empty() and m.s.stats.campaign=="" and m.featured()=="milk" and not m.s.read,"new offer")
	check(m.save(SAVE) and m.restore(SAVE) and m.s.history[0].sales.corn.qty==1,"preserve history")
	m = Store.new(true)
	check(m.act("basket","cocoa",1) and m.act("checkout") and not m.act("advertise","corn"),"free sort")
	check(m.s.cash==1000 and not m.s.stats.ledger and not m.s.stats.purchases,"no free-mode charges")
	m = Store.new()
	m.s.version = 1
	m.s.erase("basket")
	m.s.erase("read")
	for key in ["campaign","sales","advertising","ledger"]: m.s.stats.erase(key)
	check(m.save(SAVE),"write old format")
	m = Store.new()
	check(m.restore(SAVE) and m.s.version==7 and m.s.stats.legacy and not m.s.basket,"upgrade v1")

func _campaign():
	var m := Store.new()
	m.s.racks.clear()
	m._add_rack()
	m._put(0,0,"milk",0)
	m._put(0,1,"corn",0)
	m.s.prices.milk = 1
	m.s.prices.corn = 1
	var hits := []
	for stage in 3:
		if stage==1: m.act("advertise","corn")
		if stage==2:
			m._remove(0,1)
			m._put(0,6,"corn",0)
		m.rng.seed = 13
		var units := 0
		for i in 600:
			var guest := {"id":2,"cart":[],"goal":1}
			m._ensure_plan(guest)
			if guest.wants[0].get("advertised",false): units += 1
		hits.append(units)
	check(hits[0]==0 and hits[1]==0 and hits[2]>200,"campaign only boosts correctly faced units")
	check(m.facing("corn",Vector3.ZERO).slot==7,"match appropriate label before a new row")

func press(id:String):
	var button = tab.screen.find_child(id,true,false)
	check(button is Button and not button.disabled and button.is_visible_in_tree(),"available "+id)
	if not button: return
	var at:Vector2 = button.get_global_rect().get_center()
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = down
		root.push_input(click,true)
	await process_frame

func key(code:Key):
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.pressed = true
	root.push_input(k,true)
	await process_frame
	if tab.slide and tab.slide.is_running(): tab.slide.custom_step(1)
	await process_frame

func _test():
	_trade()
	_campaign()
	game = load("res://main.tscn").instantiate()
	game.settings_path = CFG
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	tab = game.ui.tablet
	await key(KEY_TAB)
	check(game.ui.screen=="tablet" and tab.visible and tab.page==tab.HOME,"desktop via Tab")
	await press("App0")
	check(tab.page==tab.WEB,"click-through icon")
	await press("Add_corn")
	await press("More_corn")
	await press("Cart")
	check(tab.cart and m.s.cash==1000 and m.s.basket.get("corn")==2,"cart preview")
	await key(KEY_ESCAPE)
	check(not tab.cart and tab.page==tab.WEB,"Esc returns to catalogue")
	await press("Cart")
	await press("Checkout")
	check(m.s.cash==928 and m.s.floor.size()==3 and not tab.cart,"order from desktop")
	await press("FindDelivery")
	check(game.ui.screen=="play" and game.ui.locator.item.id==2 and game.ui.locator.item.dock=="Р01","first paid box marked, not starter")
	await key(KEY_X)
	await key(KEY_TAB)
	await press("App0")
	await press("Home")
	await press("App4")
	await press("MailAction")
	check(m.s.stats.campaign=="corn" and m.s.cash==916,"buy campaign")
	await press("Letter1")
	await press("MailAction")
	check(tab.page==tab.WEB and m.s.read.has("stock"),"supplier deep link")
	await press("Home")
	await press("App1")
	await press("Up_corn")
	check(m.s.prices.corn==12,"change price")
	await press("Home")
	await press("App2")
	await press("Upgrade1")
	check(2 in m.s.groups and m.s.cash==736,"buy license")
	await press("Home")
	await press("App7")
	await press("Wall1")
	var conf := ConfigFile.new()
	check(conf.load(CFG)==OK and conf.get_value("game","wall")==1 and tab.page==tab.HOME,"save wallpaper")
	for pair in [["App5",tab.BANK],["App3",tab.REPORT]]:
		await press(pair[0])
		check(tab.page==pair[1],"bank / report")
		await press("Back")
	await press("App6")
	await press("Stock")
	await press("Supply0")
	var locator = game.ui.locator
	check(game.ui.screen=="play" and locator.item.get("type")=="box","find starter box")
	check(m.act("lift",1) and locator.item.get("type")=="fill","find shelf")
	var placed := 0
	while m.hand() and locator.item and placed<6:
		var task:Dictionary = locator.item
		check(task.sku==m.hand().items[0] and m.task_active(task),"next box unit")
		if not m.act("slot",task.id,task.slot): break
		placed += 1
	check(placed==6 and not locator.item and not m.chores(),"guided single shipment")
	check(m.act("slot",0,0) and m.act("slot",1,10) and m.act("slot",0,1) and m.act("drop",Vector3(-1,0,4)),"create real mess")
	check(m.chores().size()==2,"both chores listed")
	await key(KEY_TAB)
	await press("App6")
	await press("Find0")
	check(locator.item.get("type")=="floor" and m.act("lift",locator.item.id) and not locator.item,"unmark lifted item")
	check(m.act("slot",0,0),"return item")
	await key(KEY_TAB)
	await press("App6")
	await press("Find0")
	check(locator.item.get("type")=="rack","identify misplaced unit")
	await key(KEY_X)
	check(not locator.item,"cancel guide")
	await key(KEY_TAB)
	await press("Shift")
	check(m.s.phase=="open" and game.ui.screen=="play","open store")
	await key(KEY_TAB)
	m.s.stats.demand = {"stock":{"corn":4,"wash":2},"price":{"milk":3},"picked":{}}
	await press("Shift")
	check(m.s.phase=="report" and game.ui.screen=="report","close and report")
	game._command("next")
	game._command("continue")
	check(m.s.day==2 and game.store.s.phase=="report" and game.store.s.stats.campaign=="corn","autosave")
	game._command("next")
	m = game.store
	await key(KEY_TAB)
	await press("MorningStock")
	check(tab.replenishment and tab.history_index==1,"morning shows yesterday's demand after restoring")
	await press("Restock_corn")
	check(game.ui.screen=="play" and locator.item.get("sku")=="corn" and locator.item.get("type")=="box","find existing stock from report")
	await key(KEY_TAB)
	await press("App3")
	await press("Replenishment")
	await press("Restock_wash")
	check(tab.page==tab.WEB and tab.highlighted_sku=="wash" and tab.group==2,"open exact product at supplier")
	var cash_before_order:int = m.s.cash
	await press("Add_wash")
	check(m.s.basket.get("wash",0)==1 and m.s.cash==cash_before_order,"stage delivery without charging")
	await press("Cart")
	await press("Checkout")
	check(m.s.cash==cash_before_order-m.box_cost("wash") and m.inventory_counts().wash.reserve==6,"purchase replenishment through standard checkout")
	await press("Home")
	await press("App3")
	await press("Replenishment")
	await press("Restock_wash")
	check(locator.item.get("sku")=="wash" and game.ui.screen=="play","delivered stock replaces supplier link with locator")
	await key(KEY_TAB)
	await press("MorningStock")
	await press("Restock_milk")
	check(tab.page==tab.PRICES and tab.highlighted_sku=="milk","price refusals link to price")
	game.queue_free()
	await process_frame
	for tmp in [SAVE,CFG]: DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	print("Tablet: %d checks, %d failed" % [count,failed])
	quit(1 if failed else 0)
