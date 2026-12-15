extends RefCounted

const L = preload("res://src/layout.gd")
const Equipment = preload("res://src/equipment.gd")
const Kit = preload("res://src/mesh_kit.gd")
const Shopper = preload("res://src/shopper.gd")
const STEEL = "5b7076"
const DARK = "253439"
const BRASS = "e9ad55"
const WHITE = "ecebe2"
const WINE = "843649"
var world
var k := Kit.new()
var groups := {}
var cart:StaticBody3D
var staff:Node3D
var till_sign:Label3D
var labels := []
var enabled := {}

func _group(key:String,first:int):
	var nodes := []
	for i in range(first,world.get_child_count()):
		nodes.append(world.get_child(i))
	groups[key] = nodes

func _toggle(key:String,on:bool):
	if enabled.get(key)==on: return
	enabled[key] = on
	for obj in groups[key]:
		obj.visible = on
		if obj is StaticBody3D: obj.collision_layer = 1 if on else 0

func _gate(key:String,x:float,title:String):
	var at := Vector3(x,0,-7.85)
	var start:int = world.get_child_count()
	world.body(at+Vector3.UP*1.35,Vector3(1.59,2.7,0.22))
	k.box(at+Vector3.UP*1.35,Vector3(1.59,2.7,0.22),"dad6c9")
	for i in 30:
		k.box(at+Vector3(0,0.06+i*0.088,0.119),Vector3(1.57,0.007,0.01),"b3b0a7")
	k.box(at+Vector3(0,1.63,0.14),Vector3(1.34,0.32,0.05),DARK)
	world.label3(at+Vector3(0,1.63,0.17),title,0.114,WHITE)
	k.finish(world)
	_group(key,start)
	for side in [-1,1]:
		k.box(at+Vector3(0.78*side,1.38,0),Vector3(0.071,2.76,0.326),STEEL)
	k.box(at+Vector3(0,2.67,0.12),Vector3(1.62,0.12,0.1),BRASS)
	k.finish(world)

func _wing():
	var first:int = world.get_child_count()
	var wall := Vector3(-10.65,2.45,-10.65)
	var size := Vector3(0.3,4.9,5.9)
	world.body(wall,size)
	k.box(wall,size,STEEL)
	k.finish(world)
	_group("west_wall",first)
	first = world.get_child_count()
	for slab in [
		[Vector3(-13.85,-0.15,-10.72),Vector3(6.4,0.3,5.96)],
		[Vector3(-16.85,2.45,-10.72),Vector3(0.3,4.9,5.96)],
		[Vector3(-13.75,2.45,-7.85),Vector3(6.3,4.9,0.29)],
		[Vector3(-13.75,2.45,-13.6),Vector3(6.3,4.9,0.29)]]:
		world.body(slab[0],slab[1])
		k.box(slab[0],slab[1],"dcd9ce")
	world.surface(Vector3(-13.755,-0.009,-10.65),Vector3(6.37,0.032,5.75),"concrete_floor_02","e8e4d7",Vector2(2,1.5))
	k.box(Vector3(-13.85,4.96,-10.72),Vector3(6.4,0.2,5.96),"cecdc7")
	for i in 6:
		k.box(Vector3(-13.77,4.84,-7.7-i*1.193),Vector3(6.28,0.033,0.031),STEEL)
		k.box(Vector3(-16.18+i*1.2,4.84,-10.72),Vector3(0.032,0.035,5.96),STEEL)
	for x in [-15.1,-12.15]:
		k.box(Vector3(x,4.47,-11.1),Vector3(0.237,0.131,2.846),DARK)
		k.box(Vector3(x,4.39,-11.1),Vector3(0.2,0.039,2.812),"fffdf4")
		for dz in [-1,1]:
			k.box(Vector3(x,4.69,-11.1+dz),Vector3(0.02,0.34,0.02),DARK)
	k.box(Vector3(-16.65,1.24,-10.75),Vector3(0.12,2.48,5.45),"97a692")
	k.box(Vector3(-13.62,2.63,-13.41),Vector3(6.07,0.57,0.12),WINE)
	world.label3(Vector3(-13.62,2.63,-13.33),"Р Я Б И Н А",0.31,WHITE)
	k.finish(world)
	world.light_at(Vector3(-13.6,4.2,-10.45),"fffaeb",0.83,6.6)
	_group("wing",first)

