extends Node3D
const Store = preload("res://src/store.gd")
const L = preload("res://src/layout.gd")
const Scenery = preload("res://src/scenery.gd")
const Inventory = preload("res://src/inventory_view.gd")
const Crowd = preload("res://src/crowd.gd")
const UI = preload("res://src/interface.gd")
const Sounds = preload("res://src/sounds.gd")

var store
var weather := preload("res://src/weather.gd").new()
var world := Scenery.new()
var inventory := Inventory.new()
var crew := preload("res://src/crew.gd").new()
var crowd := Crowd.new()
var ui := UI.new()
var sounds := Sounds.new()
var player := CharacterBody3D.new()
var eye := Camera3D.new()
var menu_cam := Camera3D.new()
var target := {}
var pushing := false
var moving_site := -1
var repeat_row := -1
var repeat_rack := -1
var repeat_delay := 0.0
var stride := 0.0
var prefs := {"volume":66,"sense":40,"quality":1,"hud":0,"wall":0}
var settings_path := "user://settings.cfg"
var save_path := Store.FILE
var mouse_lock := true

var mobile := OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args()
var pad

func _ready():
	if mobile:
		mouse_lock = false
		prefs.quality = 0
		ui.mobile = true
		ui.hud.mobile = true
		pad = preload("res://src/touch_controls.gd").new()
		pad.action.connect(_touch_action)
		pad.look.connect(_touch_look)
		get_tree().quit_on_go_back = false
	var config := ConfigFile.new()
	if config.load(settings_path)==OK:
		for key in prefs:
			prefs[key] = clampi(int(config.get_value("game",key,prefs[key])),0,2 if key in ["quality","hud","wall"] else 100)
	add_child(world)
	world.build()
	add_child(weather)
	add_child(inventory)
	add_child(crowd)
	add_child(crew)
	add_child(sounds)
	crowd.footstep.connect(sounds.customer_step)
	ui.preferences = prefs
	add_child(ui)
	ui.command.connect(_command)
	if mobile:
		ui.root.add_child(pad)
		get_viewport().size_changed.connect(_adjust_mobile)
		_adjust_mobile()
	_avatar()
	inventory.setup(eye,Store.Catalog.create())
	crowd.products = inventory.products.meshes
	get_window().focus_entered.connect(_update_mouse_capture.call_deferred)
	get_window().focus_exited.connect(_release_mouse_capture)
	_apply_settings()
	_use_store(Store.new())
	change("menu")

func _adjust_mobile():
	var window_size := get_window().size
	if window_size.x<=0 or window_size.y<=0: return
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var scale := get_viewport().get_visible_rect().size.x/float(window_size.x)
		pad.inset = maxf(48.0,maxi(safe.position.x,window_size.x-safe.end.x)*scale+12)
		pad.bottom = maxf(44.0,(window_size.y-safe.end.y)*scale+12)
		pad._layout()
	_mobile_quality()

func _mobile_quality():
	var q := int(prefs.quality)
	Engine.max_fps = [30,45,60][q]
	world.sun.shadow_enabled = q==2
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var height := maxf(1,get_window().size.y)
	get_viewport().scaling_3d_scale = clampf([630.0,810.0,1080.0][q]/height,0.3,1.0)

func _notification(what):
	if not mobile or not is_node_ready(): return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui.screen=="menu": get_tree().quit()
		else: _back()
	elif what==NOTIFICATION_APPLICATION_PAUSED:
		pad.reset()
		if ui.screen=="play": change("pause")
		if ui.screen in ["pause","tablet"] or (ui.screen=="settings" and ui.last_screen=="pause"):
			_save(true)
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pad.reset()
		if ui.screen=="play": change("pause")

func _touch_look(delta:Vector2):
	if ui.screen=="play":
		_turn_view(-delta*(0.001+prefs.sense*0.00006))

func _touch_action(op:String):
	if ui.screen!="play": return
	match op:
		"tablet","pause": change(op)
		"primary": _primary()
		"drop": _drop()
		"use": interact(true)
		"pin": _key_action(KEY_F)
		"move": _key_action(KEY_G)
		"straighten": _key_action(KEY_R)
		"jump": _key_action(KEY_SPACE)
		"clear": _key_action(KEY_X)
	if ui.screen=="play": _aim()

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
	pushing = false
	crowd.clear()
	crew.reset()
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
	ui.locator.clear()
	ui.tablet.reset()
	_sync()

