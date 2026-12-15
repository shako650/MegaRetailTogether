extends SceneTree

const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const SAVE = "user://tutorial-test.sav"
var game
var failures := 0
var checks := 0

func _initialize():
	call_deferred("_test")

func check(condition:bool,what:String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",what)

func press(parent:Node,id:String):
	var button := parent.find_child(id,true,false) as Button
	check(button!=null and button.is_visible_in_tree() and not button.disabled,id)
	if button!=null: button.pressed.emit()

func face(pos:Vector3,point:Vector3):
	game.player.position = pos
	var delta:Vector3 = point-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func key(code:Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._input(event)

func photo(file:String):
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/visual/10-"+file+".png")==OK,file)

func _test():
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	press(game.ui.modal,"NewGame")
	game.set_physics_process(false)
	var model = game.store
	var tab = game.ui.tablet
	check(model.tutorial_step()=="order" and game.ui.lesson.visible and model.s.cash==1000,"new game teaches")
	await photo("lesson")
	key(KEY_TAB)
	if tab.slide: tab.slide.custom_step(1)
	await photo("tablet")
	press(tab.screen,"TutorialAction")
	check(tab.page==tab.WEB and tab.highlighted_sku=="corn","catalog shortcut")
	press(tab.screen,"Add_corn")
	check(model.tutorial_step()=="order","draft is not a purchase")
	press(tab.screen,"Cart")
	press(tab.screen,"Checkout")
	check(model.s.cash==964 and model.tutorial_step()=="pickup","purchase moves lesson forward")
	game._command("save")
	game._command("continue")
	model = game.store
	check(model.tutorial_step()=="pickup" and model.tutorial_box().sku=="corn","resume at delivery")
	key(KEY_TAB)
	press(tab.screen,"TutorialAction")
	check(tab.page==tab.CARE and tab.stocking,"stock app shortcut")
	press(tab.screen,"Supply0")
	var task:Dictionary = game.ui.locator.item.duplicate()
	check(task.get("sku")=="corn" and game.ui.screen=="play","guide selects paid shipment")
	await physics_frame
	var box:Vector3 = model.s.floor[task.id].pos
	face(box+Vector3(1.59,0,0),box+Vector3.UP*0.23)
	game.interact(false)
	check(model.tutorial_step()=="shelf" and game.ui.locator.item.get("type")=="fill","ray lift transfers marker")
	var slot:Dictionary = game.ui.locator.item.duplicate()
	var at:Vector3 = L.slot_point(model.site_of(slot.id),slot.slot)
	face(at+Vector3(0,-at.y,2.1),at+Vector3.UP*0.16)
	game.interact(false)
	check(model.tutorial_step()=="open" and not game.ui.locator.item,"guide accepts correct row")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	game._input(right)
	check(model.hand().is_empty(),"leave the case")
	key(KEY_TAB)
	press(tab.screen,"Shift")
	check(model.tutorial_step()=="wait" and model.s.phase=="open","shop opens normally")
	model.rng.seed = 1877
	model.tick(0.1)
	model.s.delay = 500
	var guest:Dictionary = model.s.guests[model.s.stats.tutorial.shopper]
	for i in 800:
		game.crowd.advance(model,0.05)
		if model.front(): break
	check(game.crowd.recoveries==0 and model.tutorial_step()=="checkout","first shopper gets to checkout")
	check(model.front().get("cart",[])==[{"sku":"corn","price":11,"cost":6,"date":0,"promo":false}],"first shopper picks corn")
	model.tick(29)
	check(model.queue_remaining()==19.0 and model.s.stats.walkouts==0,"first shopper waits beyond normal deadline")
	game._command("save")
	game._command("continue")
	model = game.store
	guest = model.front()
	check(model.queue_remaining()==19.0 and model.tutorial_step()=="checkout","resume checkout countdown")
	for i in 12: game.crowd.advance(model,0.05)
	face(Vector3(8.7,0,4.35),L.COUNTER+Vector3.UP)
	check(not game.ui.lesson.visible and game.ui.hud.target.get("type")=="till","only the register prompt up close")
	await photo("checkout")
	key(KEY_E)
	check(model.front().scanned==1 and model.s.cash==964,"scan before payment")
	key(KEY_E)
	check(model.tutorial_step()=="finish" and model.s.cash==975 and model.operating_profit(model.s.stats)==5,"one real sale")
	for i in 550:
		game.crowd.advance(model,0.05)
		if not model.s.guests: break
	key(KEY_TAB)
	press(tab.screen,"Shift")
	check(model.tutorial_step()=="report" and game.ui.screen=="report","lesson report")
	await photo("report")
	press(game.ui.modal,"NextWithUpgrades")
	check(model.s.day==2 and model.tutorial_step()=="" and tab.page==tab.BUILD,"first report leads to development")
	game._command("ui","menu")
	press(game.ui.modal,"NewGame")
	key(KEY_ESCAPE)
	press(game.ui.modal,"SkipTutorial")
	check(game.ui.screen=="play" and not game.ui.lesson.visible and game.store.s.cash==1000,"skip costs nothing")
	game._command("save")
	game._command("continue")
	check(not game.ui.lesson.visible,"skip persists")
	game._command("new",false,true)
	game._command("open")
	check(game.store.tutorial_step()=="wait","can open without tutorial order")
	game._command("new",true,true)
	check(not game.ui.lesson.visible,"free sorting has no tutorial")
	var legacy := Store.new()
	check(legacy.save(SAVE),"pre-tutorial save")
	game._command("continue")
	check(not game.ui.lesson.visible,"older saves keep their flow")
	DirAccess.remove_absolute(SAVE)
	print("Tutorial: ",checks," checks, ",failures," failed")
	quit(1 if failures else 0)
