extends Node3D

const L = preload("res://src/layout.gd")
const Kit = preload("res://src/mesh_kit.gd")
const Contact = preload("res://src/contact.gd")
const CHERRY = "762b34"
const CREAM = "f8eaca"
const INK = "252d32"
const TEAL = "475656"
const LIGHT = "f1f0eb"
const ORANGE = "ce8645"
const MINT = "f4cc88"
const WOOD = "ad8562"
var k := Kit.new()
var sun:DirectionalLight3D
var register_total:Label3D
var register_cash:Label3D
var register_time:Label3D
var register_progress:Label3D
var parked_mop:MeshInstance3D
var clocks := []
var last_minute := -1
var sign:Label3D
var doors := []
var price_tags := []
var built := 0
var rack_nodes := []
var till_marks:MeshInstance3D
var fixtures = preload("res://src/fixtures.gd").new()

func body(p:Vector3,size:Vector3,kind:String="",id:int=-1) -> StaticBody3D:
	var base := StaticBody3D.new()
	base.position = p
	base.set_meta("kind",kind)
	base.set_meta("id",id)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	base.add_child(shape)
	add_child(base)
	return base

func label3(at:Vector3,value:String,height:float,ink:String=LIGHT,yaw:float=0) -> Label3D:
	var tag := Label3D.new()
	tag.font_size = 64
	tag.pixel_size = height/64.0
	tag.outline_size = 0
	tag.text = value
	tag.modulate = Color(ink)
	tag.position = at
	tag.rotation.y = yaw
	tag.double_sided = false
	add_child(tag)
	return tag

func _slab(p:Vector3,size:Vector3,color:String):
	k.box(p,size,color)
	body(p,size)

func _glass(p:Vector3,size:Vector3) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.53,0.68,0.74,0.087)
	mat.roughness = 0.18
	obj.mesh = BoxMesh.new()
	obj.mesh.size = size
	obj.material_override = mat
	obj.position = p
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj

func build():
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a6ddf1")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("fffbf6")
	e.ambient_light_energy = 0.64
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29,55,0)
	sun.light_color = Color("fff4e5")
	sun.light_energy = 0.162
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 22
	sun.shadow_bias = 0.055
	add_child(sun)
	_shell()

	_ceiling()
	_outside()
	_register()
	_make_till_marks()
	_clock(Vector3(4.01,3.715,-7.51),0)
	_clock(Vector3(-3.8,4.19,8.75),PI)
	_dock()
	_plant(Vector3(-9.65,0,7.3))
	fixtures.build(self)
	for i in 10:
		rack(i)