func _sync():
	if ui.locator.item: _refresh_locator()
	crowd.rebuild(store.s.upgrades,store.free_sites(),store.s.business.grid)
	inventory.sync(store,world)
	weather.update_day(world,store.s,0.0)
	ui.update_hud()

func _refresh_locator():
	var task:Dictionary = ui.locator.item
	var teaching:bool = task.get("tutorial",false)
	if teaching and store.tutorial_step() not in ["pickup","shelf","free_hands"]:
		ui.locator.clear()
		return
	var held:Dictionary = store.hand()
	# Taking one unit out of a marked case also transfers the marker to the shelf.
	var unpacked:bool = task.type=="box" and held and held.items[0]==task.sku
	if store.task_active(task) and not unpacked: return
	if held and (task.type=="fill" or (task.type=="box" and held.items[0]==task.sku)):
		ui.locator.item = store.facing(held.items[0],player.position)
		if ui.locator.item:
			if teaching: ui.locator.item.tutorial = true
			return
		ui.show_notice("Нет места в подходящем ряду. Освободите полку.")
	ui.locator.clear()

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
	if mobile:
		_mobile_quality()
		return
	world.sun.shadow_enabled = prefs.quality>0
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][prefs.quality]
	get_viewport().scaling_3d_scale = 0.8 if prefs.quality==0 else 1.0

func change(next:String):
	moving_site = -1
	repeat_row = -1
	ui.display(next)
	var playing := next=="play"
	if mobile:
		pad.reset()
		pad.visible = playing
		if playing: pad.sync(ui.hud.prompt,not ui.locator.item.is_empty())
	if playing:
		eye.make_current()
		ui.context({})
	elif next=="menu":
		menu_cam.make_current()
		ui.toast.hide()
	if not playing:
		sounds.room(player.position,stride,false,false,false,false)
		inventory.frame.hide()
		inventory.ghost.hide()
	inventory.in_hand.visible = playing and not store.hand().is_empty()
	target.clear()
	_update_mouse_capture()

func _update_mouse_capture():
	if not mouse_lock or DisplayServer.get_name()=="headless": return
	if ui.screen=="play" and get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_release_mouse_capture()

func _release_mouse_capture():
	if mouse_lock and DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _command(op:String,a:Variant=null,b:Variant=null):
	match op:
		"ui":
			change(a)
		"new":
			_use_store(Store.new(a,b==true))
			change("play")
			if store.tutorial_step()=="": ui.show_notice("Слева движение, справа обзор" if mobile else "Tab   Планшет       F2   Вид интерфейса")
		"continue":
			var saved := Store.new()
			if saved.restore(save_path):
				_use_store(saved)
				change("report" if store.s.phase=="report" else "play")
			else:
				ui.show_notice("Сохранение недоступно или повреждено")
		"quit":
			get_tree().quit()
		"unmark":
			ui.locator.clear()
			ui.update_hud()
			ui.tablet.refresh()
		"locate":
			if a.type=="fill":
				var teaching:bool = a.get("tutorial",false)
				a = store.facing(a.sku,player.position)
				if not a:
					ui.show_notice("Нет места в подходящем ряду. Освободите полку.")
					return
				if teaching: a.tutorial = true
			if store.task_active(a):
				ui.locator.item = a.duplicate()
				change("play")
				ui.locator.track(store,eye)
		"save":
			_save()
		"setting":
			prefs[a] = b
			if a in ["hud","wall"]:
				ui.update_hud()
			else:
				_apply_settings()
			var config := ConfigFile.new()
			for key in prefs: config.set_value("game",key,prefs[key])
			if config.save(settings_path)!=OK: ui.show_notice("Не удалось сохранить настройки")
		_:
			if op=="install" and Store.Equipment.occupied(a,player.position):
				ui.show_notice("Отойдите от места установки")
				return
			if op=="relocate" or (op=="rack" and store.next_site()>=0):
				var p:Vector3 = store.site_at(b if op=="relocate" else store.next_site())
				if absf(player.position.x-p.x)<1.86 and absf(player.position.z-p.z)<0.89:
					ui.show_notice("Отойдите от места установки стеллажа")
					return
			if op in ["sell_rack","relocate"]: ui.locator.clear()
			if store.act(op,a,b):
				if store.s.phase=="report":
					change("report")
				elif op=="next" and a==true:
					change("tablet")
					ui.tablet.go(ui.tablet.BUILD)
				elif op in ["open","close","next","skip_tutorial"]:
					change("play")
				elif ui.screen=="tablet":
					ui.display("tablet")

