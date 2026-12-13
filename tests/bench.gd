extends SceneTree

func _initialize():
	call_deferred("_run")

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("An OpenGL display is required")
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	game.mouse_lock = false
	root.add_child(game)
	game._command("new",false)
	game.set_physics_process(false)
	game.ui.toast.hide()
	game._aim()
	for i in 6: await RenderingServer.frame_post_draw
	var ms := []
	var begin := Time.get_ticks_usec()
	var prev := begin
	for i in 24:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		ms.append((now-prev)/1000.0)
		prev = now
	ms.sort()
	print("BENCH ",root.size," fps=",24e6/(prev-begin)," median ms=",ms[12]," p95=",ms[22]," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
