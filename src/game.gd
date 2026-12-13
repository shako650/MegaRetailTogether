extends Node3D
const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const Scenery = preload("res://src/scenery.gd")
const Inventory = preload("res://src/inventory_view.gd")
const Crowd = preload("res://src/crowd.gd")
const UI = preload("res://src/interface.gd")
const Sounds = preload("res://src/sounds.gd")

var store
var world := Scenery.new()
var inventory := Inventory.new()
var crowd := Crowd.new()
var ui := UI.new()
var sounds := Sounds.new()
var player := CharacterBody3D.new()
var eye := Camera3D.new()
var menu_cam := Camera3D.new()
var target := {}
var stride := 0.0
var prefs := {"volume":66,"sense":40,"quality":1}
var save_path := Store.FILE
var mouse_lock := true

func _ready():
	var config := ConfigFile.new()
	if config.load("user://settings.cfg")==OK:
		for key in prefs:
			prefs[key] = clampi(int(config.get_value("game",key,prefs[key])),0,2 if key=="quality" else 100)
	add_child(world)
	world.build()
	add_child(inventory)
	add_child(crowd)
	add_child(sounds)
	ui.preferences = prefs
	add_child(ui)
	ui.command.connect(_command)
	_avatar()
	inventory.setup(eye,Store.Catalog.create())
	_apply_settings()
	_use_store(Store.new())
	change("menu")

func _avatar():
	var capsule := CollisionShape3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.shape.radius = 0.325
	capsule.shape.height = 1.8
	capsule.position.y = 0.904
	player.add_child(capsule)
	player.add_child(eye)
	eye.fov = 72
	eye.position.y = 1.61
	eye.near = 0.035
	add_child(player)
	add_child(menu_cam)
	menu_cam.position = Vector3(4.72,2.72,7.75)
	menu_cam.look_at(Vector3(-2.40,1.23,-1.23))
	menu_cam.fov = 58

func _use_store(model):
	crowd.clear()
	store = model
	ui.model = model
	store.changed.connect(_sync)
	store.notice.connect(ui.show_notice)
	store.sound.connect(sounds.cue)
	store.report.connect(_end_day)
	player.position = store.s.player
	player.rotation.y = store.s.yaw
	eye.rotation.x = store.s.pitch
	player.velocity = Vector3.ZERO
	ui.page = 0
	ui.group = 0
	_sync()

func _sync():
	inventory.sync(store,world)
	ui.update_hud()

func _end_day():
	_save(true)
	change("report")

func _save(auto:=false):
	store.s.player = player.position
	store.s.yaw = player.rotation.y
	store.s.pitch = eye.rotation.x
	if not store.save(save_path):
		ui.show_notice("Не удалось записать сохранение")
	elif not auto:
		ui.show_notice("Игра сохранена")

func _apply_settings():
	sounds.volume_db = linear_to_db(prefs.volume/100.0)
	world.sun.shadow_enabled = prefs.quality>0
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][prefs.quality]
	get_viewport().scaling_3d_scale = 0.8 if prefs.quality==0 else 1.0

func change(next:String):
	ui.display(next)
	var playing := next=="play"
	if playing:
		eye.make_current()
		ui.context("",false)
	elif next=="menu":
		menu_cam.make_current()
		ui.toast.hide()
	if not playing:
		inventory.frame.hide()
		inventory.ghost.hide()
	inventory.in_hand.visible = playing and not store.hand().is_empty()
	target.clear()
	if mouse_lock and DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if playing else Input.MOUSE_MODE_VISIBLE