func _shell():
	_slab(Vector3(0,-0.15,-2.35),Vector3(21.3,0.3,22.9),"889e9a")
	var tile := MeshInstance3D.new()
	tile.mesh = PlaneMesh.new()
	tile.mesh.size = Vector2(21.3,17.1)
	tile.position = Vector3(0,0.006,0.53)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/floor.gdshader")
	mat.set_shader_parameter("aggregate",preload("res://art/surfaces/terrazzo_tiles_diff_1k.jpg"))
	mat.set_shader_parameter("relief",preload("res://art/surfaces/terrazzo_tiles_nor_gl_1k.jpg"))
	mat.set_shader_parameter("packed_map",preload("res://art/surfaces/terrazzo_tiles_arm_1k.jpg"))
	floor_mat = mat
	mat.set_shader_parameter("oak",preload("res://art/surfaces/oak_veneer_01_diff_1k.jpg"))
	tile.material_override = mat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	surface(Vector3(4.12,-0.009,-10.65),Vector3(12,0.032,5.75),"concrete_floor_02","d1d6dd",Vector2(3,1.5))
	for x in [-10.65,10.65]:
		_slab(Vector3(x,0.45,0.56),Vector3(0.3,0.9,17.1),TEAL)
		_slab(Vector3(x,4.27,0.56),Vector3(0.3,1.4,17.1),"a1a39e")
		body(Vector3(x,2,0.56),Vector3(0.3,3,17.1))
		_glass(Vector3(x,2.25,0.56),Vector3(0.025,2.7,17.1))
		for z in range(-8,10,2):
			k.box(Vector3(x,2.25,z),Vector3(0.31,2.7,0.083),INK)
		for y in [0.87,3.55,3.76]:
			k.box(Vector3(x,y,0.56),Vector3(0.42,0.1,17.1),WOOD if y<1 else TEAL)
		var side := signf(x)
		for y in [0.09,0.69,3.8]:
			k.box(Vector3(side*10.48,y,0.56),Vector3(0.134,0.075,17.1),INK)
		for z in [-6,-2,2,6]:
			k.box(Vector3(side*10.39,2.1,z),Vector3(0.241,4.42,0.244),"ccd0cc")
		for i in 10:
			k.box(Vector3(x,3.61-i*0.069,0.55),Vector3(0.393,0.036,16.9),"a3a6a4",Vector3(0,0,side*0.17))
	for segment in [Vector2(-8.85,-3.15),Vector2(-1.55,5.17)]:
		var x:float = (segment.x+segment.y)*0.5
		var w:float = segment.y-segment.x
		_slab(Vector3(x,2.45,-7.85),Vector3(w,4.9,0.24),"f8edd6")
		plaster.append(surface(Vector3(x,2.45,-7.706),Vector3(w,4.9,0.041),"white_plaster_02","e6e5dc",Vector2(1.5,1.35)))
	for x in [-9.65,-2.35]:
		_slab(Vector3(x,3.8,-7.85),Vector3(1.6,2.2,0.24),"e6e5dc")
	_slab(Vector3(-7.12,2.45,-13.6),Vector3(7.23,4.9,0.29),"e0dbca")
	surface(Vector3(-7.09,-0.009,-10.65),Vector3(6.96,0.032,5.75),"concrete_floor_02","e8e4d7",Vector2(2,1.5))
	light_at(Vector3(-7.5,3.94,-10.84),"fff8e7",0.58,5.6)
	_slab(Vector3(9.45,2.45,-7.85),Vector3(2.5,4.9,0.24),TEAL)
	_slab(Vector3(6.7,3.97,-7.85),Vector3(3.1,1.95,0.24),INK)
	for x in [5.15,8.25]:
		k.box(Vector3(x,1.51,-7.77),Vector3(0.18,3.02,0.39),TEAL)
	surface(Vector3(-2.75,3.455,-7.641),Vector3(15.8,1.42,0.104),"oak_veneer_01","d7b99b",Vector2(8,0.864))
	for j in 128:
		k.box(Vector3(-10.58+j*0.123,3.46,-7.582),Vector3(0.015,1.42,0.021),"5c4737")
	for x in [5.21,8.19]:
		for i in 12:
			k.box(Vector3(x,0.5+i*0.202,-7.539),Vector3(0.132,0.072,0.035),ORANGE,Vector3(0,0,0.4))
	for xw in [Vector2(-5.1,10.95),Vector2(7.10,7.16)]:
		_slab(Vector3(xw.x,0.42,9),Vector3(xw.y,0.84,0.24),TEAL)
		body(Vector3(xw.x,2.1,9),Vector3(xw.y,3.4,0.17))
		_glass(Vector3(xw.x,2.4,9),Vector3(xw.y,3.1,0.03))
	for x in [-10.4,-7.8,-5.2,-2.6,0.42,3.58,5.95,8.35,10.4]:
		k.box(Vector3(x,2.28,9),Vector3(0.1,3.48,0.31),INK)
	k.box(Vector3(0,4.26,9),Vector3(21.3,1.35,0.35),TEAL)
	k.box(Vector3(2,3.29,9),Vector3(3.16,0.68,0.3),INK)
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		var parent := _glass(Vector3(2+side*0.77,1.48,9),Vector3(1.54,2.96,0.04))
		for y in [-1.426,1.426]:
			k.box(Vector3(0,y,0),Vector3(1.543,0.105,0.079),INK)
		for y in [-0.38,0,0.122]:
			k.box(Vector3(0,y,0),Vector3(1.53,0.044,0.055),LIGHT)
		k.box(Vector3(side*0.562,-0.097,0),Vector3(0.045,0.697,0.103),INK)
		k.box(Vector3(-side*0.757,0,0),Vector3(0.049,2.95,0.095),INK)
		k.finish(parent)
		doors.append(parent)
	k.box(Vector3(2,0.02,8),Vector3(3.5,0.026,1.9),INK)
	for i in 12:
		k.box(Vector3(2,0.036,7.19+i*0.15),Vector3(3.32,0.008,0.024),"35606a")
	k.box(L.SIGN,Vector3(1.45,0.85,0.15),INK)
	sign = label3(L.SIGN-Vector3(0,0,0.09),"ЗАКРЫТО",0.215,MINT,PI)
	body(L.SIGN,Vector3(1.45,0.85,0.18),"sign")
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ceiling():
	k.box(Vector3(0,4.96,-2.14),Vector3(21.42,0.2,23.2),"cecdc7")
	for j in 20:
		k.box(Vector3(0,4.845,9-j*1.193),Vector3(21.4,0.033,0.031),"7d8383")
	for i in 18:
		k.box(Vector3(-10.18+i*1.2,4.845,-2.2),Vector3(0.032,0.035,22.72),"7d8383")
	for x in [-8.44,-2.44,3.56,8.36]:
		for z in [-5.918,1.241,7.2]:
			k.box(Vector3(x,4.794,z),Vector3(0.687,0.069,0.673),"565e60")
			for j in 11:
				k.box(Vector3(x,4.754,z-0.284+j*0.057),Vector3(0.634,0.022,0.029),"a0a4a1")
	for i in 6:
		var x := -9.0+i*3.6
		for z in [-11.1,-5.7,-1.13,3.37,7.191]:
			k.box(Vector3(x,4.47,z),Vector3(0.237,0.131,2.846),"4b5357")
			for dz in [-1,1]:
				k.box(Vector3(x,4.693,z+dz),Vector3(0.019,0.334,0.019),INK)
			if i in [1,3,4] and z in [-5.7,3.37]:
				light_at(Vector3(x,4.274,z),"fffaf3",0.48,6.1)
	light_at(Vector3(5,4.2,-11.1),"f5f8ff",0.68,7.2)
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		for z in [-11.1,-5.7,-1.13,3.37,7.191]:
			k.box(Vector3(-9+i*3.6,4.393,z),Vector3(0.198,0.039,2.812),LIGHT)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lamp := k.finish(self)
	lamp.material_override = white
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preload("res://src/wayfinding.gd").install(self)

