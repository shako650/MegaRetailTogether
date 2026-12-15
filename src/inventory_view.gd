extends Node3D
const L = preload("res://src/layout.gd")
const ProductKit = preload("res://src/products.gd")
const Kit = preload("res://src/mesh_kit.gd")

var products := ProductKit.new()
var batches := {}
var floor_items := {}
var cartons := {}
var cardboard_mesh:Mesh
var counter_items := []
var unpacked := []
var in_hand := MeshInstance3D.new()
var frame := MeshInstance3D.new()
var ghost := MeshInstance3D.new()
var pulse := 0.0
var hand_state := 0
var slot_indices := {}
var moving := {}
var scan_time := {}
var markers:MultiMeshInstance3D
var contacts := MultiMeshInstance3D.new()
var frame_material := StandardMaterial3D.new()
var ghost_material := StandardMaterial3D.new()

func setup(camera:Camera3D,goods:Dictionary):
	products.build(goods)
	camera.add_child(in_hand)
	camera.add_child(held_mop)
	held_mop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held_mop.position = Vector3(0.344,-0.735,-1.03)
	held_mop.rotation = Vector3(0.33,0.03,-0.075)
	held_mop.hide()
	in_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := Kit.new()
	for i in [-1,1]:
		for j in [-1,1]:
			k.box(Vector3(i*0.5,j*0.5,0),Vector3(0.009,0.009,1),"ffffff")
			k.box(Vector3(i*0.5,0,j*0.5),Vector3(0.009,1,0.009),"ffffff")
			k.box(Vector3(0,i*0.5,j*0.5),Vector3(1,0.009,0.009),"ffffff")
	frame.mesh = k.bake()
	k.box(Vector3.ZERO,Vector3(0.175,0.07,0.018),"fc5933")
	k.box(Vector3(0,0.009,0.012),Vector3(0.017,0.032,0.012),"ffffff")
	k.box(Vector3(0,-0.019,0.012),Vector3(0.017,0.009,0.012),"ffffff")
	markers = MultiMeshInstance3D.new()
	markers.multimesh = MultiMesh.new()
	markers.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	markers.multimesh.mesh = k.bake()
	add_child(markers)
	contacts.multimesh = MultiMesh.new()
	contacts.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	contacts.multimesh.mesh = preload("res://src/contact.gd").mesh(0.385,0.354)
	contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contacts)
	for mat in [frame_material,ghost_material]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame.material_override = frame_material
	ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_material.albedo_color = Color(0.45,0.77,0.66,0.29)
	ghost.material_override = ghost_material
	for obj in [frame,ghost]:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.hide()
		add_child(obj)
	for i in 8:
		var obj := MeshInstance3D.new()
		add_child(obj)
		counter_items.append(obj)

func _batch(sku:String,poses:Array):
	if not batches.has(sku):
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = MultiMesh.new()
		instance.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		instance.multimesh.mesh = products.meshes[sku]
		add_child(instance)
		batches[sku] = instance.multimesh
	var mm:MultiMesh = batches[sku]
	if mm.instance_count<poses.size():
		mm.instance_count = maxi(32,poses.size()*2)
	mm.visible_instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])

func _sync_care(model,world):
	var debris:Dictionary = model.s.get("cardboard",{})
	for id in cartons.keys():
		if debris.has(id) and debris[id]==cartons[id].get_meta("point"): continue
		cartons[id].collision_layer = 0
		cartons[id].queue_free()
		cartons.erase(id)
	if cardboard_mesh==null:
		var kit := Kit.new()
		kit.box(Vector3(0,-0.047,0),Vector3(0.61,0.016,0.43),"bc935f")
		for side in [-1,1]:
			kit.box(Vector3(side*0.32,0.018,0),Vector3(0.13,0.018,0.43),"c9a677",Vector3(0,0,side*0.48))
			kit.box(Vector3(0,-0.026,side*0.225),Vector3(0.53,0.018,0.13),"aa8052",Vector3(side*0.42,0,0))
		kit.box(Vector3(0,-0.037,0.03),Vector3(0.074,0.005,0.35),"d9bd90")
		cardboard_mesh = kit.bake()
	for id in debris:
		if cartons.has(id): continue
		var point:Vector3 = debris[id]
		var base:StaticBody3D = world.body(point+Vector3.UP*0.064,Vector3(0.77,0.126,0.56),"cardboard",id)
		base.rotation.y = float(id%7)*0.31
		base.collision_layer = 2
		base.set_meta("point",point)
		var mesh := MeshInstance3D.new()
		mesh.mesh = cardboard_mesh
		base.add_child(mesh)
		cartons[id] = base
	world.till_marks.visible = model.s.get("dirty_till",false)