func _command(op:String,a:Variant=null,b:Variant=null):
	match op:
		"ui":
			change(a)
		"new":
			_use_store(Store.new(a))
			change("play")
			ui.show_notice("TAB  ·  Планшет магазина       E  ·  Взаимодействие")
		"continue":
			var saved := Store.new()
			if saved.restore(save_path):
				_use_store(saved)
				change("report" if store.s.phase=="report" else "play")
			else:
				ui.show_notice("Сохранение недоступно или повреждено")
		"quit":
			get_tree().quit()
		"save":
			_save()
		"setting":
			prefs[a] = b
			_apply_settings()
			var config := ConfigFile.new()
			for key in prefs: config.set_value("game",key,prefs[key])
			config.save("user://settings.cfg")
		_:
			if op=="rack" and store.s.racks.size()<L.RACKS.size():
				var p:Vector3 = L.RACKS[store.s.racks.size()]
				if absf(player.position.x-p.x)<1.86 and absf(player.position.z-p.z)<0.89:
					ui.show_notice("Отойдите от места установки стеллажа")
					return
			if store.act(op,a,b):
				if store.s.phase=="report":
					change("report")
				elif op in ["open","close","next"]:
					change("play")
				elif ui.screen=="tablet":
					ui.display("tablet")

func _input(event:InputEvent):
	if not is_node_ready(): return
	if event is InputEventKey and event.pressed and not event.echo:
		var code:int = event.physical_keycode
		if code==KEY_ESCAPE:
			match ui.screen:
				"play": change("pause")
				"tablet","pause": change("play")
				"settings": change(ui.last_screen)
			get_viewport().set_input_as_handled()
		elif code==KEY_TAB and ui.screen in ["play","tablet"]:
			change("play" if ui.screen=="tablet" else "tablet")
			get_viewport().set_input_as_handled()
		elif ui.screen=="play":
			match code:
				KEY_E: interact(true)
				KEY_R: store.act("turn")
				KEY_SPACE:
					if player.is_on_floor(): player.velocity.y = 5.65
	elif ui.screen=="play":
		if event is InputEventMouseMotion:
			var speed:float = 0.00042+prefs.sense*0.000042
			player.rotate_y(-event.relative.x*speed)
			eye.rotation.x = clampf(eye.rotation.x-event.relative.y*speed,-1.48,1.47)
		elif event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT: interact(false)
				MOUSE_BUTTON_RIGHT:
					if not store.hand().is_empty(): store.act("drop",_drop_position())

func _physics_process(dt:float):
	if ui.screen!="play": return
	var axes := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	var speed := 7.1 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.2
	var wish := player.basis*axes*speed
	player.velocity.x = move_toward(player.velocity.x,wish.x,dt*34)
	player.velocity.z = move_toward(player.velocity.z,wish.z,dt*34)
	player.velocity.y -= dt*16.8
	player.move_and_slide()
	player.position.z = minf(player.position.z,8.52)
	if player.position.y < -2:
		player.position = L.START
		player.velocity = Vector3.ZERO
	if player.is_on_floor():
		stride += player.get_real_velocity().length()*dt*2.35
	eye.position.y = 1.61+sin(stride)*0.012
	store.tick(dt)
	crowd.advance(store,dt)
	inventory.animate(dt,stride)
	_doors(dt)
	_aim()

func _doors(dt:float):
	var near := player.position.distance_to(L.ENTRANCE)<4.0
	for g in store.s.guests.values():
		if g.pos.z>6.7 and absf(g.pos.x-2)<2: near = true
	for i in 2:
		var door:Node3D = world.doors[i]
		var offset := 2.19 if near else 0.77
		door.position.x = move_toward(door.position.x,2+(2*i-1)*offset,dt*3.1)

