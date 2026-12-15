extends SceneTree
const L = preload("res://src/layout.gd")
const SAVE = "user://smoke-save.bin"
var game
var failed := 0
var count := 0

func check(ok:bool,what:String):
	count += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",what)

func _initialize():
	call_deferred("_test")

func face(pos:Vector3,at:Vector3):
	game.player.position = pos
	game.player.velocity = Vector3.ZERO
	var delta:Vector3 = at-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func press(physical_key:int):
	var e := InputEventKey.new()
	e.physical_keycode = physical_key
	e.pressed = true
	game._input(e)

func hold(code:Key,down:bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move_mouse():
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(30,-12)
	event.screen_relative = Vector2(90,-36)
	root.push_input(event)

func check_camera():
	var start:Vector3 = game.player.position
	var yaw:float = game.player.rotation.y
	var pitch:float = game.eye.rotation.x
	hold(KEY_W,true)
	move_mouse()
	for step in 8: await physics_frame
	check(game.player.position.distance_to(start)>0.1 and game.player.rotation.y<yaw and game.eye.rotation.x>pitch,
		"walk and look together")
	yaw = game.player.rotation.y
	press(KEY_TAB)
	move_mouse()
	await physics_frame
	check(game.player.rotation.y==yaw,"mouse does not turn while using tablet")
	press(KEY_TAB)
	move_mouse()
	check(game.player.rotation.y<yaw,"look resumes after tablet with W held")
	yaw = game.player.rotation.y
	hold(KEY_LEFT,true)
	for step in 8: await physics_frame
	hold(KEY_LEFT,false)
	hold(KEY_W,false)
	check(game.player.rotation.y>yaw,"keyboard look works during movement")
	game.player.position = start
	game.player.velocity = Vector3.ZERO
	game.player.rotation.y = 0.0
	game.eye.rotation.x = -0.09
	await physics_frame

func _test():
	game = load("res://main.tscn").instantiate()
	game.mouse_lock = false
	game.save_path = SAVE
	root.add_child(game)
	await physics_frame
	await physics_frame
	check(game.ui.screen=="menu" and game.menu_cam.current,"main scene")
	game._command("new",false)
	for step in 12: await physics_frame
	check(game.player.is_on_floor(),"player grounded")
	await check_camera()
	press(KEY_SPACE)
	for step in 5: await physics_frame
	check(game.player.position.y>0.1,"jump")
	press(KEY_ESCAPE)
	var frozen:Vector3 = game.player.position
	await physics_frame
	check(game.ui.screen=="pause" and game.player.position==frozen,"pause")
	press(KEY_ESCAPE)
	game.set_physics_process(false)
	var m = game.store
	m.rng.seed = 41
	check(game.eye.current and game.world.built==10 and game.inventory.products.meshes.size()==65,"shop")
	var visible_count := 0
	for batch in game.inventory.batches.values():
		visible_count += batch.visible_instance_count
	check(visible_count==m.metrics().count,"MultiMesh count")
	press(KEY_TAB)
	check(game.ui.screen=="tablet","open tablet")
	for i in 4:
		game.ui._tab(i)
	game.ui._tab(0)
	game._command("order","corn")
	check(m.s.cash==964 and game.inventory.floor_items.size()==2,"tablet to warehouse")
	press(KEY_TAB)
	check(game.ui.screen=="play","close tablet")
	await physics_frame
	var p:Vector3 = L.dock_point(11)
	face(p+Vector3(1.59,0,0),p+Vector3.UP*0.23)
	check(game.target.get("type")=="floor","aim at box")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._input(click)
	check(m.hand().get("box",false),"take shipment")
	face(L.RACKS[0]+Vector3(0,0,2.1),L.slot_point(0,3)+Vector3.UP*0.14)
	check(game.target.get("slot")==3 and game.inventory.ghost.visible,"snap target")
	press(KEY_R)
	game._input(click)
	game.inventory.animate(0.2,0)
	check(m.s.racks[0].angles[3]==0 and game.inventory.moving.is_empty(),"R does not rotate packages")
	check(m.s.racks[0].slots[3]=="corn" and m.hand().get("items",[]).size()==5,"place by ray")
	click.button_index = MOUSE_BUTTON_RIGHT
	game._input(click)
	check(m.hand().is_empty() and m.s.floor.size()==2,"right click put down")
	game.change("pause")
	game._command("save")
	game._command("continue")
	m = game.store
	m.rng.seed = 920
	check(game.ui.screen=="play" and m.s.cash==964 and m.s.racks[0].slots[3]=="corn","manual restore")
	var nav:RID = game.get_world_3d().navigation_map
	for step in 90:
		if NavigationServer3D.map_get_closest_point_owner(nav,L.ENTRANCE).is_valid(): break
		await physics_frame
	check(NavigationServer3D.map_get_closest_point_owner(nav,L.ENTRANCE).is_valid(),"navigation map ready")
	game._command("open")
	face(Vector3(8.7,0,4.35),L.COUNTER+Vector3.UP)
	check(game.target.get("type")=="till","till interaction")
	for keyboard in [false,true]:
		m.s.guests[900] = {"mode":"ready","cart":[{"sku":"corn","price":11},{"sku":"milk","price":12}],"scanned":0,"queue_wait":21.0}
		m.s.queue.append(900)
		if keyboard:
			game._command("save")
			game._command("continue")
			m = game.store
			check(m.queue_remaining()==7 and m.front().cart.size()==2,"restore mid-queue and retain locked prices")
		var before:int = m.s.cash
		click.button_index = MOUSE_BUTTON_LEFT
		for i in 3:
			if keyboard: press(KEY_E)
			else: game._input(click)
			if i==2: break
			check(m.s.cash==before and m.front().scanned==i+1 and not m.act("serve"),"one item per action, no early payment")
			if i==0 and keyboard:
				game._command("save")
				game._command("continue")
				m = game.store
				check(m.front().scanned==1 and game.world.register_total.text=="11 ₽","resume partial receipt")
		check(m.s.cash==before+23 and m.s.queue.is_empty() and m.s.guests[900].cart.is_empty(),"single payment via "+("E" if keyboard else "LMB"))
		m.s.guests.erase(900)
	m.rng.seed = 920
	var max_line := 0
	var visited := 0
	for i in 7200:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
		max_line = maxi(max_line,m.s.queue.size())
		visited = maxi(visited,m.s.guests.size())
		if i>1350 and i%7==0 and m.front():
			press(KEY_E)
		if m.s.phase=="report": break
	check(visited>=3 and max_line>=2,"navigation and queue")
	check(m.s.stats.sold>5 and m.s.cash==964+m.s.stats.revenue,"scan/pay")
	check(game.crowd.recoveries==0,"all routes without timeout")
	check(game.ui.screen=="report" and m.s.guests.is_empty(),"close and drain")
	game._command("continue")
	check(game.store.s.phase=="report" and game.store.s==m.s,"autosave")
	game._command("next")
	check(game.store.s.day==2 and game.ui.screen=="play","next day")
	game.change("tablet")
	game._command("rack")
	check(game.world.built==11 and game.store.s.racks.size()==11,"upgrade after sales")
	game._command("new",true)
	check(not game.world.rack_nodes[10].visual.visible and game.world.rack_nodes[10].body.collision_layer==0,"reset upgraded shop")
	game.store.tick(999.0)
	check(game.store.s.guests.is_empty(),"relax")
	# Keep aiming at the same shelf after the last front and rear spaces fill.
	var served:int = m.s.stats.visits
	m = game.store
	m.act("order","corn")
	m.act("lift",2)
	face(L.RACKS[0]+Vector3(0,0,2.1),L.slot_point(0,3)+Vector3.UP*0.14)
	click.button_index = MOUSE_BUTTON_LEFT
	for i in 3: game._input(click)
	var after_front:Dictionary = m.s.duplicate(true)
	game._input(click)
	check(m.s==after_front and m.hand().items.size()==3 and game.target.get("reason")=="row_full" and not game.inventory.ghost.visible,"extra click stays on the aimed row")
	check(m.act("deep"),"enable rear slots")
	for i in 3: game._input(click)
	check(not m.hand() and m.s.racks[0].slots.slice(24,30).count("corn")==3,"use rear spaces on same shelf")
	m.act("order","corn")
	m.act("lift",m.s.next-1)
	for i in 3: game._input(click)
	var after_rear:Dictionary = m.s.duplicate(true)
	game._input(click)
	check(m.s==after_rear and m.hand().items.size()==3 and game.target.get("reason")=="row_full","full double shelf")
	face(L.RACKS[0]+Vector3(0,0,2.1),L.slot_point(0,4+L.LANES)+Vector3.UP*0.14)
	check(game.ui.hud.prompt.alert.contains("рис"),"manual change of shelf warns about rice")
	game._input(click)
	check(m.s.racks[0].slots[10]=="corn","explicit placement on different row remains possible")
	DirAccess.remove_absolute(SAVE)
	print("Smoke: %d checks, %d failed, queue peak %d, recoveries %d, served %d" % [count,failed,max_line,game.crowd.recoveries,served])
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