func sync(model,world):
	world.parked_mop.visible = model.s.mop_owner==0
	held_mop.mesh = world.parked_mop.mesh
	carrying_mop = model.s.mop_owner==model.LOCAL
	if not carrying_mop and wiping and wiping.is_running():
		wiping.kill()
		mop.hide()
	held_mop.visible = carrying_mop and not (wiping and wiping.is_running())
	_sync_care(model,world)
	_sync_mud(model,world)
	world.fixtures.sync(model)
	world.decorate(model.s.business.decor)
	for i in model.s.racks.size():
		while world.built<=model.site_of(i): world.rack(world.built)
	for site in range(world.built):
		var enabled:bool = model.rack_index(site)>=0
		for node in world.rack_nodes[site].nodes:
			if not node.has_meta("anchor"): node.set_meta("anchor",node.position)
			node.position = node.get_meta("anchor")+model.offset(site)
			node.visible = enabled
		world.rack_nodes[site].body.collision_layer = 1 if enabled else 0
	moving.clear()
	scan_time.clear()
	slot_indices.clear()
	var misplaced := []
	var footprints := []
	var groups := {}
	var trays := {6:[],7:[],8:[],9:[],10:[]}
	for sku in model.goods: groups[sku] = []
	for i in model.s.racks.size():
		var rack:Dictionary = model.s.racks[i]
		for row in 4:
			var code:String = rack.labels[row]
			if code!="" and model.goods[code].group>=6:
				trays[model.goods[code].group].append(Transform3D(Basis.IDENTITY,model.site_at(model.site_of(i))+Vector3.UP*(L.BASE+row*L.PITCH)))
			var tag:Label3D = world.price_tags[model.site_of(i)*4+row]
			tag.text = "%d ₽" % model.retail(code) if code!="" else "—"
			var pair:bool = model.s.stats.get("pairs",{}).has(code)
			tag.modulate = Color("ac2732" if pair or model.s.stats.get("deals",{}).has(code) else ("236957" if rack.get("pins",{}).has(row) else "121b1f"))
			if pair:
				tag.text = "1+1 "+tag.text
				tag.scale.x = 0.63
			else: tag.scale.x = 1.0
		for j in model.capacity():
			var sku:String = rack.slots[j]
			if sku!="":
				footprints.append(model.slot_pos(i,j)+Vector3.UP*0.0025)
				if rack.labels[L.row_of(j)]!=sku:
					misplaced.append(L.slot_point(model.site_of(i),j)+model.offset(model.site_of(i))+Vector3(0,0.02,0.392))
				slot_indices[Vector2i(i,j)] = groups[sku].size()
				groups[sku].append(Transform3D(Basis.IDENTITY,model.slot_pos(i,j)))
	for group in trays: _fit(group,trays[group])
	contacts.multimesh.instance_count = footprints.size()
	for j in footprints.size():
		contacts.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,footprints[j]))
	for sku in groups: _batch(sku,groups[sku])
	markers.multimesh.instance_count = misplaced.size()
	for i in misplaced.size():
		markers.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,misplaced[i]))
	for id in floor_items.keys():
		if not model.s.floor.has(id) or floor_items[id].get_meta("signature")!=hash(model.s.floor[id]):
			floor_items[id].collision_layer = 0
			floor_items[id].queue_free()
			floor_items.erase(id)
	for id in model.s.floor:
		if floor_items.has(id): continue
		var item:Dictionary = model.s.floor[id]
		var size := Vector3(0.764,0.47,0.574) if item.box else Vector3(0.323,0.38,0.307)
		var base:StaticBody3D = world.body(item.pos+Vector3.UP*(size.y/2+0.013),size,"floor",id)
		base.rotation.y = -PI/2 if item.get("bay",9)<9 else 0.0
		base.collision_layer = 2
		if item.has("carrier"):
			base.visible = false
			base.collision_layer = 0
		base.set_meta("signature",hash(item))
		var mesh := MeshInstance3D.new()
		mesh.mesh = products.meshes.crate if item.box else products.meshes[item.items[0]]
		mesh.position.y = -size.y/2
		base.add_child(mesh)
		if item.box: _shipping_label(base,item,model)
		preload("res://src/contact.gd").add(base,Vector3.DOWN*(size.y*0.5+0.002),size.x*1.41,size.z*1.47)
		floor_items[id] = base
	var h:Dictionary = model.hand()
	if not h.get("box",false):
		for lid in lids: lid.queue_free()
		lids.clear()
	elif not lids: _open_box()
	for i in unpacked.size():
		var unit:MeshInstance3D = unpacked[i]
		unit.visible = h.get("box",false) and i<h.items.size()
		if unit.visible:
			var sku:String = h.items[i]
			unit.mesh = products.meshes[sku]
			var count:int = maxi(model.Catalog.pack_size(sku),h.items.size())
			var cols := 5 if count==10 else (4 if count>6 else 3)
			var rows := ceili(float(count)/cols)
			var cell := Vector2(0.718/cols,0.516/rows)
			unit.position = Vector3((i%cols-(cols-1)*0.5)*cell.x,0.176,((rows-1)*0.5-i/cols)*cell.y)
			var bounds := unit.mesh.get_aabb().size
			var width := minf(0.84,minf(cell.x/bounds.x,cell.y/bounds.z)*0.95)
			unit.scale = Vector3(width,0.84,width)
	in_hand.visible = not h.is_empty()
	if in_hand.visible:
		in_hand.mesh = products.meshes.open_crate if h.box else products.meshes[h.items[0]]
		in_hand.scale = Vector3.ONE*(0.39 if h.box else 0.66)
		in_hand.rotation = Vector3(0.47 if h.box else 0.145,-0.31,0.028)
		if hash(h)!=hand_state:
			pulse = 0.072
	hand_state = hash(h)
	var front:Dictionary = model.front()
	world.register_total.text = "%d ₽" % (model.receipt(front) if front else 0)
	world.register_progress.text = "Рябина   /   Касса"
	if front:
		world.register_progress.text = "К оплате" if front.scanned==front.cart.size() else "Чек   %d / %d" % [front.scanned,front.cart.size()]
	world.register_cash.text = "Баланс   "+preload("res://src/hud_copy.gd").rubles(model.s.cash)
	world.set_minutes(int(model.s.minutes))
	world.sign.text = "ОТКРЫТО" if model.s.phase=="open" else "ЗАКРЫТО"
	for i in counter_items.size():
		var obj:MeshInstance3D = counter_items[i]
		obj.visible = not front.is_empty() and i<front.cart.size()
		if obj.visible:
			obj.mesh = products.meshes[front.cart[i].sku]
			var scanned:bool = i<front.scanned
			var offset:int = front.scanned-1-i if scanned else i-front.scanned
			var z:float = (0.47+offset%4*0.34)*(1 if scanned else -1)
			obj.position = L.COUNTER+Vector3(-0.29 if offset<4 else 0.09,1.055,z)

