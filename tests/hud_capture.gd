extends SceneTree
# One simulation per scene. No movement, payments or clock ticks between
# adjacent A/B/C captures. These images are the original viewport output.
const L = preload("res://src/layout.gd")
var game
var failed := false
var out := "res://build/hud/"

func _initialize():
	call_deferred("_capture")

func _view(p:Vector3,at:Vector3):
	game.player.position = p
	var delta:Vector3 = at-(p+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func _photo(file:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(out+file+".png")!=OK: failed = true
	print(file," ",image.get_size())

func _series(title:String):
	game.ui.toast.hide()
	for i in 3:
		game.ui.hud.sync(game.store,i)
		game._aim()
		await _photo(title+"_"+"abc"[i])

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	game = load("res://main.tscn").instantiate()
	game.mouse_lock = false
	game.save_path = "user://hud-visual-test.sav"
	root.add_child(game)
	await physics_frame
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.rng.seed = 132
	_view(Vector3(-2.2,0,6.7),Vector3(-2.2,1.22,1.36))
	await _series("hall")
	_view(Vector3(-5.65,0,3.98),L.slot_point(0,14)+Vector3.UP*0.16)
	await _series("shelf")
	m.act("order","corn")
	m.act("order","rice")
	m.act("order","milk")
	await physics_frame
	var p:Vector3 = m.s.floor[1].pos
	_view(p+Vector3(1.63,0,1.1),p+Vector3.UP*0.2)
	await _series("dock")
	m.act("lift",2)
	game.inventory.animate(0.25,0)
	_view(Vector3(-7.05,0,3.54),L.slot_point(0,4)+Vector3.UP*0.154)
	await _series("stock")
	_view(Vector3(-5.61,0,3.6),L.slot_point(1,10)+Vector3.UP*0.16)
	await _series("wrong")
	m.act("drop",Vector3(1,0,-10))
	if OS.get_environment("SHORT")=="1":
		quit(1 if failed else 0)
		return
	var nav:RID = game.get_world_3d().navigation_map
	for attempt in 240:
		if NavigationServer3D.map_get_closest_point_owner(nav,L.ENTRANCE).is_valid(): break
		await physics_frame
	m.act("open")
	for i in 1560:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
	if m.s.queue.is_empty() or m.front().cart.size()<2:
		push_error("Missing checkout fixture")
		quit(1)
		return
	game.world.set_minutes(int(m.s.minutes))
	_view(Vector3(5.05,0,7.85),Vector3(2.31,1.11,1.21))
	await _series("queue")
	_view(Vector3(8.99,0,4.74),L.COUNTER+Vector3.UP*1.12)
	m.act("scan")
	await _series("scan")
	while m.act("scan"): pass
	await _series("pay")
	_view(Vector3(4.05,0,-3.18),Vector3(4.01,3.71,-7.51))
	await _photo("clock")
	game.change("pause")
	game.change("settings")
	await _photo("settings")
	game.change("tablet")
	if game.ui.tablet.slide and game.ui.tablet.slide.is_running(): game.ui.tablet.slide.custom_step(1)
	await process_frame
	game.ui._tab(3)
	await _photo("stats")
	quit(1 if failed else 0)