func build(scene):
	world = scene
	_wing()
	_gate("shutter",-2.35,"ПРОХОД НА СКЛАД")
	_gate("partition",-9.65,"СВОБОДНАЯ ПЛОЩАДЬ")
	var start:int = world.get_child_count()
	world.label3(Vector3(-2.35,2.48,-7.65),"СКЛАД",0.17,DARK)
	k.box(Vector3(-2.35,2.48,-7.7),Vector3(1.5,0.29,0.05),BRASS)
	k.finish(world)
	_group("door",start)
	start = world.get_child_count()
	world.label3(Vector3(-9.65,2.47,-7.65),"ЕЩЁ ТОВАРЫ",0.155,WHITE)
	k.box(Vector3(-9.65,2.47,-7.7),Vector3(1.52,0.29,0.05),WINE)
	k.finish(world)
	_group("sales",start)
	start = world.get_child_count()
	_bay(0)
	_group("bays",start)
	start = world.get_child_count()
	_bay(1)
	_bay(2)
	world.label3(Vector3(-9.65,2.47,-7.65),"ЗАПАС",0.155,WHITE)
	k.box(Vector3(-9.65,2.47,-7.7),Vector3(1.52,0.29,0.05),STEEL)
	k.finish(world)
	_group("reserve",start)
	start = world.get_child_count()
	_cart()
	_group("cart",start)
	start = world.get_child_count()
	_register()
	_group("till",start)

func _bay(index:int):
	var first:int = world.get_child_count()
	var base:Vector3 = L.BAYS[index]
	world.body(base+Vector3(0,1.1,-0.365),Vector3(2.84,2.2,0.056))
	for x in [-1.4,-0.46,0.46,1.4]:
		for z in [-0.32,0.32]:
			k.box(base+Vector3(x,1.1,z),Vector3(0.047,2.2,0.05),STEEL)
			for i in 14:
				k.box(base+Vector3(x,0.15+i*0.15,z+0.026),Vector3(0.012,0.041,0.006),DARK)
	for level in 4:
		var y := 0.166+level*0.67
		k.box(base+Vector3(0,y,0),Vector3(2.84,0.058,0.74),STEEL)
		k.box(base+Vector3(0,y-0.034,0.37),Vector3(2.84,0.078,0.04),BRASS)
	for j in 9:
		var id := index*9+j
		var point := base+L.bay_offset(id)
		world.body(point+Vector3.UP*0.25,Vector3(0.88,0.62,0.62),"bay",id)
		k.box(point+Vector3(0,-0.065,0.397),Vector3(0.83,0.109,0.015),WHITE)
		labels.append(world.label3(point+Vector3(0,-0.065,0.41),"",0.066,DARK))
	k.finish(world)
	if index==0:
		for i in range(first,world.get_child_count()):
			var part:Node3D = world.get_child(i)
			part.position = base+(part.position-base).rotated(Vector3.UP,-PI/2)
			part.rotate_y(-PI/2)

