extends Node3D
const Kit = preload("res://src/mesh_kit.gd")
const Portrait = preload("res://art/props/portrait.obj")
const Contact = preload("res://src/contact.gd")
const COATS = ["445868","a36a4a","3a4942","b9a891","7d3845","546878","38373a","c09354","415c61","725756","586249","804c33"]
const HAIR = ["332821","39271d","201e20","705141","b28450","33302d","898581"]
const SKIN = ["dba080","9f6448","e4b596","be8568","935938","e9b397"]
const TROUSERS = ["273239","323e4f","443f39","4b5155","344758"]
var hips := Node3D.new()
var torso:MeshInstance3D
var head:MeshInstance3D
var legs := []
var arms := []
var phase := 0.0
var gait := 0.0
var reach := 0.0
var k := Kit.new()

func setup(i:int,cache:Dictionary):
	phase = i*1.1
	var skin:String = SKIN[i%6]
	var hair:String = HAIR[i%7]
	var coat:String = COATS[i]
	var pants:String = TROUSERS[i%5]
	var slim := i%2==0
	if not cache.has(i):
		cache[i] = _tailor(i,skin,hair,coat,pants,slim)
	var style:Dictionary = cache[i]
	add_child(hips)
	torso = _piece(hips,style.jacket,Vector3.UP*0.924)
	head = _piece(torso,style.hair,Vector3(0,0.596,0.004))
	_piece(head,Portrait,Vector3.ZERO).material_override = style.face
	head.scale = Vector3(0.94 if slim else 1.03,1.0,1.0)
	for side in [-1,1]:
		var leg := _piece(hips,style.pants,Vector3(side*0.092,0.911,0))
		_piece(leg,style.shin,Vector3(0,-0.431,0))
		legs.append(leg)
		var upper := _piece(torso,style.sleeve,Vector3(side*(0.183 if slim else 0.211),0.498,0))
		_piece(upper,style.lower,Vector3(0,-0.283,0))
		arms.append(upper)
	Contact.add(self,Vector3.UP*0.011,0.79,0.635)
	var stature:float = [0.943,1.038,0.984,1.009,0.969,1.057][i%6]
	scale = Vector3(stature,stature,stature)

