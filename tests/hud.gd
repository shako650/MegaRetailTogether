extends SceneTree
const Copy = preload("res://src/hud_copy.gd")
const Store = preload("res://src/store.gd")
const SETTINGS = "user://test-hud-choices.cfg"
var count := 0
var failed := 0

func check(passed:bool,what:String):
	count += 1
	if not passed:
		failed += 1
		printerr("FAIL: ",what)

func _initialize():
	call_deferred("_test")

func _make_game():
	var game = load("res://main.tscn").instantiate()
	game.settings_path = SETTINGS
	game.mouse_lock = false
	root.add_child(game)
	game.set_physics_process(false)
	game._command("new",false)
	return game

func _key(game):
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F2
	event.pressed = true
	game._input(event)

func _test():
	if FileAccess.file_exists(SETTINGS): DirAccess.remove_absolute(SETTINGS)
	check(Copy.rubles(1000780)=="1 000 780 ₽" and Copy.rubles(0)=="0 ₽","cash formatting")
	var game = _make_game()
	var hud = game.ui.hud
	var m = game.store
	var initial:Dictionary = m.s.duplicate(true)
	check(game.ui.screen=="play" and hud.mode==0,"default style")
	for i in [1,2,0]:
		_key(game)
		check(hud.mode==i and game.prefs.hud==i,"cycle")
	check(m.s==initial,"switch does not advance shift")
	game.change("pause")
	_key(game)
	check(hud.mode==0 and not hud.visible,"pause ignores F2")
	game.change("settings")
	game.ui.modal.find_child("HudMode2",true,false).pressed.emit()
	check(game.prefs.hud==2 and game.ui.last_screen=="pause","settings selection")
	game.change("play")
	game.ui.context({})
	check(not hud.prompt.title and not hud.prompt.actions and not hud.prompt.focus,"empty aisle")
	game.ui.context({"type":"floor","id":1})
	check(hud.prompt.meta=="В коробке 6 шт." and hud.prompt.actions.size()==2,"single SKU shipment")
	check(m.act("lift",1),"lift")
	var slot := {"type":"rack","id":0,"slot":4}
	game.ui.context(slot)
	check(hud.prompt.title==m.goods.cola.title and hud.prompt.alert.contains("хлопья"),"wrong row")
	check(m.act("slot",0,4),"place")
	game.ui.context({"type":"rack","id":0,"slot":5})
	check(hud.prompt.alert.contains("хлопья") and hud.prompt.meta.contains("5 шт.") and hud.prompt.title==m.goods.cola.title,"advance carton")
	game._command("new",false)
	m = game.store
	check(m.act("open") and game.world.register_time.text=="09:00","opening clock")
	game.world.set_minutes(750)
	for dial in game.world.clocks:
		check(is_equal_approx(dial.minute.rotation.z,-PI) and is_equal_approx(dial.hour.rotation.z,-PI/12),"12:30 hands")
	var hit := {"type":"till"}
	m.s.guests[11] = {"mode":"ready","cart":[{"sku":"corn","price":17},{"sku":"milk","price":8}],"scanned":0}
	m.s.queue.append(11)
	game._sync()
	game.ui.context(hit)
	check(hud.prompt.meta=="17 ₽   ·   1 из 2" and hud.prompt.title==m.goods.corn.title,"locked basket prices")
	check(hud.prompt.actions==[["ЛКМ / E","Пробить товар"]],"both inputs displayed")
	check(game.world.register_total.text=="0 ₽","empty receipt")
	check(m.act("scan") and game.world.register_total.text=="17 ₽","subtotal")
	game.ui.context(hit)
	check(hud.prompt.title==m.goods.milk.title and hud.prompt.meta=="8 ₽   ·   2 из 2","next item")
	m.s.guests[11].queue_wait = 18.0
	hud.update_queue_warning(m)
	check(hud.queue_warning.is_empty(),"no early warning")
	m.tick(2.0)
	hud.update_queue_warning(m)
	check(hud.queue_warning.ends_with("8 с") and m.front().cart.size()==2,"warn before departure")
	check(m.act("scan") and game.world.register_total.text=="25 ₽","total")
	game.ui.context(hit)
	check(hud.prompt.title=="К оплате" and hud.prompt.actions==[["ЛКМ / E","Принять оплату"]],"payment prompt")
	check(m.act("pay") and game.world.register_cash.text.ends_with(Copy.rubles(1025)),"register balance")
	hud.update_queue_warning(m)
	check(hud.queue_warning.is_empty(),"clear warning after checkout")
	game.ui.context(hit)
	check(hud.prompt.title=="Касса свободна" and not hud.prompt.actions and not hud.queue,"clear sale")
	game.queue_free()
	await process_frame
	game = _make_game()
	check(game.ui.hud.mode==2 and game.store.s.cash==1000,"choice survives restart separately from shift")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SETTINGS)
	print("HUD: %d checks, %d failed" % [count,failed])
	quit(1 if failed else 0)