func _drop_position() -> Vector3:
	var from := player.position+Vector3.UP*0.32
	var to := from-player.basis.z*1.28
	var query := PhysicsRayQueryParameters3D.create(from,to,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit: to = hit.position+player.basis.z*0.53
	return to

func _aim():
	inventory.frame.hide()
	inventory.ghost.hide()
	target = {}
	var h:Dictionary = store.hand()
	var text := ""
	if h: text = "ЛКМ   На полку      /      ПКМ   Положить      /      R   Повернуть"
	if h.get("box",false):
		text += "\nE   Распаковать коробку"
	var from := eye.global_position
	var ray := PhysicsRayQueryParameters3D.create(from,from-eye.global_basis.z*3.32,3,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		var obj:StaticBody3D = hit.collider
		var kind:String = obj.get_meta("kind","")
		var id:int = obj.get_meta("id",-1)
		match kind:
			"rack":
				if hit.normal.z>0.8 and id<store.s.racks.size():
					var depth := 0.235/maxf(0.25,eye.global_basis.z.z)
					text = _rack_focus(id,hit.position-eye.global_basis.z*depth,h)
				else: text = "Подойдите к полкам с лицевой стороны"
			"floor":
				if store.s.floor.has(id) and h.is_empty():
					var item:Dictionary = store.s.floor[id]
					target = {"type":"floor","id":id}
					inventory.highlight(obj.position,obj.get_child(0).shape.size*1.04,obj.rotation.y)
					var title:String = store.goods[item.items[0]].title
					if item.box:
						text = "Коробка  ×%d     /     Сверху  ·  %s\nЛКМ   Взять коробку       E   Достать товар" % [item.items.size(),title]
					else: text = title+"\nЛКМ   Поднять"
			"sign":
				target = {"type":"sign"}
				inventory.highlight(L.SIGN,Vector3(1.46,0.88,0.19))
				text = "E   Управление магазином"
			"till":
				target = {"type":"till"}
				inventory.highlight(L.COUNTER+Vector3(-0.12,1.125,0),Vector3(0.79,0.073,0.63))
				var g:Dictionary = store.front()
				if h: text = "ПКМ   Освободите руки для работы на кассе"
				elif g.is_empty(): text = "Касса   ·   Пока никто не ждёт"
				elif g.scanned<g.cart.size(): text = "ЛКМ  /  E     Сканировать  ·  "+store.goods[g.cart[g.scanned].sku].title
				else: text = "E    Принять оплату   +%d ₽" % store.receipt(g)
	ui.context(text,not target.is_empty())

func _rack_focus(id:int,hit:Vector3,h:Dictionary) -> String:
	var p:Vector3 = hit-L.RACKS[id]
	var row := clampi(roundi((p.y-L.BASE-0.155)/L.PITCH),0,L.LEVELS-1)
	var col := clampi(roundi(p.x/L.STEP+2.5),0,L.LANES-1)
	var rack:Dictionary = store.s.racks[id]
	var best := -1
	var distance := 999
	for j in L.CAPACITY:
		if (rack.slots[j]=="")==h.is_empty(): continue
		var diff := absi(floori(j/6.0)-row)*9+absi(j%6-col)
		if diff<distance and (h or diff<=1):
			distance = diff
			best = j
	if best<0:
		return "Стеллаж заполнен" if h else "Свободное место"
	var at := L.slot_point(id,best)
	var code:String = h.items[0] if h else rack.slots[best]
	var label:String = rack.labels[floori(best/6.0)]
	var wrong := label!="" and label!=code
	target = {"type":"rack","id":id,"slot":best}
	inventory.highlight(at+Vector3.UP*0.207,Vector3(0.381,0.412,0.388),0,wrong)
	if h: inventory.preview(at,h)
	var name_text:String = store.goods[code].title+"    ·    %d ₽" % store.s.prices[code]
	if wrong: name_text += "    /    Здесь  ·  "+store.goods[label].title
	return name_text+"\nЛКМ   "+("Поставить" if h else "Взять товар")

func interact(use:bool):
	_aim()
	var h:Dictionary = store.hand()
	if use and h.get("box",false):
		store.act("split",_drop_position())
		return
	match target.get("type",""):
		"floor": store.act("unpack" if use else "lift",target.id)
		"rack":
			var r:int = target.id
			var slot:int = target.slot
			if store.act("slot",r,slot) and h:
				inventory.settle(store.s.racks[r],r,slot)
		"sign": change("tablet")
		"till":
			var g:Dictionary = store.front()
			if g and not h:
				if g.scanned<g.cart.size():
					var index:int = g.scanned
					var start:Vector3 = inventory.counter_items[index].position
					if store.act("scan"):
						inventory.slide(index,start)
				elif use: store.act("pay")
