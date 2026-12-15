extends SceneTree

const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const SAVE = "user://test-09-upgrades.bin"
var game
var failures := 0
var checks := 0

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _initialize():
	call_deferred("_test")

func face(pos:Vector3,at:Vector3):
	game.player.position = pos
	var delta:Vector3 = at-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func photo(file:String):
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/visual/09-"+file+".png")==OK,file)

func click(name:String):
	var button = game.ui.tablet.screen.find_child(name,true,false)
	check(button!=null and not button.disabled,name)
	if button: button.pressed.emit()

func _data():
	var m := Store.new()
	m.s.version = 2
	for key in ["cart_pos","upgrades"]: m.s.erase(key)
	for sku in ["tea","pink","latte"]: m.s.prices.erase(sku)
	for key in ["wages","staff_until","staff_sales","promo_sales"]: m.s.stats.erase(key)
	check(m.save(SAVE),"write old format")
	m = Store.new()
	check(m.restore(SAVE) and m.s.version==7 and m.s.prices.tea==14 and m.s.stats.wages==0,"upgrade 08")
	check(not m.act("order","tea") and not m.act("unlock",5),"cold stock locked")
	m.s.cash = 90
	check(not m.act("install","cart") and m.s.cash==90,"reject unaffordable")
	m = Store.new(true)
	check(m.act("install","reserve") and not m.act("install","sales") and m.s.cash==1000,"alternative room")
	check(m.act("lift",1) and not m.act("stow","bay",8) and m.act("stow","bay",26),"reserve last bay")
	check(m.save(SAVE) and m.restore(SAVE) and m.storage_at("bay",26)>0,"reserve retained")
	m = Store.new()
	check(m.act("install","till") and not m.act("hire") and m.act("open"),"hire after opening")
	m.s.minutes = Store.CLOSE_AT-60
	check(m.act("hire") and m.s.stats.wages==5 and m.s.stats.staff_until==Store.CLOSE_AT,"partial shift")
	m.s.delay = 500
	m.tick(15.1)
	check(not m.staffed() and m.s.phase=="report" and m.act("next") and m.s.stats.wages==0,"shift ends")

	m = Store.new()
	m.act("install","till")
	m.act("open")
	m.s.delay = 500
	m.s.queue = [81,82]
	for id in m.s.queue:
		m.s.guests[id] = {"id":id,"mode":"ready" if id==81 else "queue","queue_wait":20.0,"scanned":0,"cart":[{"sku":"corn","price":11}]}
	m.act("hire")
	m.tick(0.1)
	check(m.s.queue==[81] and m.s.guests[82].mode=="staff","cashier takes next waiting guest")
	m.arrived(82)
	m.tick(2)
	check(m.s.queue==[81] and m.act("scan") and m.act("pay") and m.s.stats.revenue==22,"independent lanes")
	m = Store.new()
	m.act("install","cart")
	m.act("lift",1)
	check(not m.act("stow","cart",1) and m.act("stow","cart",0),"no floating cartons")
	m.s.floor[m.storage_at("cart",0)].cart = 2
	check(m.save(SAVE) and not Store.new().restore(SAVE),"reject broken stack")
	check(not L.walkable(Vector3(-2.35,0,-7.82)) and L.walkable(Vector3(-2.35,0,-7.82),0.54,{"door":true}),"shortcut opens")