func _back():
	match ui.screen:
		"play": change("pause")
		"tablet": ui.tablet.back()
		"pause": change("play")
		"settings": change(ui.last_screen)

func _key_action(code:int):
	match code:
		KEY_F2:
			_command("setting","hud",(int(prefs.hud)+1)%3)
			ui.show_notice(ui.hud.NAMES[prefs.hud],1.2)
		KEY_X:
			ui.locator.clear()
			ui.update_hud()
		KEY_F:
			_aim()
			if target.get("type") in ["rack","pinned"] and not store.hand():
				store.act("pin",target.id,L.row_of(target.slot))
				_aim()
		KEY_G:
			if moving_site>=0:
				moving_site = -1
			elif not store.hand() and not pushing and store.s.phase=="prep":
				_aim()
				var id:int = target.get("id",-1)
				if target.get("type") in ["rack","empty_rack","pinned"] and store.site_of(id) in L.MOVABLE:
					moving_site = store.site_of(id)
			_aim()
		KEY_E: interact(true)
		KEY_R:
			_aim()
			if not store.hand() and target.get("type")=="rack":
				var r:int = target.id
				if store.act("straighten",r,target.slot):
					inventory.slide_row(store,r,target.slot)
		KEY_SPACE:
			if player.is_on_floor(): player.velocity.y = 5.65

func _primary():
	var was_box:bool = store.hand().get("box",false)
	interact(false)
	if was_box and target.get("type")=="rack" and store.hand().get("box",false):
		repeat_row = L.row_of(target.slot)
		repeat_rack = target.id
		repeat_delay = 0.33

func _drop():
	moving_site = -1
	repeat_row = -1
	if store.s.mop_owner==Store.LOCAL: store.act("return_mop")
	elif not store.hand().is_empty(): store.act("drop",_drop_position())

func _input(event:InputEvent):
	if not is_node_ready(): return
	if mobile and ui.screen=="play":
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			pad.handle(event)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouse:
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var code:int = event.physical_keycode
		if code==KEY_ESCAPE:
			_back()
			get_viewport().set_input_as_handled()
		elif code==KEY_TAB and ui.screen in ["play","tablet"]:
			change("play" if ui.screen=="tablet" else "tablet")
			get_viewport().set_input_as_handled()
		elif ui.screen=="play":
			_key_action(code)
	elif ui.screen=="play":
		if event is InputEventMouseMotion:
			if not mouse_lock or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
				var sensitivity:float = 0.00042+prefs.sense*0.000042
				_turn_view(-event.screen_relative*sensitivity)
		elif event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed: _primary()
				else: repeat_row = -1
			elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				_drop()

func _turn_view(delta:Vector2):
	player.rotate_y(delta.x)
	eye.rotation.x = clampf(eye.rotation.x+delta.y,-1.48,1.47)

func _physics_process(dt:float):
	if ui.screen!="play": return
	var keyboard_look := Vector2(
		float(Input.is_physical_key_pressed(KEY_LEFT))-float(Input.is_physical_key_pressed(KEY_RIGHT)),
		float(Input.is_physical_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_DOWN))
	)
	if not keyboard_look.is_zero_approx():
		_turn_view(keyboard_look.normalized()*1.75*dt)
	var axes := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	var speed := 7.1 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.2
	if mobile and not pad.axes.is_zero_approx():
		axes = Vector3(pad.axes.x,0,pad.axes.y)
		speed = 5.2
	if pushing: speed = 3.25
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
	if pushing: _push(dt)
	if world.fixtures.staff.visible: world.fixtures.staff.pose(dt,false,"ready")
	store.tick(dt)
	world.set_minutes(int(store.s.minutes))
	crowd.advance(store,dt)
	crew.advance(store,dt,inventory.products.meshes.crate)
	inventory.animate(dt,stride)
	weather.update_day(world,store.s,dt)
	_doors(dt)
	_aim()
	_repeat_place(dt)