func _cart():
	cart = world.body(Vector3.ZERO,Vector3(1.0,1.12,0.8),"cart")
	for x in [-0.39,0.39]:
		for z in [-0.28,0.28]:
			k.cyl(Vector3(x,0.079,z),0.153,0.056,DARK,Vector3(0,0,PI/2))
			k.cyl(Vector3(x,0.079,z),0.071,0.061,"a7b3b0",Vector3(0,0,PI/2))
			k.cyl(Vector3(x,0.139,z),0.036,0.09,STEEL)
	k.box(Vector3(0,0.15,0),Vector3(0.99,0.069,0.797),DARK)
	k.box(Vector3(0,0.182,0),Vector3(0.94,0.014,0.745),"b2b9ae")
	for side in [-1,1]:
		k.cyl(Vector3(0.442*side,0.642,0.35),0.039,1.01,STEEL)
		k.box(Vector3(0,0.16,side*0.398),Vector3(0.94,0.038,0.01),BRASS)
	for y in [0.54,0.92,1.14]:
		k.cyl(Vector3(0,y,0.35),0.042,0.93,STEEL,Vector3(0,0,PI/2))
	k.cyl(Vector3(0,1.14,0.35),0.063,0.61,WINE,Vector3(0,0,PI/2))
	k.finish(cart,Vector3.DOWN*0.56)

func _register():
	var at := L.SECOND
	world.body(at+Vector3.UP*0.52,Vector3(1.34,1.04,2.58),"second")
	k.box(Vector3(0,0.51,0),Vector3(1.22,0.98,2.46),STEEL)
	k.box(Vector3(0,0.52,0),Vector3(1.24,0.69,2.47),WINE)
	k.box(Vector3(0,1.0,0),Vector3(1.35,0.084,2.61),WHITE)
	k.box(Vector3(-0.15,1.048,0.35),Vector3(0.78,0.022,1.54),DARK)
	k.box(Vector3(-0.49,1.1,-0.42),Vector3(0.27,0.086,0.2),DARK)
	k.box(Vector3(-0.49,1.15,-0.42),Vector3(0.2,0.016,0.15),"6db1a4")
	for z in [-0.84,-0.46]:
		k.box(Vector3(0,1.1,z),Vector3(0.36,0.09,0.26),DARK)
		k.box(Vector3(0,1.15,z),Vector3(0.3,0.012,0.2),"6fadaa")
	k.cyl(Vector3(0.39,1.26,0),0.06,0.48,STEEL)
	k.box(Vector3(0.39,1.48,0),Vector3(0.075,0.4,0.66),DARK)
	k.box(Vector3(0.435,1.48,0),Vector3(0.017,0.34,0.59),"538588")
	k.cyl(Vector3(-0.44,1.96,1.18),0.055,1.86,STEEL)
	k.box(Vector3(-0.44,2.71,1.18),Vector3(1.13,0.56,0.11),WINE)
	k.finish(world,at)
	world.label3(at+Vector3(-0.44,2.79,1.24),"КАССА  2",0.164,WHITE)
	till_sign = world.label3(at+Vector3(-0.44,2.58,1.24),"",0.126,WHITE)
	staff = Shopper.new()
	world.add_child(staff)
	staff.setup(4,{})
	staff.position = at+Vector3(1.02,0,0)
	staff.rotation.y = -PI/2
	staff.pose(0.1,false,"ready")

func sync(model):
	var up:Dictionary = model.s.upgrades
	_toggle("west_wall",not up.has("wing"))
	for key in ["wing","cart","door","sales","reserve","bays","till"]: _toggle(key,up.has(key))
	_toggle("shutter",not up.has("door"))
	_toggle("partition",not (up.has("sales") or up.has("reserve")))
	staff.visible = model.staffed() or model.s.guests.values().any(func(g): return g.mode=="paying" and not g.get("selfpay",false))
	till_sign.text = "ОТКРЫТА" if staff.visible else ("САМОКАССА" if model.auxiliary() else "ЗАКРЫТА")
	cart.position = model.s.cart_pos+Vector3.UP*0.56
	for id in labels.size():
		if not Equipment.bay_allowed(up,id): continue
		var key:int = model.storage_at("bay",id)
		var title := "Свободно"
		if key!=-1:
			var items:Array = model.s.floor[key].items
			title = "Сборная" if items.count(items[0])<items.size() else model.goods[items[0]].title
		labels[id].text = Equipment.address(id)+"  "+title