func _test():
	_data()
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.s.cash = 4500
	game.change("tablet")
	var tab = game.ui.tablet
	if tab.slide: tab.slide.custom_step(1)
	tab.go(tab.BUILD)
	click("Section1")
	await photo("equipment")
	for key in ["cart","bays","cooler","promo"]:
		click("Install_"+key)
		check(m.s.upgrades.has(key) and not m.act("install",key),"purchase once "+key)
	click("Section2")
	await photo("space")
	for key in ["sales","door","till"]: click("Install_"+key)
	check(not m.act("install","reserve") and m.s.stats.investment==1595,"investment reconciled")
	check(m.act("rack") and m.act("rack") and not m.act("rack") and m.rack_index(10)==14,"site order")
	game.change("play")
	await physics_frame
	await physics_frame
	for i in 3:
		check(m.act("order",["tea","pink","latte"][i]) and m.act("lift",m.s.next-1),"order and lift")
		face(L.CART_START+Vector3(0,0,1.3),L.CART_START+Vector3.UP*0.67)
		game.interact(false)
		check(m.storage_at("cart",i)>0 and not m.hand(),"load cart "+str(i))
	check(m.act("lift",1) and not m.act("stow","cart",3),"cart capacity")
	face(L.BAYS[0]+Vector3(-1.5,0,0.3),L.bay_point(4)+Vector3.UP*0.22)
	game.interact(false)
	check(m.storage_at("bay",4)>0 and game.world.fixtures.labels[4].text.contains(m.goods.cola.title),"bay label")
	face(Vector3(5.57,0,-8.35),Vector3(8.27,1.02,-9.82))
	await photo("stockroom")
	face(L.CART_START+Vector3(0,0,1.27),L.CART_START+Vector3.UP*0.85)
	game.interact(true)
	check(game.pushing,"push by E")
	game.player.position.z += 0.4
	for i in 12: game._push(0.02)
	game.interact(true)
	check(not game.pushing and m.s.cart_pos.z> -9.8 and not m.roll_cart(L.SECOND),"park and block")
	game._command("save")
	game._command("continue")
	m = game.store
	check(m.storage_at("cart",2)>0 and m.storage_at("bay",4)>0 and m.s.cart_pos.z> -9.8,"boxes restored")
	await physics_frame
	face(L.BAYS[0]+Vector3(-1.5,0,0.3),L.bay_point(4)+Vector3.UP*0.22)
	game.interact(false)
	check(m.hand().get("box",false) and m.act("stow","bay",7),"retrieve and refile")
	var cooler:int = m.rack_index(L.COOLER)
	var promo:int = m.rack_index(L.PROMO)
	for i in [2,1,0]:
		face(m.s.cart_pos+Vector3(0,0,1.47),m.s.cart_pos+Vector3.UP*0.71)
		game.interact(false)
		check(m.hand().get("box",false),"unload")
		for j in 6:
			face(L.RACKS[L.COOLER]+Vector3(0,0,2.1),L.slot_point(L.COOLER,6*i+j)+Vector3.UP*0.16)
			game.interact(false)
	check(m.s.racks[cooler].slots[0]=="tea" and m.s.racks[cooler].slots[17]=="latte","cold shelf ray")
	check(m.act("order","corn") and m.act("lift",m.s.next-1) and not m.act("slot",cooler,18),"cold restriction")
	for i in 6: check(m.act("slot",promo,6+i),"display")
	check(not m.accepts(promo,"milk") and m.accepts(promo,"corn"),"single SKU")
	m.rng.seed = 123
	var extra := 0
	for i in 100:
		var g := {"id":i+1,"goal":1,"cart":[]}
		m._ensure_plan(g)
		if g.wants.back().get("promo",false): extra += 1
	check(extra>0 and extra<80,"impulse requests")
	for j in [0,12,18]:
		m.act("order","corn")
		m.act("lift",m.s.next-1)
		for i in 6: m.act("slot",promo,j+i)
	m.act("order","water")
	m.act("lift",m.s.next-1)
	for i in 6: m.act("slot",cooler,18+i)
	check(m.hand().items.size()==6 and m.act("drop",Vector3.ZERO),"keep half case of water")
	face(Vector3(-5.44,0,8.39),Vector3(-5.44,1.21,5.25))
	await photo("display")
	var nav:RID = game.get_world_3d().navigation_map
	for attempt in 90:
		if NavigationServer3D.map_get_closest_point(nav,Vector3(-8,0,-10)).z < -9.5: break
		await physics_frame
	for i in m.s.racks.size():
		var site:int = m.site_of(i)
		var end:Vector3 = L.RACKS[site]+Vector3(0,0,1.22)
		var path := NavigationServer3D.map_get_path(nav,L.ENTRANCE,end,true)
		check(path.size()>0 and path[-1].distance_to(end)<0.19,"route "+str(site)+" ends at "+str(path[-1] if path else Vector3.INF))
	check(m.act("open") and not m.act("install","reserve"),"open")
	game.change("tablet")
	tab.go(tab.BUILD)
	click("Section2")
	click("Install_till")
	check(m.staffed() and not m.act("hire") and m.s.stats.wages==18,"pay once")
	game.change("play")
	m.tick(0.1)
	m.s.delay = 500
	var id:int = m.s.guests.keys()[0]
	var guest:Dictionary = m.s.guests[id]
	guest.mess = false
	guest.wants = [{"sku":"corn","limit":11,"promo":true}]
	guest.want_index = 0
	for i in 850:
		game.crowd.advance(m,0.05)
		m.tick(0.05)
		if guest.mode=="paying": break
	check(guest.mode=="paying" and m.s.queue.is_empty() and game.crowd.recoveries==0,"route through display to cashier")
	for i in 12:
		game.crowd.advance(m,0.05)
		m.tick(0.05)
	face(Vector3(4.85,0,0.08),L.SECOND+Vector3.UP*1.43)
	await photo("cashier")
	game._command("save")
	game._command("continue")
	m = game.store
	var cash:int = m.s.cash
	m.tick(2)
	m.tick(2)
	check(m.s.cash==cash+11 and m.s.stats.staff_sales==1 and m.s.stats.promo_sales==1 and m.s.stats.wages==18,"reload during payment")
	check(m.operating_profit(m.s.stats)==-13 and m.delta(m.s.stats)==m.s.cash-4500,"profit and bank")
	for i in 450:
		game.crowd.advance(m,0.05)
		if m.s.guests.is_empty(): break
	check(m.act("close") and m.s.phase=="report","close after auto checkout")
	await photo("report")
	game._command("new",false)
	check(not game.world.fixtures.cart.visible and not game.world.rack_nodes[L.PROMO].body.collision_layer,"new game hides equipment")
	DirAccess.remove_absolute(SAVE)
	print("Upgrades: ",checks," checks, ",failures," failed")
	quit(1 if failures else 0)
