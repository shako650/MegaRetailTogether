extends SceneTree
const Till = preload("res://tests/till.gd")
const Store = preload("res://src/store.gd")
const L = Store.Layout
const SAVE = "user://own-store-test.sav"
var game
var tab
var failures := 0

func _initialize():
	call_deferred("_test")

func check(ok:bool,what:String):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func press(id:String):
	var button = tab.screen.get_node_or_null(id)
	check(button is Button and not button.disabled,"button "+id)
	if button: button.pressed.emit()

func face(pos:Vector3,at:Vector3):
	game.player.position = pos
	var delta:Vector3 = at-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func photo(name:String):
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/visual/15-"+name+".png")==OK,name)

func _test():
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.s.cash = 4200
	game.change("tablet")
	tab = game.ui.tablet
	if tab.slide: tab.slide.custom_step(1)
	tab.go(tab.BANK)
	press("Bills")
	await photo("bank")
	press("Borrow")
	check(m.s.cash==4800,"loan via UI")
	tab.go(tab.BUILD)
	press("Section4")
	await photo("departments")
	for i in range(6,11): press("Dept%d" % i)
	press("Section6")
	press("Finish_walls_1")
	press("Finish_floor_1")
	press("Finish_lights_1")
	press("Deep")
	await photo("interior")
	check(m.capacity()==48 and game.world.strips.size()==8,"new lights and shelf depth")
	tab.go(tab.WEB)
	press("Group7")
	await photo("supplier")
	press("Suggest")
	check(tab.cart and m.s.basket and m.quote(m.s.basket).boxes<=11,"autofill")
	m.act("clear_basket")
	tab.go(tab.BUILD)
	press("Upgrade0")
	press("Upgrade0")
	press("Section1")
	press("Install_bays")
	press("Section2")
	press("Install_till")
	check(not m.act("install","wing"),"wing needs adjoining hall")
	press("Install_sales")
	press("Install_wing")
	check(m.regular_count()==12 and m.s.racks.size()==16,"four extra shelves")
	await physics_frame
	await physics_frame
	var nav:RID = game.get_world_3d().navigation_map
	for site in [16,17]:
		var end:Vector3 = L.RACKS[site]+Vector3(0,0,1.22)
		var path := NavigationServer3D.map_get_path(nav,L.ENTRANCE,end,true)
		check(path.size()>0 and path[-1].distance_to(end)<0.19,"route into new wing")
	press("Section5")
	for key in ["loader","clean","stock","cashier"]: press("Book_"+key+"_0")
	press("Train_stock")
	await photo("staff")
	game.change("play")
	var before:int = m.s.cash
	var stocks := ["baton","croissant","apple","mandarin","yogurt","chips","pizza","chocolate"]
	for i in stocks.size():
		var sku:String = stocks[i]
		check(m.act("order",sku) and m.act("lift",m.s.next-1),"unpack "+sku)
		var r:int = m.rack_index(16+i/4)
		for j in 6:
			check(m.act("slot",r,i%4*6+j),"shelf")
	check(m.s.cash<before and game.inventory.fittings.size()==5,"five types of fittings")
	for i in 2: await physics_frame
	face(Vector3(-13.62,0,-9.25),Vector3(-13.62,1.33,-12.6))
	await photo("aisle")
	face(Vector3(-15.08,0,-10.75),Vector3(-15.08,1.13,-12.65))
	await photo("fresh")
	face(Vector3(-12.16,0,-10.75),Vector3(-12.16,1.15,-12.65))
	await photo("packs")
	face(Vector3(-2.2,0,6.7),Vector3(-1,1.01,0))
	await photo("decor")
	face(Vector3(-7.45,0,3.2),L.slot_point(0,6)+Vector3.UP*0.18)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_G
	event.pressed = true
	game._input(event)
	check(game.moving_site==0,"select in first person")
	face(Vector3(-7.5,0,2.52),Vector3(-7.5,1.1,-0.5))
	check(game.target.get("ok",false) and game.inventory.frame_material.no_depth_test,"valid preview through shelving")
	await photo("grid")
	game.interact(false)
	check(m.site_at(0)==Vector3(-7.5,0,-0.5),"move by click")
	await physics_frame
	await physics_frame
	check(game.world.rack_nodes[0].body.position.x==-7.5,"collision follows")
	face(Vector3(-7.5,0,1.56),m.slot_pos(0,0)+Vector3.UP*0.19)
	check(game.target.get("id",-1)==0 and not game.inventory.frame_material.no_depth_test,"new ray")
	check(m.act("order","corn") and m.act("lift",m.s.next-1),"hold carton")
	game.inventory.animate(0.3,0)
	face(Vector3(-7.5,0,1.56),m.slot_pos(0,2)+Vector3.UP*0.15)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	await process_frame
	check(game.inventory.lids.size()==2,"opening flaps")
	await photo("box")
	for i in 7:
		game._aim()
		game._repeat_place(0.4)
	mouse = mouse.duplicate()
	mouse.pressed = false
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	check(not m.hand() and m.s.racks[0].slots.count("corn")==9,"held click fills second layer")
	if m.hand(): m.act("drop",Vector3.ZERO)
	check(m.act("order","milk") and m.act("order","corn"),"staff supplies")
	check(m.act("open"),"start work")
	m.s.delay = INF
	var loader_seen := false
	for i in 900:
		m.tick(0.05)
		game.crew.advance(m,0.05,game.inventory.products.meshes.crate)
		if i==60:
			game._command("save")
			game._command("continue")
			m = game.store
		var worker:Dictionary = m.s.stats.shifts.loader
		if not loader_seen and worker.job.get("carrying",false) and worker.pos.x>3 and worker.pos.x<5 and worker.pause<=0:
			loader_seen = true
			face(worker.pos+Vector3(1.7,0,1.95),worker.pos+Vector3(0,1.05,0))
			await photo("warehouse")
	for key in ["stock","loader","clean"]:
		var shift:Dictionary = m.s.stats.shifts[key]
		print(key," work ",shift.work)
		check(shift.work>0,"worker "+key)
	m.act("close")
	check(m.s.stats.wages==62 and m.s.stats.energy==13 and m.s.stats.rent==22,"costs")
	await photo("report")
	await full_store()
	DirAccess.remove_absolute(SAVE)
	print("Own store scene: ",failures," failed")
	quit(1 if failures else 0)