func _push(dt:float):
	var base := Vector3(player.position.x,0,player.position.z)
	var at:Vector3 = store.s.cart_pos
	var goal := base-player.basis.z*1.17
	var step := at.move_toward(goal,dt*5.7)
	if step.distance_to(base)>0.88 and store.roll_cart(step):
		world.fixtures.cart.position = step+Vector3.UP*0.56
		for id in store.s.floor:
			var item:Dictionary = store.s.floor[id]
			if item.has("cart"):
				inventory.floor_items[id].position = item.pos+Vector3.UP*0.248
				if ui.locator.item.get("type")=="box" and ui.locator.item.id==id:
					ui.locator.item.point = item.pos+Vector3.UP*0.52
	elif at.distance_to(base)>1.65 or goal.distance_to(at)>1.75:
		pushing = false
		ui.show_notice("Тележка осталась на месте")

func _doors(dt:float):
	var near := player.position.distance_to(L.ENTRANCE)<4.0
	for g in store.s.guests.values():
		if g.pos.z>6.7 and absf(g.pos.x-2)<2: near = true
	sounds.room(player.position,stride,near,weather.rainy,true,store.s.upgrades.has("cooler"))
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
	if moving_site>=0:
		var point := (player.position-player.basis.z*3.1).snapped(Vector3.ONE*0.25)
		point.y = 0
		var ok:bool = store.can_move(moving_site,point) and not L.blocked(player.position,point,1.43,0.48,0.44)
		target = {"type":"move_grid","point":point,"ok":ok}
		inventory.highlight(point+Vector3.UP*1.09,Vector3(2.84,2.18,0.95),0,not ok,true)
		ui.context(target)
		if mobile: pad.sync(ui.hud.prompt,not ui.locator.item.is_empty())
		return
	if pushing:
		target = {"type":"pushing"}
		ui.context(target)
		if mobile: pad.sync(ui.hud.prompt,not ui.locator.item.is_empty())
		return
	var h:Dictionary = store.hand()
	var from := eye.global_position
	var ray := PhysicsRayQueryParameters3D.create(from,from-eye.global_basis.z*3.32,3,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		var obj:StaticBody3D = hit.collider
		var kind:String = obj.get_meta("kind","")
		var id:int = obj.get_meta("id",-1)
		if kind=="bay" and store.storage_at("bay",id)!=-1 and not store.s.floor[store.storage_at("bay",id)].has("carrier"):
			id = store.storage_at("bay",id)
			kind = "floor"
			obj = inventory.floor_items[id]
		if kind=="floor" and store.s.floor.has(id) and store.s.floor[id].has("cart"):
			kind = "cart"
		if store.s.mop_owner==Store.LOCAL and kind not in ["mud","mop_stand"]:
			kind = ""
		match kind:
			"mop_stand":
				target = {"type":"mop_stand"}
				inventory.highlight(obj.position,obj.get_child(0).shape.size*1.02)
			"cardboard","mud":
				if not h:
					target = {"type":kind,"id":id}
					inventory.highlight(obj.position,obj.get_child(0).shape.size*1.04,obj.rotation.y)
			"second":
				target = {"type":"second"}
			"bay":
				target = {"type":"bay","id":id}
				inventory.highlight(obj.position,Vector3(0.86,0.6,0.64))
			"cart":
				var count := 0
				while count<3 and store.storage_at("cart",count)!=-1: count += 1
				target = {"type":"cart","count":count,"id":store.storage_at("cart",count-1) if count else -1}
				inventory.highlight(store.s.cart_pos+Vector3.UP*0.57,Vector3(1.02,1.15,0.84))
			"rack":
				id = store.rack_index(id)
				if hit.normal.z>0.8 and id>=0:
					var depth := 0.235/maxf(0.25,eye.global_basis.z.z)
					_rack_focus(id,hit.position-eye.global_basis.z*depth,h)
				else: target = {"reason":"back"}
			"floor":
				if store.s.floor.has(id) and h.is_empty():
					target = {"type":"floor","id":id}
					inventory.highlight(obj.position,obj.get_child(0).shape.size*1.04,obj.rotation.y)
			"sign":
				target = {"type":"sign"}
				inventory.highlight(L.SIGN,Vector3(1.46,0.88,0.19))
			"till":
				target = {"type":"till"}
				inventory.highlight(L.COUNTER+Vector3(-0.12,1.125,0),Vector3(0.79,0.073,0.63))
	ui.context(target)
	if mobile: pad.sync(ui.hud.prompt,not ui.locator.item.is_empty())
	if ui.locator.item: ui.locator.track(store,eye)

func _rack_focus(id:int,hit:Vector3,h:Dictionary):
	var site:int = store.site_of(id)
	if h and not store.accepts(id,h.items[0]):
		target = {"reason":"drinks" if site==L.COOLER else "one"}
		return
	var p:Vector3 = hit-store.site_at(site)
	var row := clampi(roundi((p.y-L.BASE-0.155)/L.PITCH),0,L.LEVELS-1)
	var col := clampi(roundi(p.x/L.STEP+2.5),0,L.LANES-1)
	var rack:Dictionary = store.s.racks[id]
	var best := -1
	var distance := 999
	for j in store.row_slots(row):
		if h:
			if not store.fits(id,j,h.items[0]): continue
		elif rack.slots[j]=="": continue
		var diff := absi(j%L.LANES-col)
		if h and j>=L.CAPACITY: diff += L.LANES
		if diff<distance and (h or diff<=1):
			distance = diff
			best = j
	if best<0:
		if h: target = {"reason":"row_full"}
		elif rack.get("pins",{}).has(row): target = {"type":"pinned","id":id,"slot":row*6}
		elif site in L.MOVABLE and store.s.phase=="prep": target = {"type":"empty_rack","id":id}
		return
	var at:Vector3 = store.slot_pos(id,best)
	var code:String = h.items[0] if h else rack.slots[best]
	var label:String = rack.labels[L.row_of(best)]
	var wrong := label!="" and label!=code
	target = {"type":"rack","id":id,"slot":best}
	inventory.highlight(at+Vector3.UP*0.207,Vector3(0.381,0.412,0.388),0,wrong)
	if h: inventory.preview(at,h)

func interact(use:bool):
	_aim()
	var h:Dictionary = store.hand()
	match target.get("type",""):
		"move_grid":
			if not use and target.ok:
				ui.locator.clear()
				if store.act("move_grid",moving_site,target.point): moving_site = -1
			return
		"pushing":
			if use: pushing = false
			return
		"cart":
			if not h:
				if use: pushing = true
				elif target.id!=-1: store.act("lift",target.id)
			elif not use:
				store.act("stow","cart",target.count)
				return
		"bay":
			if not use and h.get("box",false):
				store.act("stow","bay",target.id)
				return
	if use and h.get("box",false):
		store.act("split",_drop_position())
		return
	match target.get("type",""):
		"floor":
			if store.act("unpack" if use else "lift",target.id) and store.hand().get("box",false):
				sounds.package_sound("crate")
		"rack":
			var r:int = target.id
			var slot:int = target.slot
			if store.act("slot",r,slot) and h:
				inventory.settle(store,r,slot)
				sounds.package_sound(store.goods[store.s.racks[r].slots[slot]].shape)
		"sign": change("tablet")
		"mop_stand":
			store.act("return_mop" if store.s.mop_owner==Store.LOCAL else "take_mop")
		"mud":
			if store.s.mop_owner!=Store.LOCAL:
				_command("locate",{"type":"mop_stand","point":L.MOP_STAND+Vector3.UP})
				return
			var point:Vector3 = store.s.mud[target.id]
			if store.act("mop",target.id):
				inventory.scrub(point)
				_aim()
		"cardboard": store.act("tidy_cardboard",target.id)
		"till":
			if store.can_wipe(): store.act("wipe")
			else:
				var guest:Dictionary = store.front()
				if not guest: return
				var index:int = guest.scanned
				if index==guest.cart.size():
					store.act("pay")
				else:
					var starts := []
					for item in inventory.counter_items: starts.append(item.position)
					if store.act("scan"):
						for i in mini(guest.cart.size(),starts.size()):
							inventory.slide(i,starts[i])
				_aim()

func _repeat_place(dt:float):
	if repeat_row<0: return
	var h:Dictionary = store.hand()
	var held:bool = pad.primary_down if mobile else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not held or not h.get("box",false) or target.get("type")!="rack" or target.id!=repeat_rack or L.row_of(target.slot)!=repeat_row:
		repeat_row = -1
		return
	if store.s.racks[repeat_rack].labels[repeat_row]!=h.items[0]:
		repeat_row = -1
		return
	repeat_delay -= dt
	if repeat_delay<=0:
		repeat_delay = 0.15
		interact(false)