func _piece(parent:Node3D,mesh:Mesh,at:Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part

func _tailor(i:int,skin:String,hair:String,coat:String,pants:String,slim:bool) -> Dictionary:
	var pieces := {}
	var cloth := Color(coat)
	var trim := cloth.darkened(0.32)
	var fabric := Color(pants)
	var zip := i%3!=1
	var across := 0.349 if slim else 0.416
	var waist := 0.29 if slim else 0.363
	var depth := 0.244 if slim else 0.282
	k.loft([[-0.086,0.312,0.219],[-0.032,0.338,0.239],[0.099,0.31,0.219]],pants)
	k.loft([[-0.035,0.393,0.285],[0.091,0.377,0.265],[0.237,waist,depth-0.017],[0.398,across,depth,0,0.017],[0.504,across,0.218],[0.548,across*0.832,0.184],[0.592,0.157,0.147]],coat,20)
	k.loft([[-0.041,0.396,0.288],[-0.019,0.398,0.29]],trim)
	k.cyl(Vector3(0,0.607,0.006),0.115,0.156,skin)
	k.loft([[0.55,0.205,0.189],[0.604,0.167,0.163],[0.611,0.115,0.128]],trim)
	if zip:
		for a in [[0.037,0.155,0.138,0.06],[0.176,0.14,(depth-0.015)/2,0],[0.318,0.183,depth/2+0.006,0.188],[0.453,0.139,depth/2-0.002,-0.323],[0.542,0.091,0.106,-0.4]]:
			k.box(Vector3(0,a[0],a[2]),Vector3(0.013,a[1],0.014),trim,Vector3(a[3],0,0))
		for s in [-1,1]:
			k.box(Vector3(s*0.122,0.114,0.103),Vector3(0.016,0.142,0.019),trim,Vector3(-0.02,s*0.64,s*0.327))
	else:
		for y in [0.31,0.356,0.402]:
			k.loft([[y,across+0.006,depth+0.011,0,0.016],[y+0.015,across+0.006,depth+0.011,0,0.016]],cloth.lightened(0.38))
	if i%4==0:
		k.loft([[0.528,0.241,0.207],[0.582,0.212,0.202],[0.62,0.175,0.176]],"bc925d")
		k.box(Vector3(-0.056,0.418,depth*0.5+0.017),Vector3(0.083,0.284,0.023),"bc925d",Vector3(-0.086,0.09,-0.137))
	pieces.jacket = k.bake()
	k.loft([[-0.449,0.132,0.149],[-0.384,0.146,0.161],[-0.142,0.172,0.211],[0.024,0.176,0.226]],pants)
	k.ball(Vector3(0,-0.425,0),Vector3(0.134,0.136,0.151),pants)
	pieces.pants = k.bake()
	k.loft([[-0.392,0.127,0.133],[-0.364,0.114,0.134],[-0.308,0.121,0.134],[-0.147,0.144,0.165,0,-0.012],[0,0.132,0.148]],fabric.darkened(0.05))
	k.loft([[-0.466,0.125,0.264,0,0.052],[-0.438,0.126,0.271,0,0.052],[-0.416,0.111,0.251,0,0.052],[-0.361,0.108,0.136]],"372e2c" if i%2 else "e3dfd1",14,0.61)
	k.loft([[-0.473,0.124,0.264,0,0.052],[-0.449,0.128,0.272,0,0.052]],"938982",14,0.61)
	pieces.shin = k.bake()

	k.loft([[-0.31,0.101],[-0.255,0.123],[-0.142,0.134,0.141],[-0.064,0.152,0.16],[-0.022,0.15,0.166],[0.012,0.133,0.137],[0.038,0.089,0.104],[0.049,0.001,0.001]],coat)
	pieces.sleeve = k.bake()
	k.ball(Vector3.ZERO,Vector3.ONE*0.111,coat)
	k.loft([[-0.255,0.087],[-0.226,0.084],[-0.111,0.111],[0.002,0.107]],coat)
	k.cyl(Vector3(0,-0.244,0),0.091,0.027,trim)
	k.loft([[-0.404,0.026,0.05,0,0.007],[-0.362,0.053,0.084],[-0.292,0.046,0.086],[-0.247,0.056,0.057]],skin,10)
	k.ball(Vector3(0,-0.32,0.043),Vector3(0.034,0.064,0.032),skin)
	pieces.lower = k.bake()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(skin)
	mat.roughness = 0.84
	pieces.face = mat
	# Face coordinates refer to the cropped CC0 MakeHuman mesh, facing local +Z.
	for dir in [-1,1]:
		var x:float = dir*0.033
		k.ball(Vector3(x,0.135,0.105),Vector3(0.029,0.011,0.013),"c9b8a5")
		k.ball(Vector3(x,0.135,0.111),Vector3(0.011,0.011,0.004),"382924")
		k.part("sphere",Vector3(x,0.153,0.113),Vector3(0.043,0.006,0.007),hair,Vector3(0,dir*0.364,-dir*0.1))
		if i%4==1:
			for y in [0.12,0.15]:
				k.box(Vector3(x,y,0.123),Vector3(0.057,0.003,0.004),"302b2a")
			for dx in [-0.027,0.027]:
				k.box(Vector3(x+dx,0.135,0.123),Vector3(0.003,0.031,0.004),"302b2a")
			k.box(Vector3(dir*0.067,0.142,0.075),Vector3(0.004,0.004,0.101),"302b2a",Vector3(0,-dir*0.139,0))
			k.box(Vector3(0,0.139,0.126),Vector3(0.019,0.003,0.004),"302b2a")
	k.ball(Vector3(0,0.066,0.126),Vector3(0.045,0.006,0.008),"90584b")
	k.loft([[0.155,0.169,0.168,0,0.009],[0.195,0.168,0.214,0,0.024],[0.232,0.145,0.199,0,0.019],[0.26,0.102,0.126,0,0.022],[0.271,0.001,0.001]],hair,20)
	k.ball(Vector3(0,0.162,-0.022),Vector3(0.168,0.169,0.124),hair)
	if slim or i%3!=0:
		k.part("sphere",Vector3(-0.014,0.222,0.092),Vector3(0.149,0.067,0.086),hair,Vector3(0.026,0.07,0.25))
	if slim:
		if i%4==2:
			k.ball(Vector3(0,0.24,-0.054),Vector3(0.131,0.124,0.114),hair)
		else:
			k.loft([[-0.046,0.178,0.095,0,-0.047],[0.043,0.192,0.126,0,-0.042],[0.172,0.163,0.114,0,-0.033]],hair)
			for side in [-1,1]:
				k.ball(Vector3(side*0.075,0.107,0.031),Vector3(0.052,0.247,0.09),hair)
	elif i%3==0:
		k.loft([[0.169,0.186,0.245,0,0.032],[0.223,0.181,0.24,0,0.028],[0.276,0.119,0.172,0,0.031],[0.287,0.001,0.001]],trim)
		k.ball(Vector3(0,0.178,0.116),Vector3(0.187,0.018,0.179),trim)
	pieces.hair = k.bake()
	return pieces

func pose(dt:float,walking:bool,mode:String):
	phase += dt
	gait = move_toward(gait,1.0 if walking else 0.0,dt*7)
	reach = move_toward(reach,1.0 if not walking and mode in ["shop","ready"] else 0.0,dt*4.2)
	var t := phase*10.4
	hips.position.y = absf(cos(t))*gait*0.028
	torso.position.y = 0.924+sin(phase*2.7)*0.004
	torso.rotation.y = sin(t)*0.087*gait+sin(phase*1.4)*0.034
	head.rotation.y = sin(phase*1.76)*0.081-torso.rotation.y*0.69
	head.rotation.x = 0.137*reach+0.044*sin(phase*1.98)
	for j in 2:
		var dir := 2*j-1
		var swing := sin(t)*dir*gait
		legs[j].rotation.x = swing*0.43-0.052*gait
		legs[j].get_child(0).rotation.x = maxf(0,cos(t)*dir)*gait*0.587
		arms[j].rotation.z = dir*(0.107+0.025*sin(phase))
		arms[j].rotation.x = -swing*0.316-0.026-(reach*0.79 if j==0 else 0.0)
		arms[j].get_child(0).rotation.x = -0.162-0.178*gait-(reach*0.642 if j==0 else 0.0)
