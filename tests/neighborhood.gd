extends SceneTree
const Till = preload("res://tests/till.gd")
const Store = preload("res://src/store.gd")
const L = Store.Layout
const SAVE = "user://neighborhood-test.sav"
var game
var failures := 0

func _initialize():
	call_deferred("_test")

func check(ok:bool,what:String):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func face(pos:Vector3,at:Vector3):
	game.player.position = pos
	var delta:Vector3 = at-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func press(id:String):
	var button = game.ui.tablet.screen.get_node_or_null(id)
	check(button is Button and not button.disabled,"button "+id)
	if button: button.pressed.emit()

func photo(name:String):
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/visual/14-"+name+".png")==OK,name)

func _test():
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.act("open")
	m.act("close")
	game._command("next")
	check(game.weather.rain.visible,"rain forecast")
	m.act("install","cooler")
	m.act("order","latte")
	game.change("tablet")
	var tab = game.ui.tablet
	if tab.slide: tab.slide.custom_step(1)
	tab.go(tab.BUILD)
	press("Plan")
	press("Site0")
	await photo("plan")
	press("Site10")
	check(m.site_of(0)==10 and not game.world.rack_nodes[0].visual.visible and game.world.rack_nodes[10].body.collision_layer==1,"move fixtures")
	press("Site1")
	press("Site2")
	check(m.site_of(1)==2 and m.site_of(2)==1 and not m.act("relocate",1,8),"swap and fixed cold cabinets")
	game._command("save")
	game._command("continue")
	m = game.store
	check(m.site_of(0)==10 and m.site_of(1)==2 and m.site_of(2)==1,"save layout")
	await physics_frame
	await physics_frame
	var nav:RID = game.get_world_3d().navigation_map
	var end:Vector3 = L.RACKS[10]+Vector3(0,0,1.22)
	var path := NavigationServer3D.map_get_path(nav,L.ENTRANCE,end,true)
	check(path.size()>0 and path[-1].distance_to(end)<0.19,"route to moved rack")
	check(NavigationServer3D.map_get_closest_point(nav,L.RACKS[0]).distance_to(L.RACKS[0])<0.2,"vacated area")
	check(m.act("slot",0,1) and not m.act("turn") and m.act("slot",0,5),"fixed pack")
	face(L.RACKS[10]+Vector3(0,0,2.1),m.slot_pos(0,2)+Vector3.UP*0.16)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_R
	event.pressed = true
	game._input(event)
	game.inventory.animate(0.3,0)
	check(m.s.racks[0].slots[1]=="corn" and m.s.racks[0].slots[5]=="" and m.s.racks[0].angles[2]==0,"ray and straighten")
	await photo("shelf")
	m.act("open")
	check(not m.act("relocate",1,0),"lock plan during shift")
	for i in 2: m._footprints()
	m.tick(0.1)
	m.s.delay = INF
	check(m.s.mud.size()==1,"rain tracks")
	for i in 1200:
		game.crowd.advance(m,0.05)
		if m.front(): break
	check(m.front() and game.crowd.recoveries==0,"checkout after move")
	Till.finish(m)
	for i in 500:
		game.crowd.advance(m,0.05)
		if not m.s.guests: break
	m.s.minutes = 1130
	game.weather.update_day(game.world,m.s,1)
	game.world.set_minutes(1130)
	face(Vector3(1.3,0,4.7),Vector3(2,1.6,10))
	await photo("rain")
	await physics_frame
	var at:Vector3 = m.s.mud[0]
	face(at-Vector3(0,0,1.38),at+Vector3.UP*0.026)
	await photo("mud")
	game.interact(true)
	check(m.s.mud and game.ui.locator.item.get("type")=="mop_stand","guide to warehouse before wiping")
	face(L.MOP_STAND+Vector3.BACK*1.65,L.MOP_STAND+Vector3.UP)
	game.interact(false)
	check(m.s.mop_owner==1 and not game.world.parked_mop.visible and game.inventory.held_mop.visible,"pick up mop via ray")
	face(at-Vector3(0,0,1.38),at+Vector3.UP*0.026)
	game.interact(true)
	check(not m.s.mud and game.inventory.mop and game.inventory.mop.visible,"mop via ray")
	await photo("mop")
	face(L.MOP_STAND+Vector3.BACK*1.65,L.MOP_STAND+Vector3.UP)
	game.interact(true)
	check(not m.s.mop_owner and game.world.parked_mop.visible,"return mop")
	m.act("close")
	game._command("next")
	check(m.s.day==3,"third day")
	game.change("tablet")
	if tab.slide: tab.slide.custom_step(1)
	await photo("home")
	press("District")
	press("Mark_milk")
	check(m.retail("milk")==9 and tab.local_page,"markdown in district")
	await photo("district")
	tab.go(tab.PRICES)
	press("Group1")
	await photo("prices")
	press("Deal_milk")
	check(m.retail("milk")==11,"restore normal price")
	tab.go(tab.WEB)
	await photo("supplier")
	game.change("play")
	m.act("open")
	m.act("close")
	await photo("report")
	check(m.s.stats.waste>0 and m.s.history.back().waste==m.s.stats.waste,"write-offs")
	DirAccess.remove_absolute(SAVE)
	print("Neighborhood scene: ",failures," failed")
	quit(1 if failures else 0)
