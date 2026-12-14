extends SceneTree

const Layout = preload("res://src/layout.gd")
const OUT = "res://build/quick/"
var game
var failed := false

func _initialize():
	call_deferred("_capture")

func shoot(name:String):
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(OUT+name+".png")!=OK: failed = true

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	game = load("res://main.tscn").instantiate()
	game.settings_path = "user://quick-capture.cfg"
	game.save_path = "user://quick-capture.sav"
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	game._command("open")
	var m = game.store
	m.s.delay = 500.0
	game.player.position = Vector3(8.7,0,4.35)
	var delta:Vector3 = Layout.COUNTER+Vector3.UP-game.eye.global_position
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	m.s.guests[90] = {"id":90,"mode":"ready","cart":[{"sku":"corn","price":11},{"sku":"milk","price":13}],"scanned":0,"queue_wait":21.0}
	m.s.queue.append(90)
	game._sync()
	game._aim()
	await shoot("warning")
	game._command("close")
	m.tick(7.0)
	m.arrived(90)
	m.tick(0.1)
	m.s.stats.demand = {"stock":{"corn":3},"price":{"milk":2},"picked":{}}
	game.change("report")
	await shoot("summary")
	game.change("tablet")
	var tab = game.ui.tablet
	tab.slide.custom_step(1)
	tab.go(tab.REPORT)
	await shoot("reports")
	tab._show_replenishment(true)
	await shoot("replenishment")
	tab.go(tab.WEB)
	await shoot("forecast")
	quit(1 if failed else 0)