func _outside():
	surface(Vector3(0,-0.204,0),Vector3(87,0.196,87),"asphalt_02","b7babc",Vector2(18,18))
	k.box(Vector3(0,-0.15,0),Vector3(26.56,0.233,24.76),"a5a59f")
	for i in range(-9,10):
		k.box(Vector3(i*3,-0.092,15.1),Vector3(1.4,0.015,0.097),LIGHT)
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Separate blocks for camera culling on each side of the storefront.
	for side in [-1,1,0]:
		for i in range(-3,4):
			var p := Vector3(side*24,0,i*6.7) if side else Vector3(i*6.7,0,24)
			var h := 7.84+posmod(i*7+side,4)*2.8
			var wall:String = ["876958","b1afa1","ae8a74","827570"][posmod(i+side,4)]
			k.box(p+Vector3.UP*h/2,Vector3(6.68,h,6.68),wall)
			for j in floori(h/2.8):
				for dx in [-2,0,2]:
					var offset := Vector3(-side*3.36,1.66+j*2.8,dx) if side else Vector3(dx,1.66+j*2.8,-3.36)
					k.box(p+offset,Vector3(0.11,1.72,1.465) if side else Vector3(1.465,1.72,0.11),"495865")
					k.box(p+offset,Vector3(0.15,1.719,0.057) if side else Vector3(0.057,1.719,0.15),"aba79c")
				k.box(p+Vector3.UP*(2.747+j*2.8),Vector3(6.751,0.133,6.751),"c9beb0")
			k.box(p+Vector3.UP*3.11,Vector3(7.138,0.248,7.138),TEAL)
			if i%2==0:
				var pos := p*0.772
				k.cyl(pos+Vector3.UP*1.8,0.19,3.6,"615042")
				for j in 17:
					var v := Vector3(sin(j*2.4)*1.24,2.94+j*0.105,cos(j*2.4)*1.26)
					k.ball(pos+v,Vector3(2.5,2.161,2.3),["445c38","627443","788951","546b45"][j%4])
		k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-12.64,12.64]:
		for z in [-3.76,10.48]:
			var lamp := preload("res://art/props/street_lamp_01.glb").instantiate()
			add_child(lamp)
			lamp.position = Vector3(x,0,z)

