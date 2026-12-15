extends SceneTree
const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const SAVE = "user://care-test.sav"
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

func photo(name:String):
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/visual/13-"+name+".png")==OK,name)

func _test():
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	m.act("order","corn")
	m.act("lift",2)
	for i in 6:
		var spot:Dictionary = m.facing("corn",Vector3.ZERO)
		check(m.act("slot",spot.id,spot.slot),"stock item")
	check(m.s.get("cardboard",{}).size()==1 and m.hand().is_empty(),"empty box remains")
	check(m.free_docks().size()==11 and m.s.stats.purchases==36,"optional debris")
	var task:Dictionary = m.care_tasks().back()
	check(task.type=="cardboard" and m.task_active(task),"tablet task")
	game.change("tablet")
	var tab = game.ui.tablet
	tab.go(tab.CARE)
	if tab.slide: tab.slide.custom_step(1)
	await photo("tasks")
	game._command("locate",task)
	check(game.ui.locator.item.type=="cardboard","track empty box")
	await physics_frame
	var at:Vector3 = m.s.cardboard[task.id]
	face(at+Vector3(0,0,1.25),at+Vector3.UP*0.064)
	await photo("cardboard")
	game.interact(true)
	check(m.s.cardboard.is_empty() and not game.ui.locator.item,"clear through ray")
	check(not m.act("tidy_cardboard",task.id),"cannot clear twice")
	m.act("open")
	m.s.guests[90] = {"id":90,"mode":"ready","cart":[{"sku":"corn","price":11}], "scanned":0}
	m.s.queue.append(90)
	check(m.act("scan") and m.act("pay") and m.s.dirty_till and not m.act("wipe"),"sale allowed, cleaning waits")
	m.s.guests.clear()
	m.act("close")
	check(m.s.stats.revenue==11 and m.act("next") and m.can_wipe(),"dirt persists past shift")
	game._command("save")
	game._command("continue")
	m = game.store
	check(m.can_wipe() and game.world.till_marks.visible,"dirt restored")
	await physics_frame
	face(Vector3(8.7,0,4.35),L.COUNTER+Vector3.UP)
	await photo("wipe")
	game.interact(true)
	check(not m.can_wipe() and not game.world.till_marks.visible and m.s.cash==975,"clean through ray, no charge")
	DirAccess.remove_absolute(SAVE)
	print("Care: ",failures," failed")
	quit(1 if failures else 0)
