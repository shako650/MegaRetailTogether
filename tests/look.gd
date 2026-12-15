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

	game._command("new",false)
	game.set_physics_process(false)
	game.ui.toast.hide()
	game._aim()
	var m = game.store
	m.rng.seed = 132
	m.act("order","corn")
	m.act("order","rice")
	m.act("order","milk")
	await physics_frame
	game.ui.toast.hide()
	face(Vector3(6.76,0,-9.6),Vector3(3.13,0.44,-10.65))

	m.act("lift",2)
	game.inventory.animate(0.25,0)
	face(Vector3(-7.05,0,3.54),L.slot_point(0,4)+Vector3.UP*0.154)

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
	if m.s.queue.is_empty() or m.s.queue.front()!=6:
		push_error("Regular missing from checkout")
		quit(1)
		return
	game.ui.toast.hide()
	face(Vector3(5.05,0,7.85),Vector3(2.31,1.11,1.21))
	await photo("queue")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	await photo("checkout")
	face(Vector3(6.08,0,5.84),Vector3(5.4,1.386,3.8))
	await photo("customers")
	game.ui.hide()
	game.eye.fov = 34
	face(Vector3(6.18,0,5.32),Vector3(5.32,1.414,4.271))
	await photo("regular")
	game.eye.fov = 72
	game.ui.show()
	for step in 360:
		game.crowd.advance(m,1.0/30)
		var actor = game.crowd.bodies[7].node
		if actor.watch_gaze>0.98: break
	face(Vector3(4.024,0,4.732),Vector3(5.4,1.303,3.193))
	await photo("watch")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	m.act("scan")
	game._aim()
	await photo("scan")
	m.act("scan")
	game._aim()
	for i in 25: game.crowd.advance(m,1.0/30)
	await photo("pay")
	face(Vector3(6.08,0,5.84),Vector3(5.4,1.386,3.8))
	await photo("card")
	face(Vector3(4.035,0,5.812),Vector3(5.446,1.223,3.687))
	await photo("pair")
	game.ui.hide()
	game.eye.fov = 36
	face(Vector3(5.772,0,3.127),Vector3(6.113,1.374,4.226))
	await photo("reader")
	face(Vector3(6.24,0,5.438),Vector3(6.12,1.358,4.224))
	await photo("payment")
	var reader:Vector3 = L.COUNTER+Vector3(-0.556,1.339,-0.417)
	if game.crowd.bodies[6].node.bank_card.global_position.distance_to(reader)>0.042:
		failed = true
		push_error("Hand too far from card reader")
	print("Queue ",m.s.queue," buyer ",game.crowd.bodies[6].node.position)
	print("Hand ",game.crowd.bodies[6].node.bank_card.global_position," terminal ",L.COUNTER+Vector3(-0.556,1.339,-0.417))
	if not m.act("pay"):
		push_error("First payment failed")
		quit(1)
		return
	for step in 360:
		game.crowd.advance(m,1.0/30)
		if m.front() and m.front().id==7 and game.crowd.bodies[7].node.watch_gaze>0.98:
			break
	if not m.front() or m.front().id!=7:
		push_error("Watch customer missing")
		quit(1)
		return
	var buyer = game.crowd.bodies[7].node
	print("Watch at till ",buyer.position," ",buyer.watch_gaze," ",m.front().cart)
	if not is_equal_approx(buyer.minute_hand.rotation.z,PI/2-TAU*fposmod(m.s.minutes,60)/60):
		push_error("Watch time does not match the store")
		failed = true
	if buyer.watch_gaze<0.98 or m.front().cart.size()!=2: failed = true
	game.eye.fov = 72
	game.ui.toast.hide()
	game.ui.show()
	face(Vector3(8.37,0,4.52),Vector3(5.408,1.24,4.21))
	await photo("cashier")
	game.ui.hide()
	game.eye.fov = 33
	face(Vector3(6.52,0,5.27),Vector3(5.503,1.488,4.23))
	await photo("hurry")
	game.eye.fov = 36
	face(Vector3(5.084,0.28,5.28),Vector3(5.587,1.512,4.281))
	await photo("dial")
	for step in 40: game.crowd.advance(m,1.0/30)
	face(Vector3(6.585,0.047,4.066),Vector3(5.421,1.52,4.298))
	await photo("waiting")
	for item in m.front().cart:
		if not m.act("scan"): failed = true
	for step in 25: game.crowd.advance(m,1.0/30)
	face(Vector3(6.18,0.015,5.556),Vector3(5.995,1.471,4.245))
	await photo("quickpay")
	print("Card gap ",buyer.bank_card.global_position.distance_to(reader))
	if buyer.watch_lift>0.02 or buyer.bank_card.global_position.distance_to(reader)>0.044:
		failed = true
	if not m.act("pay"): failed = true
	quit(1 if failed else 0)

var failed := false