func _plant(at:Vector3):
	body(at+Vector3.UP*0.4,Vector3(0.88,0.8,0.88))
	var plant := preload("res://art/props/potted_plant_01.glb").instantiate()
	add_child(plant)
	plant.position = at
	plant.scale = Vector3.ONE*1.31
	Contact.add(self,at+Vector3.UP*0.008,1.33,1.33)

func _clock(at:Vector3,yaw:float):
	var dial := preload("res://src/wall_clock.gd").new()
	dial.position = at
	if yaw==0: dial.scale = Vector3.ONE*0.84
	dial.rotation.y = yaw
	add_child(dial)
	clocks.append(dial)

func set_minutes(minutes:int):
	if last_minute==minutes: return
	last_minute = minutes
	register_time.text = preload("res://src/hud_copy.gd").clock(minutes)
	for dial in clocks: dial.sync(minutes)

func _register():
	var p := L.COUNTER
	body(p+Vector3.UP*0.55,Vector3(1.36,1.12,3.51),"till")
	body(p+Vector3(0.49,1.39,1.21),Vector3(0.45,0.54,0.91),"till")
	k.box(Vector3(0,0.5,0),Vector3(1.24,0.96,3.35),"454e50")
	Contact.add(self,p+Vector3.UP*0.009,2.46,4.62)
	for dx in [-0.628,0.628]:
		surface(p+Vector3(dx,0.533,0),Vector3(3.28,0.595,0.027),"oak_veneer_01","bca689",Vector2(1.961,0.442),Vector3(0,PI/2,0))
	for dx in [-0.613,0.338]:
		k.box(Vector3(dx,1.061,0),Vector3(0.055,0.118,3.453),"b2b5b2")
		for z in [-1.54,-0.814,0.817,1.542]:
			k.cyl(Vector3(dx,1.122,z),0.022,0.007,INK)
	for side in [-1,1]:
		k.cyl(Vector3(-0.141,1.017,side*1.657),0.067,0.891,"808984",Vector3(0,0,PI/2))
	k.box(Vector3(0,0.15,0),Vector3(1.26,0.14,3.37),INK)
	k.box(Vector3(0,0.93,0),Vector3(1.36,0.18,3.51),"9d9f9e")
	k.box(Vector3(-0.141,1.025,0),Vector3(0.88,0.04,3.34),INK)
	for z in range(-7,8):
		k.box(Vector3(-0.14,1.047,z*0.229),Vector3(0.88,0.007,0.013),"3d4143")
	k.box(Vector3(-0.12,1.078,0),Vector3(0.77,0.064,0.61),"acbaba")
	k.box(Vector3(-0.12,1.113,0),Vector3(0.63,0.02,0.5),"233848")
	k.box(Vector3(-0.12,1.129,0),Vector3(0.55,0.01,0.024),"ff5446")
	k.box(Vector3(0.48,1.155,1.21),Vector3(0.089,0.277,0.15),INK)
	k.box(Vector3(0.51,1.462,1.21),Vector3(0.105,0.52,0.85),INK)
	k.box(Vector3(0.569,1.462,1.21),Vector3(0.016,0.425,0.754),"112534")
	k.box(Vector3(0.51,1.07,0.62),Vector3(0.29,0.08,0.42),INK)
	for i in 3:
		for j in 4:
			k.box(Vector3(0.43+0.081*i,1.116,0.486+j*0.09),Vector3(0.063,0.018,0.07),MINT if j==3 else LIGHT)
	k.box(Vector3(-0.49,1.161,-0.417),Vector3(0.072,0.21,0.069),INK)
	k.box(Vector3(-0.49,1.307,-0.417),Vector3(0.119,0.249,0.201),INK,Vector3(0,0,0.274))
	k.box(Vector3(-0.556,1.339,-0.417),Vector3(0.019,0.147,0.139),"64b2a1",Vector3(0,0,0.274))
	k.box(Vector3(0.582,1.608,1.21),Vector3(0.015,0.057,0.735),"45706c")
	k.finish(self,p)
	register_progress = label3(p+Vector3(0.595,1.61,1.304),"Рябина   /   Касса",0.037,LIGHT,PI/2)
	register_time = label3(p+Vector3(0.595,1.61,0.959),"08:00",0.042,LIGHT,PI/2)
	register_total = label3(p+Vector3(0.583,1.467,1.21),"",0.116,MINT,PI/2)
	register_cash = label3(p+Vector3(0.583,1.306,1.21),"",0.049,LIGHT,PI/2)
	label3(p+Vector3(-0.646,0.55,0),"Касса",0.24,LIGHT,-PI/2)
	for i in 6:
		for side in [-1,1]:
			k.box(L.queue_point(i)+Vector3(0.079*side,0.012,0),Vector3(0.171,0.008,0.042),"ab854b",Vector3(0,side*0.5,0))
	k.finish(self)

