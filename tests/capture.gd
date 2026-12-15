extends SceneTree

# Optional visual regression run. Requires a graphical display with OpenGL 3.
const L = preload("res://src/layout.gd")
var game

func _initialize():
	call_deferred("_capture")

func photo(file:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if game.ui.screen=="play" and game.world.register_time.text!=game.ui.hud.hours:
		push_error("Register and HUD clocks differ in "+file)
		failed = true
	var result := image.save_png("res://build/visual/"+file+".png")
	print(file," ",error_string(result))
	if result != OK: failed = true

func face(p:Vector3,at:Vector3):
	game.player.position = p
	var delta:Vector3 = at-(p+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game = load("res://main.tscn").instantiate()
	game.mouse_lock = false
	game.save_path = "user://capture-test.sav"
	root.add_child(game)
	await physics_frame
	await physics_frame
	await photo("menu")
	game._command("new",false)
	game.set_physics_process(false)
	game.ui.toast.hide()
	game._aim()
	await photo("store")
	game.change("tablet")
	if game.ui.tablet.slide and game.ui.tablet.slide.is_running(): game.ui.tablet.slide.custom_step(1)
	await process_frame
	await photo("tablet")
	game.ui.tablet._open_district()
	game.ui.tablet._trends(true)
	await photo("market")
	game.ui.tablet.go(game.ui.tablet.WEB)
	await photo("suppliers")
	game.ui._tab(1)
	await photo("price")
	game.ui._tab(2)
	await photo("upgrades")
	game.change("pause")
	game.change("settings")
	await photo("settings")
	game.change("play")
	var m = game.store
	m.rng.seed = 132
	m.act("order","corn")
	m.act("order","rice")
	m.act("order","milk")
	await physics_frame
	game.ui.toast.hide()
	face(Vector3(6.76,0,-9.6),Vector3(3.13,0.44,-10.65))
	await photo("dock")
	m.act("lift",2)
	game.inventory.animate(0.25,0)
	face(Vector3(-7.05,0,3.54),L.slot_point(0,4)+Vector3.UP*0.154)
	await create_timer(0.42).timeout
	await photo("stock")
	for i in 3: game.interact(false)
	game.inventory.animate(0.35,0)
	game._aim()
	await photo("row-full")
	m.act("drop",Vector3(1,0,-10))
	var nav:RID = game.get_world_3d().navigation_map
	for attempt in 240:
		if NavigationServer3D.map_get_closest_point_owner(nav,L.ENTRANCE).is_valid(): break
		await physics_frame
	if not NavigationServer3D.map_get_closest_point_owner(nav,L.ENTRANCE).is_valid():
		push_error("Shop navigation not ready")
		quit(1)
		return
	m.act("open")
	for i in 1560:
		m.tick(1.0/30)
		game.world.set_minutes(int(m.s.minutes))
		game.crowd.advance(m,1.0/30)
	game.ui.toast.hide()
	face(Vector3(5.05,0,7.85),Vector3(2.31,1.11,1.21))
	await photo("queue")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	await photo("checkout")
	face(Vector3(6.08,0,5.84),Vector3(5.4,1.386,3.8))
	await photo("customers")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	m.act("close")
	for i in 1700:
		m.tick(1.0/30)
		game.world.set_minutes(int(m.s.minutes))
		game.crowd.advance(m,1.0/30)
		if m.front() and not m.act("scan"): m.act("pay")
		if m.s.phase=="report": break
	game.ui.toast.hide()
	await photo("report")
	game._command("next")
	game.change("tablet")
	if game.ui.tablet.slide: game.ui.tablet.slide.custom_step(1)
	game.ui.tablet._open_district()
	game.ui.tablet._trends(true)
	await photo("daytwo")
	fill(["cup","wash","robot","bear","pot","glass","duck","car"])
	await photo("departments")
	face(Vector3(0.7,0,-4.2),Vector3(0.7,1.24,-7.12))
	await photo("freezers")
	face(Vector3(-6.43,0,4.02),Vector3(-6.43,1.132,1.46))
	await photo("aisle")
	fill(["corn","rice","pasta","beans","honey","cocoa","orange","lime"])
	await photo("groceries")
	fill(["milk","cola","berry","water","soft","soap","powder","foam"])
	await photo("liquids")
	fill(["flask","bowl","light","towel","ball","pyramid","robot","car"])
	await photo("home")
	game._command("new",false)
	game.ui.toast.hide()
	face(Vector3(-5.211,0,3.461),Vector3(-6.991,3.19,1.31))
	await photo("detail")
	face(Vector3(-8.253,0,-0.75),Vector3(-6.991,3.19,1.31))
	await photo("reverse")
	face(Vector3(0.19,0,3.13),Vector3(1.76,3.13,1.31))
	await photo("drinks")
	face(Vector3(-0.2,0,-3.95),Vector3(-2.41,3.21,-7.521))
	await photo("brand")
	face(Vector3(4.35,0,6.83),Vector3(6.88,2.42,4.35))
	await photo("till_sign")
	await delivery_and_till()
	DirAccess.remove_absolute(game.save_path)
	quit(1 if failed else 0)

var failed := false

func assert_command(ok:bool):
	if not ok:
		failed = true
		push_error("Could not fill display racks")

func fill(items:Array):
	game._command("new",true)
	var m = game.store
	m.act("rack")
	m.act("rack")
	for row in items.size():
		var sku:String = items[row]
		assert_command(m.act("order",sku))
		assert_command(m.act("lift",m.s.next-1))
		for col in 6:
			assert_command(m.act("slot",10+floori(row/4.0),row%4*6+col))
		if m.hand(): assert_command(m.act("drop",Vector3.ZERO))
	game.ui.toast.hide()
	face(Vector3(-6,0,-4.23),Vector3(-6,1.15,-7.12))

func delivery_and_till():
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	game.change("tablet")
	var tab = game.ui.tablet
	if tab.slide: tab.slide.custom_step(1)
	tab.go(tab.WEB)
	assert_command(m.act("basket","water",1))
	assert_command(m.act("basket","wheat",1))
	game.ui.toast.hide()
	tab._cart(true)
	await photo("basket")
	tab._buy()
	game.ui.toast.hide()
	await photo("delivered")
	game.change("play")
	await physics_frame
	face(Vector3(5.72,0,-10.03),Vector3(4.44,0.27,-11.28))
	await photo("shipment")
	face(Vector3(6.52,0,-11.16),L.MOP_STAND+Vector3.UP*1.03)
	await photo("station")
	game.interact(true)
	face(Vector3(6.52,0,-11.16),Vector3(4.5,0.44,-11.28))
	await photo("held-mop")
	assert_command(m.act("return_mop"))
	game.ui.toast.hide()
	face(Vector3(-7.05,0,3.54),L.slot_point(0,4)+Vector3.UP*0.154)
	for id in [2,3]:
		assert_command(m.act("lift",id))
		game._aim()
		game.inventory.animate(0.35,0)
		await create_timer(0.42).timeout
		await photo(m.hand().items[0])
		assert_command(m.act("drop",Vector3(1,0,-10)))
	assert_command(m.act("open"))
	m.s.guests[90] = {"id":90,"pos":L.queue_point(0),"style":7,"mode":"ready","cart":[{"sku":"corn","price":11},{"sku":"wheat","price":8},{"sku":"water","price":6}],"scanned":0,"queue_wait":1.0}
	m.s.queue.append(90)
	game._sync()
	for i in 12: game.crowd.advance(m,0.05)
	face(Vector3(9.08,0,4.35),L.COUNTER+Vector3.UP*1.2)
	game.interact(false)
	game.inventory.animate(0.35,0)
	await photo("scanning")
	game.interact(true)
	game.interact(false)
	game.inventory.animate(0.35,0)
	for i in 16: game.crowd.advance(m,0.05)
	await photo("payment")
