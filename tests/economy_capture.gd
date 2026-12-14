extends SceneTree

var game
const Rules = preload("res://src/shift_economy.gd")
const TEST_SAVE := "user://economy-capture.sav"

func _initialize():
	call_deferred("_capture")

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	game.mouse_lock = false
	game.save_path = TEST_SAVE
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var model = game.store
	for i in 4:
		Rules.register(model.s.stats,"milk","stock")
	for i in 2:
		Rules.register(model.s.stats,"honey","price")
	model.s.stats.revenue = 147
	model.s.stats.cost = 80
	model.s.stats.sold = 12
	model.s.stats.visits = 7
	model.s.cash += 147
	model._finish()
	await process_frame
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://build/visual")
	DirAccess.make_dir_recursive_absolute(out)
	var result := root.get_texture().get_image().save_png(out.path_join("economy-report.png"))
	DirAccess.remove_absolute(TEST_SAVE)
	game.queue_free()
	await process_frame
	quit(0 if result==OK else 1)