func _make_till_marks():
	var p := L.COUNTER
	for i in 6:
		k.box(Vector3(-0.25+i*0.062,1.053,0.42+sin(i*4.3)*0.13),Vector3(0.055+i*0.009,0.0015,0.015),"816d58",Vector3(0,i*0.78,0))
	till_marks = k.finish(self,p)
	till_marks.hide()

func _dock():
	_slab(Vector3(3.28,2.45,-13.6),Vector3(13.6,4.9,0.29),INK)
	for x in [-3.46,10.05]:
		_slab(Vector3(x,2.45,-10.65),Vector3(0.27,4.9,5.85),TEAL)
	for i in 16:
		k.box(Vector3(2.25,0.13+0.21*i,-13.37),Vector3(7.2,0.196,0.195),"7a969e")
	label3(Vector3(2.25,3.95,-13.41),"З О Н А    Р А З Г Р У З К И",0.38)
	for z in [-9.4,-12.1]:
		k.box(Vector3(-3.3,2.1,z),Vector3(0.05,1.37,1.91),INK)
		label3(Vector3(-3.26,2.1,z),"БЛОК  01" if z>-11 else "БЛОК  02",0.32,LIGHT,PI/2)
	for y in [0.26,0.47,3.8]:
		k.box(Vector3(1.82,y,-8.01),Vector3(6.64,0.107,0.085),ORANGE if y>0.3 else INK)
	for i in 12:
		var p := L.dock_point(i)
		var tag := label3(p+Vector3(0.39,0.017,0),L.dock_name(p),0.137,"fff4c4")
		tag.rotation = Vector3(-PI/2,PI/2,0)
		for dx in [-0.477,0.477]:
			k.box(p+Vector3(dx,0.017,0),Vector3(0.04,0.018,0.94),"fff4c4")
			k.box(p+Vector3(0,0.017,dx),Vector3(0.98,0.018,0.04),"fff4c4")
	for i in 14:
		k.box(Vector3(5.55,0.016,-13.12+i*0.365),Vector3(0.42,0.021,0.19),ORANGE,Vector3(0,0.42,0))
	for i in 2:
		var base := Vector3(8.35,0.03+i*0.198,-12.55)
		for x in [-1.049,0,1.049]:
			k.box(base+Vector3(x,0.071,0),Vector3(0.132,0.132,1.389),"9f7753")
		for z in range(-4,5):
			k.box(base+Vector3(0,0.151,z*0.156),Vector3(2.36,0.034,0.132),"c29b70" if z%2 else "b78d64")
			for x in [-1.049,0,1.049]: k.cyl(base+Vector3(x,0.17,z*0.156),0.016,0.005,"665846")
	body(Vector3(8.35,0.21,-12.55),Vector3(2.36,0.42,1.4))
	for x in [-1.411,5.918]:
		k.box(Vector3(x,1.723,-13.1),Vector3(0.221,3.373,0.275),INK)
		for i in 5: k.box(Vector3(x,0.174+i*0.26,-12.953),Vector3(0.211,0.113,0.028),ORANGE)
	for z in [-9.15,-11.2]:
		k.box(Vector3(-3.28,3.12,z),Vector3(0.211,0.382,0.26),"687778")
	for y in [3.51,3.632]:
		k.cyl(Vector3(-3.22,y,-10.691),0.084,5.44,"899193",Vector3(PI/2,0,0))
	k.finish(self)

	_cleaning_station()

