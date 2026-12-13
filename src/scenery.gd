extends Node3D

const L = preload("res://src/layout.gd")
const Kit = preload("res://src/mesh_kit.gd")
const INK = "183e48"
const TEAL = "0b8881"
const LIGHT = "fbfaf0"
const ORANGE = "ff793e"
const MINT = "88efd0"
const WOOD = "daa36c"
var k := Kit.new()
var sun:DirectionalLight3D
var labels := []
var sign:Label3D
var doors := []
var price_tags := []
var built := 0
var rack_nodes := []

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
	mat.albedo_color = Color(0.35,0.82,0.93,0.14)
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
	e.ambient_light_energy = 0.75
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54,-33,0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 0.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 36
	sun.shadow_bias = 0.055
	add_child(sun)
	_shell()
	_ceiling()
	_outside()
	_register()
	_dock()
	_plant(Vector3(-9.65,0,7.3))
	_plant(Vector3(-9.65,0,-6.8))
	for i in 10:
		rack(i)

func _shell():
	_slab(Vector3(0,-0.15,-2.35),Vector3(21.3,0.3,22.9),"889e9a")
	for x in range(-10,11):
		for z in range(-7,9):
			var color := "adbeb9" if (x+z)%2==0 else "c1cec8"
			if (x in [-3,-2] or z==5) and x<5:
				color = "8cc7bb" if (x+z)%2==0 else "9dd1c5"
			k.box(Vector3(x,0,z),Vector3(0.984,0.016,0.984),color)
	for x in [-10.65,10.65]:
		_slab(Vector3(x,0.45,0.56),Vector3(0.3,0.9,17.1),TEAL)
		_slab(Vector3(x,4.27,0.56),Vector3(0.3,1.4,17.1),LIGHT)
		body(Vector3(x,2,0.56),Vector3(0.3,3,17.1))
		_glass(Vector3(x,2.25,0.56),Vector3(0.025,2.7,17.1))
		for z in range(-8,10,2):
			k.box(Vector3(x,2.25,z),Vector3(0.31,2.7,0.083),INK)
		for y in [0.87,3.55,3.76]:
			k.box(Vector3(x,y,0.56),Vector3(0.42,0.1,17.1),WOOD if y<1 else TEAL)
		for i in 16:
			k.box(Vector3(x,4.25,i-7.3),Vector3(0.35,0.43,0.27),MINT if i%2 else ORANGE,Vector3(0.36,0,0))
	_slab(Vector3(-2.75,2.45,-7.85),Vector3(15.85,4.9,0.24),"f8edd6")
	_slab(Vector3(9.45,2.45,-7.85),Vector3(2.5,4.9,0.24),TEAL)
	_slab(Vector3(6.7,3.97,-7.85),Vector3(3.1,1.95,0.24),INK)
	for x in [5.15,8.25]:
		k.box(Vector3(x,1.51,-7.77),Vector3(0.18,3.02,0.39),TEAL)
	k.box(Vector3(-2.73,3.57,-7.69),Vector3(15.75,1.43,0.12),TEAL)
	k.box(Vector3(-2.73,2.81,-7.66),Vector3(15.75,0.12,0.15),ORANGE)
	label3(Vector3(-2.5,3.57,-7.61),"MEGA   /   RETAIL",0.79)
	for i in 4:
		for x in [-9.9,2.65]:
			k.box(Vector3(x+i*0.52,3.57,-7.6),Vector3(0.31,1.12,0.06),MINT if i<3 else ORANGE,Vector3(0,0,-0.33))
	label3(Vector3(6.7,3.56,-7.66),"СКЛАД   ↑",0.45)
	for xw in [Vector2(-5.1,10.95),Vector2(7.10,7.16)]:
		_slab(Vector3(xw.x,0.42,9),Vector3(xw.y,0.84,0.24),TEAL)
		body(Vector3(xw.x,2.1,9),Vector3(xw.y,3.4,0.17))
		_glass(Vector3(xw.x,2.4,9),Vector3(xw.y,3.1,0.03))
	for x in [-10.4,-7.8,-5.2,-2.6,0.42,3.58,5.95,8.35,10.4]:
		k.box(Vector3(x,2.28,9),Vector3(0.1,3.48,0.31),INK)
	k.box(Vector3(0,4.26,9),Vector3(21.3,1.35,0.35),TEAL)
	k.box(Vector3(2,3.29,9),Vector3(3.16,0.68,0.3),INK)
	label3(Vector3(2,3.3,8.83),"В Ы Х О Д",0.34,LIGHT,PI)
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		var parent := _glass(Vector3(2+side*0.77,1.48,9),Vector3(1.54,2.96,0.04))
		k.box(Vector3(0,0,0),Vector3(1.53,0.13,0.055),TEAL)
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
	k.box(Vector3(0,4.98,-2.2),Vector3(21.5,0.2,23.1),"d4e5e0")
	for z in range(-13,10,2):
		k.box(Vector3(0,4.83,z),Vector3(21.4,0.12,0.09),"a3bcb8")
	for x in [-9.6,-6.0,-2.45,1.0,4.65,8.3]:
		k.box(Vector3(x,4.79,-2),Vector3(0.095,0.16,22.85),"a3bcb8")
		for z in [-10.8,-5.5,-1.05,3.55,7.18]:
			k.box(Vector3(x,4.68,z),Vector3(0.59,0.12,2.45),INK)
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-9.6,-6.0,-2.45,1.0,4.65,8.3]:
		for z in [-10.8,-5.5,-1.05,3.55,7.18]:
			k.box(Vector3(x,4.6,z),Vector3(0.49,0.065,2.33),LIGHT)
	var lamp := k.finish(self)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.material_override = white
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for panel in [[-6.0,1.3,"01    БАКАЛЕЯ",TEAL],[0.68,1.3,"02    МАРКЕТ",ORANGE],[6.9,4.34,"03    КАССА",TEAL]]:
		var p := Vector3(panel[0],3.4,panel[1])
		for dx in [-1.22,1.22]:
			k.box(p+Vector3(dx,0.85,0),Vector3(0.035,1.2,0.035),INK)
		k.box(p,Vector3(3.35,0.68,0.16),panel[3])
		k.box(p-Vector3(0,0.35,0),Vector3(3.35,0.07,0.17),INK)
		label3(p+Vector3(0,0,0.09),panel[2],0.35)
		label3(p-Vector3(0,0,0.09),panel[2],0.35,LIGHT,PI)
	k.finish(self)