# Force a trip into the far wing with all eighteen displays occupied.
func full_store():
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.s.cash = 10000
	m.act("rack")
	m.act("rack")
	for k in ["sales","wing","promo","cooler","bays","door","till"]: m.act("install",k)
	for i in [2,3,4,6,7,8,9,10]: m.act("unlock",i)
	m.act("deep")
	for r in m.s.racks.size():
		var sku:String = "water" if m.site_of(r)==13 else ("baton" if m.site_of(r)>=16 else "rice")
		for i in m.capacity():
			m._remove(r,i)
		for i in m.capacity():
			m._put(r,i,sku,0)
	m.changed.emit()
	await physics_frame
	await physics_frame
	var total:int = m.metrics().count
	m.act("open")
	m.s.delay = INF
	var g := {"id":100,"pos":Vector3(2,0,10.6),"target":Vector3(2,0,7.3),"mode":"enter","cart":[],"goal":1,"scanned":0,"slot":0,"rack":0,"mess":false,"wants":[{"sku":"baton","limit":40}],"want_index":0}
	m.s.guests[100]=g
	var west := false
	for i in 2000:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
		if g.pos.x < -11: west = true
		if m.front(): Till.finish(m)
		if m.s.guests.is_empty(): break
	check(total==864 and m.metrics().count==863,"full capacity and inventory after sale")
	check(west and game.crowd.recoveries==0 and m.s.stats.sold==1 and m.s.guests.is_empty(),"wing to till to exit")