func _cleaning_station():
	var p := L.MOP_STAND
	body(p+Vector3.UP*0.98,Vector3(0.78,1.96,0.37),"mop_stand")
	k.box(Vector3(0,1.02,-0.146),Vector3(0.75,1.95,0.065),INK)
	k.box(Vector3(0,1.01,-0.104),Vector3(0.707,1.87,0.031),"57716d")
	k.box(Vector3(0,1.85,-0.078),Vector3(0.71,0.196,0.032),CREAM)
	k.box(Vector3(0,0.055,0.01),Vector3(0.756,0.08,0.348),INK)
	for y in [0.42,1.43]:
		k.box(Vector3(0,y,-0.04),Vector3(0.21,0.065,0.103),INK)
		for side in [-1,1]:
			k.cyl(Vector3(0.047*side,y,0.031),0.044,0.067,"e9dfc5")
	k.finish(self,p)
	label3(p+Vector3(0,1.85,-0.055),"УБОРКА",0.108,INK)
	k.box(Vector3(0,0.119,0.03),Vector3(0.55,0.043,0.19),"c6e4da")
	k.box(Vector3(0,0.155,0.03),Vector3(0.49,0.04,0.138),"225758")
	k.cyl(Vector3(0,0.201,0.03),0.077,0.102,INK,Vector3(0,0,PI/2))
	k.cyl(Vector3(0,0.916,0.03),0.034,1.44,"d6dada")
	k.cyl(Vector3(0,1.565,0.03),0.049,0.216,"174342")
	k.cyl(Vector3(0,1.483,0.03),0.051,0.026,MINT)
	parked_mop = k.finish(self,p)