func _outside():
	k.box(Vector3(0,-0.32,0),Vector3(90,0.44,90),"92c77b")
	k.box(Vector3(0,-0.15,0),Vector3(27,0.22,24),"d9d4c3")
	k.box(Vector3(0,-0.13,14.18),Vector3(80,0.15,4.5),"77949d")
	for i in range(-10,11):
		k.box(Vector3(i*3,-0.049,14.18),Vector3(1.4,0.01,0.12),LIGHT)
	for i in range(-5,6):
		for side in [-1,1,0]:
			var p := Vector3(side*20,0,i*5.25) if side else Vector3(i*5.25,0,21)
			var h := 5.2+posmod(i*7+side,5)*1.62
			k.box(p+Vector3.UP*h/2,Vector3(5.2,h,5.2),["efb889","a9cacf","f9dda0","d9a395"][posmod(i+side,4)])
			k.box(p+Vector3.UP*h,Vector3(5.4,0.28,5.4),LIGHT)
			for j in floori(h/2.5):
				for dx in [-1.24,1.24]:
					var offset := Vector3(-side*2.6,1.6+j*2.6,dx) if side else Vector3(dx,1.6+j*2.6,-2.6)
					k.box(p+offset,Vector3(0.1,1.28,1.4) if side else Vector3(1.4,1.28,0.1),"668e9d")
			var tree := p*0.75
			k.cyl(tree+Vector3.UP,0.31,2.5,"986449")
			k.ball(tree+Vector3.UP*(2.5+posmod(i,3)*0.45),Vector3(2.9,3.1,2.9),"69bb69" if i%2 else "91c95c")
	k.finish(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _plant(at:Vector3):
	body(at+Vector3.UP*0.4,Vector3(0.88,0.8,0.88))
	k.part("taper",at+Vector3.UP*0.37,Vector3(0.86,0.74,0.86),ORANGE,Vector3(PI,0,0))
	k.cyl(at+Vector3.UP*0.704,0.9,0.14,WOOD)
	for i in 9:
		var rot := Vector3(0,i*2.35,0.45+0.12*(i%3))
		k.part("sphere",at+Vector3.UP*0.78+Basis.from_euler(rot)*Vector3.UP*0.64,
			Vector3(0.34,1.53,0.17),["4bad69","328453","89cb4d"][i%3],rot)
	k.finish(self)

func _register():
	var p := L.COUNTER
	body(p+Vector3.UP*0.55,Vector3(1.36,1.12,3.51),"till")
	body(p+Vector3(0.49,1.39,1.21),Vector3(0.45,0.54,0.91),"till")
	k.box(Vector3(0,0.5,0),Vector3(1.24,0.96,3.35),TEAL)
	k.box(Vector3(0,0.15,0),Vector3(1.26,0.14,3.37),INK)
	k.box(Vector3(0,0.93,0),Vector3(1.36,0.18,3.51),WOOD)
	k.box(Vector3(-0.141,1.025,0),Vector3(0.88,0.04,3.34),INK)
	for z in range(-7,8):
		k.box(Vector3(-0.14,1.047,z*0.229),Vector3(0.88,0.007,0.013),"356073")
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
	k.finish(self,p)
	labels.append(label3(p+Vector3(0.583,1.46,1.21),"0 ₽",0.159,MINT,PI/2))
	label3(p+Vector3(-0.631,0.55,0),"КАССА   01",0.26,LIGHT,-PI/2)
	for i in 6:
		k.cyl(L.queue_point(i)+Vector3.UP*0.014,0.54,0.008,TEAL)
		k.cyl(L.queue_point(i)+Vector3.UP*0.021,0.42,0.006,"c2e8dd")
	k.finish(self)

func _dock():
	_slab(Vector3(4.1,2.45,-13.6),Vector3(12,4.9,0.29),INK)
	for x in [-1.82,10.05]:
		_slab(Vector3(x,2.45,-10.65),Vector3(0.27,4.9,5.85),TEAL)
	for i in 16:
		k.box(Vector3(2.25,0.13+0.21*i,-13.37),Vector3(7.2,0.196,0.195),"7a969e")
	label3(Vector3(2.25,3.95,-13.41),"З О Н А    Р А З Г Р У З К И",0.38)
	for z in [-9.4,-12.1]:
		k.box(Vector3(-1.65,2.1,z),Vector3(0.05,1.37,1.91),INK)
		label3(Vector3(-1.608,2.1,z),"БЛОК  01" if z>-11 else "БЛОК  02",0.32,LIGHT,PI/2)
	for y in [0.26,0.47,3.8]:
		k.box(Vector3(1.7,y,-8.01),Vector3(6.88,0.107,0.085),ORANGE if y>0.3 else INK)
	for i in 12:
		var p := L.dock_point(i)
		for dx in [-0.477,0.477]:
			k.box(p+Vector3(dx,0.017,0),Vector3(0.04,0.018,0.94),"fff4c4")
			k.box(p+Vector3(0,0.017,dx),Vector3(0.98,0.018,0.04),"fff4c4")
	for i in 14:
		k.box(Vector3(5.55,0.016,-13.12+i*0.365),Vector3(0.42,0.021,0.19),ORANGE,Vector3(0,0.42,0))
	for i in 4:
		k.box(Vector3(8.35,0.055+0.105*i,-12.55),Vector3(2.36,0.096,1.4),WOOD)
	body(Vector3(8.35,0.21,-12.55),Vector3(2.36,0.42,1.4))
	for x in [7.6,8.4,9.2]:
		k.box(Vector3(x,0.42,-12.55),Vector3(0.09,0.018,1.4),"966d4a")
	k.finish(self)

func rack(i:int):
	var at:Vector3 = L.RACKS[i]
	var cold := i==8 or i==9
	var trim:String = "45c0ed" if cold else [TEAL,ORANGE][i%2]
	var h := 2.45 if cold else 2.18
	var collider := body(at+Vector3.UP*h/2,Vector3(2.82,h,0.94),"rack",i)
	k.box(Vector3(0,0.097,0),Vector3(2.7,0.18,0.81),INK)
	k.box(Vector3(0,h/2,-0.395),Vector3(2.79,h,0.117),"a0d4de" if cold else "e3daca")
	for x in [-1.354,1.354]:
		k.box(Vector3(x,h/2,0),Vector3(0.105,h,0.92),INK if cold else WOOD)
		k.box(Vector3(x,h/2,0.462),Vector3(0.112,h,0.055),trim)
		for j in 5:
			k.box(Vector3(x*1.04,0.39+j*0.334,0),Vector3(0.03,0.125,0.98),trim if j%2 else LIGHT,Vector3(0.25,0,0))
	for j in 4:
		var height := L.BASE+j*L.PITCH
		k.box(Vector3(0,height-0.058,0),Vector3(2.65,0.116,0.93),LIGHT)
		k.box(Vector3(0,height-0.058,0.455),Vector3(2.65,0.102,0.032),trim)
		for x in [-0.82,0,0.82]:
			k.box(Vector3(x,height-0.058,0.477),Vector3(0.317,0.095,0.015),"fff4bb")
			if x!=0:
				for bar in 5:
					k.box(Vector3(x-0.095+bar*0.038,height-0.058,0.487),Vector3(0.013+0.012*(bar%2),0.055,0.008),INK)
		price_tags.append(label3(at+Vector3(0,height-0.058,0.49),"",0.082,INK))
	if cold:
		for x in [-1.26,1.26]:
			k.box(Vector3(x,1.18,0.29),Vector3(0.04,1.88,0.056),"ecffff")
		k.box(Vector3(0,2.264,0),Vector3(2.84,0.374,0.95),INK)
		label3(at+Vector3(0,2.26,0.486),"✳   ХОЛОД   ✳",0.23,"b4f7ff")
	else:
		k.box(Vector3(0,h-0.053,0),Vector3(2.84,0.11,0.95),trim)
	rack_nodes.append({"visual":k.finish(self,at),"body":collider})
	built += 1