func settle(model,r:int,slot:int):
	var rack:Dictionary = model.s.racks[r]
	var id := Vector2i(r,slot)
	var sku:String = rack.slots[slot]
	var index:int = slot_indices[id]
	var basis := Basis.IDENTITY
	moving[id] = {"start":in_hand.global_position+Vector3.UP*0.09,"mesh":batches[sku],"index":index,"basis":basis,"target":model.slot_pos(r,slot),"time":0.0}

func slide(index:int,start:Vector3):
	var end:Vector3 = counter_items[index].position
	counter_items[index].position = start
	scan_time[index] = {"start":start,"end":end,"time":0.0,"lift":0.15 if start.z<L.COUNTER.z and end.z>L.COUNTER.z else 0.0}

func animate(dt:float,stride:float):
	for id in moving.keys():
		var entry:Dictionary = moving[id]
		entry.time = minf(1,entry.time+dt*6.25)
		var t:float = entry.time
		var point:Vector3 = entry.get("start",entry.target).lerp(entry.target,smoothstep(0.0,1.0,t))+Vector3.UP*0.13*sin(PI*t)
		if entry.get("slide",false): point = entry.target-Vector3.BACK*0.145*(1.0-t)*(1.0-t)
		entry.mesh.set_instance_transform(entry.index,Transform3D(entry.basis,point))
		if t>=1: moving.erase(id)
	for index in scan_time.keys():
		var scan:Dictionary = scan_time[index]
		scan.time = minf(1,scan.time+dt*4.4)
		counter_items[index].position = scan.start.lerp(scan.end,smoothstep(0,1,scan.time))+Vector3.UP*scan.lift*sin(PI*scan.time)
		if scan.time>=1: scan_time.erase(index)
	pulse = move_toward(pulse,0,dt*0.6)
	in_hand.position = Vector3(0.357,-0.337+sin(stride)*0.009-pulse,-0.625)