var finishes := {}
func surface(at:Vector3,size:Vector3,key:String,tint:String,repeat:Vector2,rot:=Vector3.ZERO) -> MeshInstance3D:
	var id := key+tint+str(repeat)
	if not finishes.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(tint)
		m.roughness = 0.63
		m.metallic_specular = 0.16
		m.uv1_scale = Vector3(repeat.x,repeat.y,1)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var path := "res://art/surfaces/"+key
		m.albedo_texture = load(path+"_diff_1k.jpg")
		if key=="oak_veneer_01":
			m.roughness_texture = load(path+"_arm_1k.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		finishes[id] = m
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = size
	node.material_override = finishes[id]
	node.position = at
	node.rotation = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func light_at(p:Vector3,hue:String,power:float,radius:float):
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(hue)
	lamp.light_energy = power
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.24
	lamp.position = p
	add_child(lamp)

func rack(i:int):
	var at:Vector3 = L.RACKS[i]
	var first := get_child_count()
	var cold := i in [8,9,L.COOLER]
	var shell := "323b40" if cold else "c3c6c4"
	var rail := "192327"
	var h := 2.45 if cold else 2.18
	var collider := body(at+Vector3.UP*h/2,Vector3(2.82,h,0.94),"rack",i)
	k.box(Vector3(0,0.086,0),Vector3(2.721,0.16,0.825),rail)
	k.box(Vector3(0,0.191,0),Vector3(2.79,0.104,0.923),shell)
	k.box(Vector3(0,h/2,-0.397),Vector3(2.788,h,0.123),"647782" if cold else "969b99")
	for x in [-1.365,0.0,1.365]:
		k.box(Vector3(x,1.125,-0.31),Vector3(0.048,2.035,0.058),shell)
		for j in 17:
			k.box(Vector3(x,0.319+0.107*j,-0.277),Vector3(0.016,0.051,0.009),"434d4f")
	for side in [-1,1]:
		var x:float = 1.366*side
		k.box(Vector3(x,h/2,0),Vector3(0.078,h,0.921),shell)
		k.box(Vector3(x,h/2,0.455),Vector3(0.083,h,0.029),rail)
		k.box(Vector3(x*1.03,h/2,0),Vector3(0.018,h-0.18,0.793),"273033" if cold else "aaaca7")
		for y in [0.18,h-0.18]:
			for z in [-0.32,0.32]:
				k.cyl(Vector3(x*1.039,y,z),0.032,0.009,rail,Vector3(0,0,PI/2))
	for row in 4:
		var y := L.BASE+row*L.PITCH
		# Occlusion at folds in the metal. All gradients share the rack surface.
		var back := Color("778b97" if cold else "a0a5a3")
		var edge := back.darkened(0.32)
		k.gradient_panel(Vector3(0,y,-0.334),Vector3.UP*0.108,2.69,edge,back)
		k.gradient_panel(Vector3(0,y+0.108,-0.334),Vector3.UP*0.174,2.69,back,back)
		k.gradient_panel(Vector3(0,y+0.282,-0.334),Vector3.UP*0.145,2.69,back,edge)
		var enamel := Color("cad8dd" if cold else "dbdcd7")
		k.box(Vector3(0,y-0.02,0),Vector3(2.704,0.036,0.926),enamel)
		k.gradient_panel(Vector3(0,y,0.463),Vector3.FORWARD*0.797,2.704,enamel,enamel.darkened(0.33))
		k.box(Vector3(0,y-0.043,0.459),Vector3(2.693,0.085,0.028),rail)
		k.box(Vector3(0,y-0.043,0.475),Vector3(2.657,0.058,0.008),"374144")
		k.box(Vector3(0,y-0.005,0.475),Vector3(2.687,0.008,0.012),shell)
		for x in [-1.29,0,1.29]:
			k.box(Vector3(x,y-0.078,-0.026),Vector3(0.025,0.071,0.652),"818886",Vector3(-0.068,0,0))
		k.box(Vector3(0,y-0.044,0.481),Vector3(0.335,0.081,0.009),"fbf9ed")
		k.box(Vector3(-0.146,y-0.044,0.488),Vector3(0.039,0.08,0.006),"dd9c43")
		for j in 9:
			k.box(Vector3(0.076+j*0.009,y-0.044,0.489),Vector3(0.002+0.003*(j%3),0.046,0.003),rail)
		price_tags.append(label3(at+Vector3(-0.031,y-0.043,0.492),"",0.069,"121b1f"))
	if cold:
		k.box(Vector3(0,2.269,0),Vector3(2.81,0.375,0.947),rail)
		for y in range(5): k.box(Vector3(0,2.335+0.024*y,0.473),Vector3(2.67,0.009,0.008),"596068")
		for x in [-1.271,1.271]:
			k.box(Vector3(x,1.182,0.377),Vector3(0.03,1.91,0.036),"e1ffff")
		for x in [-0.64,0.64]:
			_glass(at+Vector3(x,1.19,0.466),Vector3(1.267,1.805,0.01))
			for y in [0.964,1.484]:
				k.box(Vector3(x*0.52,y,0.509),Vector3(0.03,0.035,0.085),"626b6c")
			k.cyl(Vector3(x*0.52,1.224,0.554),0.031,0.594,"bdc8c9")
		label3(at+Vector3(0,2.214,0.481),"ОХЛАЖДЁННЫЕ   •   +4 °C" if i==8 else ("ПРОХЛАДНЫЕ НАПИТКИ" if i==L.COOLER else "МОРОЗИЛЬНАЯ   •   −18 °C"),0.129,"eefcff")
		light_at(at+Vector3(0,1.78,0.613),"b8e3ff",0.36,2.71)
	else:
		k.box(Vector3(0,2.139,0),Vector3(2.811,0.082,0.929),shell)
		k.box(Vector3(0,2.128,0.472),Vector3(2.802,0.039,0.012),rail)
	var visual := k.finish(self,at)
	Contact.add(visual,Vector3.UP*0.009,3.72,1.72)
	if not cold:
		for side in [-1,1]:
			var panel := surface(at+Vector3(1.423*side,h/2,0),Vector3(0.781,h-0.218,0.024),"oak_veneer_01","d5c6b0",Vector2(0.487,1.1),Vector3(0,PI*0.5,0))
			panel.reparent(visual)
	if i==L.PROMO:
		k.box(at+Vector3(0,2.36,0),Vector3(2.8,0.41,0.13),CHERRY)
		for side in [-1,1]:
			k.box(at+Vector3(side*1.36,1.16,0.49),Vector3(0.06,2.23,0.04),CHERRY)
		k.finish(self)
		label3(at+Vector3(0,2.36,0.08),"ВЫБОР НЕДЕЛИ",0.2,CREAM)
		label3(at+Vector3(0,2.36,-0.08),"ВЫБОР НЕДЕЛИ",0.2,CREAM,PI)
	var nodes := []
	for j in range(first,get_child_count()): nodes.append(get_child(j))
	rack_nodes.append({"visual":visual,"body":collider,"nodes":nodes})
	built += 1

var floor_mat:ShaderMaterial
var plaster := []
var strips := []
var last_finish := -1

func decorate(decor:Dictionary):
	if last_finish==hash(decor): return
	last_finish = hash(decor)
	floor_mat.set_shader_parameter("finish",decor.get("floor",0))
	for wall in plaster:
		wall.material_override.albedo_color = Color(["e6e5dc","93ad98","c78870"][decor.get("walls",0)])
	var level:int = decor.get("lights",0)
	if level and not strips:
		for x in [-5.8,0.2]:
			for z in [-1,3]:
				var p := Vector3(x,4.23,z)
				k.box(p,Vector3(2.4,0.087,0.13),"2a393a")
				k.box(p-Vector3.UP*0.058,Vector3(2.32,0.045,0.11),"fff6d8")
				for dx in [-0.9,0.9]: k.cyl(p+Vector3(dx,0.3,0),0.015,0.6,"697070")
				strips.append(k.finish(self))
				light_at(p-Vector3.UP*0.16,"fdf3e4",0.48,5.2)
				strips.append(get_child(-1))
	for piece in strips:
		piece.visible = level>0
		if piece is OmniLight3D: piece.light_color = Color("ffd099" if level==1 else "eff8ff")
