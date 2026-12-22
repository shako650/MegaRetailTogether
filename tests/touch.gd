extends SceneTree
const L = preload("res://src/layout.gd")
const SAVE := "user://touch-check.sav"
var game
var failed := 0
var checks := 0

func _initialize():
	call_deferred("_run")

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",what)

func finger(id:int,pos:Vector2,down:bool):
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = down
	game._input(event)

func drag(id:int,pos:Vector2,delta:Vector2):
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = pos
	event.relative = delta
	game._input(event)

func tap(key:String,hold:=false):
	check(game.pad.buttons.has(key),"кнопка "+key)
	if not game.pad.buttons.has(key): return
	var at:Vector2 = game.pad.buttons[key].rect.get_center()
	finger(4,at,true)
	if not hold: finger(4,at,false)

func face(pos:Vector3,at:Vector3):
	game.player.position = pos
	game.player.velocity = Vector3.ZERO
	var delta:Vector3 = at-(pos+Vector3.UP*game.eye.position.y)
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func photo(label:String):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/visual")
	check(root.get_texture().get_image().save_png("res://build/visual/mobile-"+label+".png")==OK,"кадр")

func _run():
	game = load("res://main.tscn").instantiate()
	game.mobile = true
	game.settings_path = "user://touch-check.cfg"
	game.save_path = SAVE
	root.add_child(game)
	await physics_frame
	await physics_frame
	check(not game.pad.visible and not game.world.sun.shadow_enabled,"меню и графика")
	game._command("new",false,true)
	for i in 6: await physics_frame
	var pad = game.pad
	check(pad.visible and game.ui.lesson_text.text.begins_with("Планшет"),"обучение")
	var start:Vector3 = game.player.position
	var yaw:float = game.player.rotation.y
	var stick:Vector2 = pad.origin
	var centre:Vector2 = pad.size/2
	finger(0,stick,true)
	drag(0,stick+Vector2.UP*100,Vector2.UP*100)
	finger(1,centre,true)
	drag(1,centre+Vector2(64,0),Vector2(64,0))
	for i in 9: await physics_frame
	check(game.player.position.distance_to(start)>0.06 and game.player.rotation.y<yaw,"идти и смотреть")
	finger(1,centre,false)
	check(pad.axes.y<0,"отпустили только камеру")
	tap("tablet")
	check(game.ui.screen=="tablet" and pad.axes==Vector2.ZERO and not pad.visible,"планшет сбрасывает ходьбу")
	game.ui.tablet.go(game.ui.tablet.WEB)
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.ui.tablet.page==game.ui.tablet.HOME,"назад на рабочий стол")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.ui.screen=="play","закрытие планшета")
	game.set_physics_process(false)
	game._command("new",false)
	game.ui.toast.hide()
	game._aim()
	await photo("store")
	if DisplayServer.get_name()!="headless":
		game.change("tablet")
		if game.ui.tablet.slide: game.ui.tablet.slide.custom_step(1)
		game.ui.tablet.go(game.ui.tablet.WEB)
		await photo("suppliers")
		game.change("play")
	game._command("order","corn")
	await physics_frame
	var p:Vector3 = L.dock_point(11)
	face(p+Vector3(1.59,0,0),p+Vector3.UP*0.23)
	game.ui.toast.hide()
	await photo("dock")
	tap("primary")
	check(game.store.hand().get("box",false),"взяли коробку")
	face(L.RACKS[0]+Vector3(0,0,2.1),L.slot_point(0,3)+Vector3.UP*0.14)
	await photo("shelf")
	tap("primary",true)
	check(game.store.hand().items.size()==5,"выложена одна пачка")
	game._repeat_place(0.42)
	check(game.store.hand().items.size()==4,"удержание для ряда")
	finger(4,centre,false)
	game._repeat_place(0.42)
	check(game.store.hand().items.size()==4,"прекращение выкладки")
	game._aim()
	tap("drop")
	check(game.store.hand().is_empty(),"положили коробку")
	tap("pause")
	check(game.ui.screen=="pause","пауза")
	game._back()
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(game.ui.screen=="pause" and FileAccess.file_exists(SAVE),"сворачивание")
	game._command("continue")
	check(game.ui.screen=="play" and game.store.s.cash==964,"восстановление")
	game._command("open")
	var m = game.store
	m.s.guests[900] = {"id":900,"pos":L.queue_point(0),"style":7,"mode":"ready","cart":[{"sku":"corn","price":11},{"sku":"milk","price":12}],"scanned":0,"queue_wait":1.0}
	m.s.queue.append(900)
	game._sync()
	for i in 12: game.crowd.advance(m,0.05)
	game.ui.toast.hide()
	face(Vector3(9.08,0,4.35),L.COUNTER+Vector3.UP*1.2)
	var before:int = m.s.cash
	await photo("checkout")
	for i in 2:
		tap("primary")
		check(m.s.cash==before and m.front().scanned==i+1,"поштучная касса")
	game.inventory.animate(0.35,0)
	await photo("payment")
	tap("primary")
	check(m.s.cash==before+23,"оплата один раз")
	DirAccess.remove_absolute(SAVE)
	print("Touch: ",checks," checks, ",failed," failed")
	quit(1 if failed else 0)
