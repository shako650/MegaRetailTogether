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
	await photo("menu")
	game._command("new",false)
	game.set_physics_process(false)
	game.ui.toast.hide()
	game._aim()
	await photo("store")
	game.change("tablet")
	await photo("tablet")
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
	m.act("order","mix")
	m.act("order","milk")
	await physics_frame
	game.ui.toast.hide()
	face(Vector3(6.76,0,-9.6),Vector3(3.13,0.44,-10.65))
	await photo("dock")
	m.act("lift",2)
	game.inventory.animate(0.25,0)
	face(Vector3(-7.05,0,3.54),L.slot_point(0,4)+Vector3.UP*0.154)
	await photo("stock")
	m.act("drop",Vector3(1,0,-10))
	m.act("open")
	for i in 1560:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
	game.ui.toast.hide()
	face(Vector3(5.05,0,7.85),Vector3(2.31,1.11,1.21))
	await photo("queue")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	await photo("checkout")
	for id in m.s.queue:
		if m.s.guests[id].has("queue_wait"):
			m.s.guests[id].queue_wait = 21.0
	await photo("checkout-urgent")
	if m.front(): m.act("checkout")
	if m.s.queue:
		var waiting:Dictionary = m.s.guests[m.s.queue.front()]
		waiting.queue_wait = 27.9
		m.tick(0.2)
	face(Vector3(6.08,0,5.84),Vector3(5.4,1.386,3.8))
	await photo("customers")
	face(Vector3(8.9,0,4.52),L.COUNTER+Vector3.UP*1.12)
	m.act("close")
	for i in 1700:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
		if m.front(): m.act("checkout")
		if m.s.phase=="report": break
	game.ui.toast.hide()
	await photo("report")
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
	game.ui.toast.hide()
	face(Vector3(-6,0,-4.23),Vector3(-6,1.15,-7.12))