func highlight(p:Vector3,size:Vector3,angle:float=0,bad:bool=false,overlay:bool=false):
	# A shelf may be between the player and its proposed destination.
	if frame_material.no_depth_test!=overlay:
		frame_material.no_depth_test = overlay
		frame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if overlay else BaseMaterial3D.TRANSPARENCY_DISABLED
		frame_material.render_priority = 3 if overlay else 0
	frame.visible = true
	frame.position = p
	frame.rotation.y = angle
	frame.scale = size
	frame_material.albedo_color = Color("ffac53" if bad else "8bdaba")

func preview(at:Vector3,h:Dictionary):
	ghost.visible = true
	ghost.mesh = products.meshes[h.items[0]]
	ghost.position = at
	ghost.rotation.y = 0.0

var footprints_by_id := {}
var mop:MeshInstance3D
var carrying_mop := false
var held_mop := MeshInstance3D.new()
var wiping:Tween

func _sync_mud(model,world):
	var mud:Dictionary = model.s.get("mud",{})
	for id in footprints_by_id.keys():
		if mud.has(id): continue
		footprints_by_id[id].collision_layer = 0
		footprints_by_id[id].queue_free()
		footprints_by_id.erase(id)
	for id in mud:
		if footprints_by_id.has(id): continue
		var base:StaticBody3D = world.body(mud[id]+Vector3.UP*0.026,Vector3(0.52,0.048,0.67),"mud",id)
		base.rotation.y = sin(id*2.7)*0.46
		base.collision_layer = 2
		var kit := Kit.new()
		kit.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for side in [-1,1]:
			var center := Vector3(side*0.104,-0.016,side*0.145)
			for j in 9:
				if j in [5,6]: continue
				var w := sin((j+1)*PI/10)*0.052+0.062
				kit.ball(center+Vector3(0,0,(j-4)*0.032),Vector3(w,0.003,0.024),"70584399")
			for j in 11:
				kit.ball(center+Vector3(sin(j*2.7)*0.085,0,cos(j*3.4)*0.143),Vector3(0.016,0.003,0.013),"735c4866")
		kit.finish(base).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		footprints_by_id[id] = base

func scrub(point:Vector3):
	if not mop:
		var kit := Kit.new()
		kit.box(Vector3(0,0.022,0),Vector3(0.49,0.034,0.17),"98b8b2")
		kit.box(Vector3(0,0.05,0),Vector3(0.44,0.036,0.125),"2c6766")
		kit.cyl(Vector3(0,0.08,0),0.068,0.09,"234846",Vector3(0,0,PI/2))
		kit.cyl(Vector3(0,0.58,0.56),0.028,1.52,"c7cdcc",Vector3(0.84,0,0))
		kit.cyl(Vector3(0,1.02,1.05),0.037,0.24,"234846",Vector3(0.84,0,0))
		mop = kit.finish(self)
	if wiping: wiping.kill()
	held_mop.hide()
	mop.show()
	var delta:Vector3 = get_viewport().get_camera_3d().global_position-point
	mop.rotation.y = atan2(delta.x,delta.z)-0.25
	var sweep := mop.basis.z*0.29
	mop.position = point+sweep
	wiping = create_tween().set_trans(Tween.TRANS_SINE)
	wiping.tween_property(mop,"position",point-sweep,0.23)
	wiping.tween_property(mop,"position",point+sweep,0.24)
	wiping.tween_callback(func():
		mop.hide()
		held_mop.visible = carrying_mop
	)

func slide_row(model,r:int,slot:int):
	for i in model.row_slots(L.row_of(slot)):
		if not slot_indices.has(Vector2i(r,i)): continue
		settle(model,r,i)
		moving[Vector2i(r,i)].slide = true

var fittings := {}
var lids := []

