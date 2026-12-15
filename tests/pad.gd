extends SceneTree
var game
var tab
var out := "res://build/pad/"
var failed := false

func _initialize():
	call_deferred("_capture")

func shoot(file:String):
	game.ui.toast.hide()
	if tab.slide and tab.slide.is_running(): tab.slide.custom_step(1)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(out+file+".png")!=OK: failed = true
	for item in tab.screen.get_children():
		if item is Label and item.visible and item.autowrap_mode==TextServer.AUTOWRAP_OFF:
			var width:float = item.get_theme_font("font").get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.get_theme_font_size("font_size")).x
			if width>item.size.x+1:
				printerr("OVERFLOW ",file," ",item.text," ",width,"/",item.size.x)
				failed = true
	print(file," ",image.get_size())

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	game = load("res://main.tscn").instantiate()
	game.settings_path = "user://tablet-visual-settings.cfg"
	game.mouse_lock = false
	game.save_path = "user://tablet-visual.sav"
	root.add_child(game)
	await physics_frame
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	game.change("tablet")
	tab = game.ui.tablet
	var m = game.store
	m.rng.seed = 132
	await shoot("home")
	tab.go(tab.WEB)
	await shoot("browser")
	game._command("basket","corn",2)
	game._command("basket","lime",1)
	game._command("basket","rice",1)
	tab._cart(true)
	await shoot("cart")
	tab._buy()
	tab.go(tab.MAIL)
	await shoot("mail")
	if OS.get_environment("SHORT")=="1":
		quit(1 if failed else 0)
		return
	game._command("advertise","corn")
	tab.go(tab.BUILD)
	await shoot("build")
	game._command("unlock",2)
	tab.go(tab.PRICES)
	await shoot("prices")
	tab.go(tab.PAPER)
	await shoot("paper")
	for i in [1,2]:
		game.prefs.wall = i
		tab.go(tab.HOME)
		await shoot("home%d" % i)
	game.prefs.wall = 0
	game.change("play")
	m.act("slot",0,0)
	m.act("slot",1,10)
	m.act("slot",0,1)
	m.act("drop",Vector3(-1,0,4))
	game.change("tablet")
	tab.go(tab.CARE)
	if m.chores().size()!=2: failed = true
	await shoot("care")
	tab._stocking(true)
	await shoot("supply")
	tab._stocking(false)
	game._command("locate",m.chores()[0])
	game._aim()
	await shoot("locator")
	var nav:RID = game.get_world_3d().navigation_map
	for i in 240:
		if NavigationServer3D.map_get_closest_point_owner(nav,preload("res://src/layout.gd").ENTRANCE).is_valid(): break
		await physics_frame
	game._command("open")
	for frame in 2260:
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
		if frame%12==0 and m.front() and not m.act("scan"): m.act("pay")
	if m.s.stats.visits<1: failed = true
	print("SALES ",m.s.stats.visits," ",m.s.stats.revenue," ",m.s.stats.cost," ",m.s.cash)
	game.change("tablet")
	tab.go(tab.BANK)
	await shoot("bank")
	tab.go(tab.REPORT)
	await shoot("report")
	tab.go(tab.HOME)
	await shoot("open")
	game._command("close")
	for frame in 4200:
		if m.s.phase=="report": break
		m.tick(1.0/30)
		game.crowd.advance(m,1.0/30)
		if frame%12==0 and m.front() and not m.act("scan"): m.act("pay")
	if m.s.phase!="report":
		printerr("Missing end of day report")
		quit(1)
		return
	await shoot("summary")
	game._command("next")
	game.change("tablet")
	tab.go(tab.BANK)
	tab._period_go(1)
	await shoot("history")
	game._command("locate",m.supplies()[1])
	m.act("lift",2)
	game.inventory.animate(0.25,0)
	var marker:Dictionary = game.ui.locator.item
	if not marker or marker.type!="fill":
		quit(1)
		return
	game.player.position = marker.point+Vector3(-0.2,-marker.point.y,2.4)
	game.player.rotation.y = 0.0
	game.eye.rotation.x = asin((marker.point-game.eye.global_position).normalized().y)
	game._aim()
	await shoot("guide")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
