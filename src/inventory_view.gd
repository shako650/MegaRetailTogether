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
	for i in 4:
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
	_sync_care(model,world)
	_sync_mud(model,world)
	world.fixtures.sync(model)
	for i in model.s.racks.size():
		while world.built<=model.site_of(i): world.rack(world.built)
	for site in range(world.built):
		var enabled:bool = model.rack_index(site)>=0
		for node in world.rack_nodes[site].nodes: node.visible = enabled
		world.rack_nodes[site].body.collision_layer = 1 if enabled else 0
	moving.clear()
	scan_time.clear()
	slot_indices.clear()
	var misplaced := []
	var footprints := []
	var groups := {}
	for sku in model.goods: groups[sku] = []
	for i in model.s.racks.size():
		var rack:Dictionary = model.s.racks[i]
		for row in 4:
			var code:String = rack.labels[row]
			var tag:Label3D = world.price_tags[model.site_of(i)*4+row]
			tag.text = "%d ₽" % model.retail(code) if code!="" else "—"
			tag.modulate = Color("ac2732" if model.s.stats.get("deals",{}).has(code) else "121b1f")
		for j in L.CAPACITY:
			var sku:String = rack.slots[j]
			if sku!="":
				footprints.append(model.slot_pos(i,j)+Vector3.UP*0.0025)
				if rack.labels[floori(j/6.0)]!=sku:
					misplaced.append(L.slot_point(model.site_of(i),j)+Vector3(0,0.02,0.392))
				slot_indices[Vector2i(i,j)] = groups[sku].size()
				groups[sku].append(Transform3D(Basis(Vector3.UP,rack.angles[j]*PI/2),model.slot_pos(i,j)))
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
		base.rotation.y = item.angle*PI/2
		base.collision_layer = 2
		base.set_meta("signature",hash(item))
		var mesh := MeshInstance3D.new()
		mesh.mesh = products.meshes.crate if item.box else products.meshes[item.items[0]]
		mesh.position.y = -size.y/2
		base.add_child(mesh)
		preload("res://src/contact.gd").add(base,Vector3.DOWN*(size.y*0.5+0.002),size.x*1.41,size.z*1.47)
		floor_items[id] = base
	var h:Dictionary = model.hand()
	in_hand.visible = not h.is_empty()
	if in_hand.visible:
		in_hand.mesh = products.meshes.crate if h.box else products.meshes[h.items[0]]
		in_hand.scale = Vector3.ONE*(0.39 if h.box else 0.66)
		in_hand.rotation = Vector3(0.145,h.angle*PI/2-0.31,0.028)
		if hash(h)!=hand_state:
			pulse = 0.072
	hand_state = hash(h)
	var front:Dictionary = model.front()
	world.register_total.text = "%d ₽" % (model.cart_total(front) if front else 0)
	world.register_cash.text = "Баланс   "+preload("res://src/hud_copy.gd").rubles(model.s.cash)
	world.set_minutes(int(model.s.minutes))
	world.sign.text = "ОТКРЫТО" if model.s.phase=="open" else "ЗАКРЫТО"
	for i in counter_items.size():
		var obj:MeshInstance3D = counter_items[i]
		obj.visible = not front.is_empty() and i<front.cart.size()
		if obj.visible:
			obj.mesh = products.meshes[front.cart[i].sku]
			var z:float = (0.37+i*0.35) if i<front.scanned else (-0.37-(i-front.scanned)*0.35)
			obj.position = L.COUNTER+Vector3(-0.15,1.055,z)

func settle(rack:Dictionary,r:int,slot:int):
	var id := Vector2i(r,slot)
	var sku:String = rack.slots[slot]
	var index:int = slot_indices[id]
	var basis := Basis(Vector3.UP,rack.angles[slot]*PI/2)
	moving[id] = {"mesh":batches[sku],"index":index,"basis":basis,"target":L.display_point(rack,rack.get("site",r),slot),"time":0.0}

func slide(index:int,start:Vector3):
	scan_time[index] = {"start":start,"end":counter_items[index].position,"time":0.0}

func animate(dt:float,stride:float):
	for id in moving.keys():
		var entry:Dictionary = moving[id]
		entry.time = minf(1,entry.time+dt*6.25)
		var t:float = entry.time
		var point:Vector3 = entry.target+Vector3(0,0.043*sin(PI*t),0.38*(1.0-t)*(1.0-t))
		if entry.get("slide",false): point = entry.target-Vector3.BACK*0.145*(1.0-t)*(1.0-t)
		entry.mesh.set_instance_transform(entry.index,Transform3D(entry.basis,point))
		if t>=1: moving.erase(id)
	for index in scan_time.keys():
		var scan:Dictionary = scan_time[index]
		scan.time = minf(1,scan.time+dt*4.4)
		counter_items[index].position = scan.start.lerp(scan.end,scan.time)+Vector3.UP*0.12*sin(PI*scan.time)
		if scan.time>=1: scan_time.erase(index)
	pulse = move_toward(pulse,0,dt*0.6)
	in_hand.position = Vector3(0.357,-0.337+sin(stride)*0.009-pulse,-0.625)

func highlight(p:Vector3,size:Vector3,angle:float=0,bad:bool=false):
	frame.visible = true
	frame.position = p
	frame.rotation.y = angle
	frame.scale = size
	frame_material.albedo_color = Color("ffac53" if bad else "8bdaba")

func preview(at:Vector3,h:Dictionary):
	ghost.visible = true
	ghost.mesh = products.meshes[h.items[0]]
	ghost.position = at
	ghost.rotation.y = h.angle*PI/2

var footprints_by_id := {}
var mop:MeshInstance3D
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
	mop.show()
	var delta:Vector3 = get_viewport().get_camera_3d().global_position-point
	mop.rotation.y = atan2(delta.x,delta.z)-0.25
	var sweep := mop.basis.z*0.29
	mop.position = point+sweep
	wiping = create_tween().set_trans(Tween.TRANS_SINE)
	wiping.tween_property(mop,"position",point-sweep,0.23)
	wiping.tween_property(mop,"position",point+sweep,0.24)
	wiping.tween_callback(mop.hide)

func slide_row(model,r:int,slot:int):
	var start:int = slot/L.LANES*L.LANES
	for i in range(start,start+L.LANES):
		if not slot_indices.has(Vector2i(r,i)): continue
		settle(model.s.racks[r],r,i)
		moving[Vector2i(r,i)].slide = true