func _fit(group:int,transforms:Array):
	if not fittings.has(group):
		if not transforms: return
		var kit := Kit.new()
		var frame_color:String = ["9e683d","52704e","7d9cae","385572","993c39"][group-6]
		kit.box(Vector3(0,-0.01,0.485),Vector3(2.67,0.019,0.012),frame_color)
		if group in [6,7]:
			for side in [-1,1]:
				for y in [0.014,0.053] if group==7 else [0.017]:
					kit.box(Vector3(side*0.68,y,0.452),Vector3(1.302,0.026,0.02),frame_color)
			for i in 7: kit.box(Vector3((i-3)*L.STEP,0.036,0.073),Vector3(0.01,0.075,0.75),"c6a674")
		elif group in [8,9]:
			kit.box(Vector3(0,0.192,-0.307),Vector3(2.63,0.396,0.026),frame_color)
			kit.box(Vector3(0,0.018,0.466),Vector3(2.63,0.022,0.026),"bfe5ee")
			for i in 14: kit.box(Vector3(0,0.013+i*0.028,-0.289),Vector3(2.6,0.014,0.015),"b6cdd6")
			if group==9:
				for x in [-1.28,1.28]: kit.box(Vector3(x,0.19,0.445),Vector3(0.029,0.39,0.038),"d7f0ff")
		else:
			for i in 7: kit.box(Vector3((i-3)*L.STEP,0.056,0.047),Vector3(0.009,0.111,0.73),"c1c6c1")
			kit.box(Vector3(0,0.066,0.446),Vector3(2.66,0.012,0.013),"b3b6b1")
		var node := MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.mesh = kit.bake()
		add_child(node)
		fittings[group] = node.multimesh
	var mm:MultiMesh = fittings[group]
	mm.instance_count = transforms.size()
	for i in transforms.size(): mm.set_instance_transform(i,transforms[i])

func _shipping_label(base:Node3D,item:Dictionary,model):
	var sku:String = item.items[0]
	var kit := Kit.new()
	kit.box(Vector3.ZERO,Vector3(0.526,0.215,0.004),"fff3d6")
	kit.box(Vector3(-0.238,0,0.003),Vector3(0.043,0.215,0.003),model.goods[sku].main)
	for i in 18:
		kit.box(Vector3(0.076+i*0.009,-0.052,0.003),Vector3(0.002+(i%3)*0.002,0.062,0.003),"283331")
	var label := kit.finish(base,Vector3(0,0.01,0.288))
	for title in [true,false]:
		var tag := Label3D.new()
		tag.font = preload("res://art/type/OpenSans-Bold.ttf")
		tag.text = model.goods[sku].title if title else "%d шт." % item.items.size()
		tag.font_size = 48
		tag.pixel_size = minf(0.00121,0.45/tag.font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x)
		tag.outline_size = 0
		tag.modulate = Color("192b2d")
		tag.position = Vector3(0.02,0.042,0.005) if title else Vector3(-0.102,-0.049,0.005)
		label.add_child(tag)
	var top := label.duplicate()
	base.add_child(top)
	top.position = Vector3(0,0.236,0)
	top.rotation.x = -PI/2

func _open_box():
	if not products.meshes.has("open_crate"):
		var shell := Kit.new()
		shell.box(Vector3(0,0.02,0),Vector3(0.76,0.04,0.56),"926642")
		for side in [-1,1]:
			shell.box(Vector3(0,0.23,0.274*side),Vector3(0.76,0.45,0.015),"bf905e")
			shell.box(Vector3(0.373*side,0.23,0),Vector3(0.015,0.45,0.545),"ab7b4e")
			shell.box(Vector3(0,0.231,0.283*side),Vector3(0.077,0.447,0.003),"d2a877")
		shell.box(Vector3(0,0.157,0),Vector3(0.73,0.035,0.527),"775436")
		products.meshes.open_crate = shell.bake()
		for i in 12:
			var unit := MeshInstance3D.new()
			unit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			in_hand.add_child(unit)
			unpacked.append(unit)
	for lid in lids: lid.queue_free()
	lids.clear()
	for side in [-1,1]:
		var kit := Kit.new()
		var pivot := Node3D.new()
		in_hand.add_child(pivot)
		pivot.position = Vector3(0,0.454,0.274*side)
		kit.box(Vector3(0,0,-0.135*side),Vector3(0.74,0.009,0.27),"b98b59")
		kit.box(Vector3(0,0.005,-0.255*side),Vector3(0.733,0.002,0.025),"d0a578")
		kit.finish(pivot)
		pivot.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(pivot,"rotation:x",side*3.03,0.32)
		lids.append(pivot)
