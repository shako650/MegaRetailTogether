extends Node3D
const Kit = preload("res://src/mesh_kit.gd")
const Portrait = preload("res://art/props/portrait.obj")
const Contact = preload("res://src/contact.gd")
const COATS = ["445868","a36a4a","3a4942","b9a891","7d3845","546878","3d4951","946039","415c61","725756","586249","804c33"]
const HAIR = ["332821","39271d","201e20","705141","b28450","33302d","898581"]
const SKIN = ["dba080","9f6448","e4b596","be8568","935938","e9b397"]
const TROUSERS = ["273239","323e4f","443f39","4b5155","344758"]
const Regular = preload("res://src/regular.gd")
const Neck = preload("res://art/characters/neck.gdshader")
const HEAD_REST = Vector3(0,0.575,0.012)
const NECK_ROOT = Vector3(0,0.549,-0.009)
const SKULL_BASE = Vector3(0,0.073,0.002)
var eyes:MeshInstance3D
var hips := Node3D.new()
var torso:MeshInstance3D
var head:MeshInstance3D
var legs := []
var arms := []
var phase := 0.0
var gait := 0.0
var reach := 0.0
var handoff := 0.0
var queue_time := 0.0
var watch_lift := 0.0
var watch_gaze := 0.0
var register_offset := Vector3.ZERO
var style_id := 0
var tote:MeshInstance3D
const Tailor = preload("res://art/characters/tailor.gdshader")
var wrist:MeshInstance3D
var hour_hand:MeshInstance3D
var minute_hand:MeshInstance3D
var bank_card:MeshInstance3D
var shadow:MeshInstance3D
var k := Kit.new()

func setup(i:int,cache:Dictionary):
	style_id = i
	phase = i*1.1
	var skin:String = SKIN[i%6]
	var hair:String = HAIR[i%7]
	var coat:String = COATS[i]
	var pants:String = TROUSERS[i%5]
	var slim := i%2==0
	var detailed := Regular.MODELS.has(i)
	if not cache.has(i):
		cache[i] = Regular.meshes(i) if detailed else _tailor(i,skin,hair,coat,pants,slim)
	var style:Dictionary = cache[i]
	add_child(hips)
	torso = _piece(hips,style.jacket,Vector3.UP*0.924)
	if detailed:
		head = _piece(torso,style.Portrait,HEAD_REST if i==7 else Vector3(0,0.588,0.018))
		eyes = _piece(head,style.Eyes,Vector3(0,0.132,0))
	else:
		head = _piece(torso,style.hair,Vector3(0,0.596,0.004))
		_piece(head,Portrait,Vector3.ZERO).material_override = style.face
		head.scale = Vector3(0.94 if slim else 1.03,1.0,1.0)
	for side in [-1,1]:
		var leg := _piece(hips,style.pants,Vector3(side*0.092,0.911,0))
		_piece(leg,style.shin,Vector3(0,-0.431,0))
		legs.append(leg)
		var shoulder := 0.183 if slim else 0.211
		if i==6: shoulder = 0.194
		if i==7: shoulder = 0.18
		var upper := _piece(torso,style.sleeve,Vector3(side*shoulder,0.498,0))
		var lower:Mesh = (style.grip if side<0 else style.payment) if detailed else style.lower
		_piece(upper,lower,Vector3(0,-0.283,0))
		arms.append(upper)
	if style.has("bag"):
		tote = _piece(self,style.bag,Vector3.ZERO)
	if i==7:
		var skin_material := ShaderMaterial.new()
		skin_material.shader = Neck
		head.material_override = skin_material
		head.extra_cull_margin = 0.15
		for j in 2:
			_fit(arms[j],-0.283,0.128,2*j-1)
			_fit(legs[j],-0.431,0.106,2*j-1)
		wrist = _piece(arms[0].get_child(0),style.watch,Vector3(0,-0.256,0))
		wrist.rotation.y = -PI/2
		hour_hand = _piece(wrist,style.HourHand,Vector3(0,0,0.0381))
		minute_hand = _piece(wrist,style.MinuteHand,Vector3(0,0,0.0386))
		sync_time(608.0)
	bank_card = _piece(arms[1].get_child(0),style.card,Vector3(0,-0.429,0.038))
	if detailed:
		bank_card.position = Vector3(0.043,-0.367,0.023)
		bank_card.rotation.z = 1.323
		if i==7:
			bank_card.position = Vector3(-0.074,-0.378,0.017)
			bank_card.rotation.x = -0.27
	bank_card.hide()
	Contact.add(self,Vector3.UP*0.011,0.79,0.635)
	shadow = get_child(-1)
	var stature:float = [0.943,1.038,0.984,1.009,0.969,1.057][i%6]
	if wrist: stature = 1.016
	scale = Vector3(stature,stature,stature)

func _fit(part:MeshInstance3D,at:float,width:float,side:int):
	var material := ShaderMaterial.new()
	material.shader = Tailor
	material.set_shader_parameter("joint",at)
	material.set_shader_parameter("falloff",width)
	material.set_shader_parameter("side",float(side))
	part.material_override = material
	part.extra_cull_margin = 0.59

func _axis(b:Basis) -> Vector4:
	var q := b.get_rotation_quaternion()
	if q.w<0: q = -q
	var direction := Vector3(q.x,q.y,q.z)
	if direction.length_squared()<0.0000001: return Vector4(0,1,0,0)
	var u := direction.normalized()
	return Vector4(u.x,u.y,u.z,q.get_angle())

func _bend(part:MeshInstance3D):
	var material:ShaderMaterial = part.material_override
	var fore:Node3D = part.get_child(0)
	material.set_shader_parameter("bend",_axis(fore.basis))
	material.set_shader_parameter("cap",_axis(part.basis.inverse()))

func sync_time(minutes:float):
	# The index for 12 o'clock lies on the thumb side of the right wrist.
	hour_hand.rotation.z = PI/2.0-TAU*fposmod(minutes,720.0)/720.0
	minute_hand.rotation.z = PI/2.0-TAU*fposmod(minutes,60.0)/60.0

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
	k.loft([[-0.051,0.409,0.309],[0.091,0.377,0.265],[0.237,waist,depth-0.017],[0.398,across,depth,0,0.017],[0.504,across,0.218],[0.548,across*0.832,0.184],[0.592,0.157,0.147]],coat,20)
	k.loft([[-0.055,0.411,0.313],[-0.037,0.412,0.313]],trim)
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
	k.loft([[-0.449,0.132,0.149],[-0.384,0.146,0.161],[-0.142,0.172,0.211],[0.024,0.15,0.185],[0.028,0.002,0.002]],pants)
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
			k.ball(Vector3(0,0.194,-0.086),Vector3(0.132,0.109,0.112),hair)
			for side in [-1,1]:
				k.ball(Vector3(side*0.076,0.154,0.034),Vector3(0.026,0.075,0.104),hair)
				k.ball(Vector3(side*0.081,0.091,0.027),Vector3(0.012,0.016,0.012),"e2b581")
		else:
			k.loft([[-0.046,0.178,0.095,0,-0.047],[0.043,0.192,0.126,0,-0.042],[0.172,0.163,0.114,0,-0.033]],hair)
			for side in [-1,1]:
				k.ball(Vector3(side*0.075,0.107,0.031),Vector3(0.052,0.247,0.09),hair)
	elif i%3==0:
		k.loft([[0.169,0.186,0.245,0,0.032],[0.223,0.181,0.24,0,0.028],[0.276,0.119,0.172,0,0.031],[0.287,0.001,0.001]],trim)
		k.ball(Vector3(0,0.178,0.116),Vector3(0.187,0.018,0.179),trim)
	pieces.hair = k.bake()
	k.box(Vector3.ZERO,Vector3(0.003,0.086,0.054),"256b6b")
	for dx in [-0.0012,0.0012]:
		k.box(Vector3(dx,-0.01,0),Vector3(0.001,0.009,0.054),"c7bfa3")
	pieces.card = k.bake()
	return pieces

func pose(dt:float,walking:bool,mode:String,mark:=Vector3.ZERO):
	phase += dt
	gait = move_toward(gait,1.0 if walking else 0.0,dt*7)
	reach = move_toward(reach,1.0 if not walking and mode in ["shop","pay"] else 0.0,dt*4.2)
	var t := phase*10.4
	hips.position.y = absf(cos(t))*gait*0.028
	torso.position.y = 0.924+sin(phase*2.7)*0.004
	torso.rotation.y = sin(t)*0.087*gait+sin(phase*1.4)*0.034
	head.rotation.y = sin(phase*1.76)*0.081-torso.rotation.y*0.69
	head.rotation.x = 0.137*reach+0.044*sin(phase*1.98)
	var still := 1.0-gait
	var wait := still if mode in ["queue","ready","pay"] else 0.0
	if Regular.MODELS.has(style_id):
		# Navigation stops inside a tolerance. Finish the last step visually.
		if mode=="pay": register_offset = mark
		_regular_pose(dt,mode,wait,t)
		return
	var lean := (0.012 if style_id%2==0 else -0.012)*wait
	torso.position.x = lean
	hips.position.z = move_toward(hips.position.z,0.455 if mode=="pay" else 0.0,dt*1.35)
	hips.position.x = move_toward(hips.position.x,0.016 if mode=="pay" else 0.0,dt*0.4)
	shadow.position.z = hips.position.z
	torso.rotation.z = lean*0.8
	torso.rotation.y += wait*(0.104 if style_id%2==0 else -0.148)
	head.rotation.x += 0.072*wait
	head.rotation.y += sin(phase*0.71)*wait*0.19
	bank_card.visible = mode=="pay"
	for j in 2:
		var dir := 2*j-1
		var swing := sin(t)*dir*gait
		legs[j].rotation.x = swing*0.43-0.052*gait
		legs[j].get_child(0).rotation.x = maxf(0,cos(t)*dir)*gait*0.587
		arms[j].rotation.z = dir*(0.107+0.025*sin(phase))
		arms[j].rotation.x = -swing*0.316-0.026-(reach*0.79 if j==1 else 0.0)
		arms[j].get_child(0).rotation.x = -0.162-0.178*gait-(reach*0.642 if j==1 else 0.0)

		if j==1 and mode=="pay": arms[j].rotation.x -= 0.185*reach
		legs[j].position.z = dir*wait*(0.009 if style_id%2==0 else -0.008)
		legs[j].rotation.y = dir*wait*0.176

func _regular_pose(dt:float,mode:String,wait:float,t:float):
	# A quick close and a slower opening, with uneven intervals.
	var blink := fposmod(phase+0.93,7.36)
	if blink>3.19: blink -= 3.19
	eyes.scale.y = maxf(0.026,1.0-smoothstep(0.0,0.062,blink)+smoothstep(0.062,0.172,blink))
	handoff = move_toward(handoff,1.0 if mode=="pay" else 0.0,dt*(1.68 if mode=="pay" else 3.1))
	var step := smoothstep(0.0,0.95,handoff)
	var extend := smoothstep(0.19,1.0,handoff)
	var lift := sin(PI*smoothstep(0.0,1.0,handoff))
	var resting := wait*(1.0-step)
	var sway := sin(phase*1.63)*resting
	var counter := (0.305 if wrist else 0.417)+register_offset.z
	var high := 0.013*sin(PI*step)
	hips.position = Vector3((0.016+register_offset.x)*step,hips.position.y-high,counter*step)
	shadow.position.x = hips.position.x
	shadow.position.z = hips.position.z
	torso.position.x = 0.018*resting+0.012*sway+0.013*step
	torso.rotation.y = 0.078*gait*sin(t)+0.085*resting+0.035*sway-0.064*step
	torso.rotation.x = 0.024+0.069*step
	torso.rotation.z = 0.032*resting+0.015*sway-0.015*step
	# She looks down to the reader before the hand arrives.
	head.rotation.x = 0.036+0.026*sin(phase*2.35)+0.121*reach+0.145*step+0.036*resting
	head.rotation.z = -0.024*resting+0.019*sin(phase*1.43)
	head.rotation.y = -0.056+0.081*sin(phase*1.4)+0.13*sway+0.24*step
	for j in 2:
		var side := 2*j-1
		var forward := smoothstep(0.0,0.65,handoff) if j==1 else smoothstep(0.33,1.0,handoff)
		var knee := sin(PI*forward)
		var delta := counter*(forward-step)
		var swing := sin(t)*side*gait
		legs[j].position.x = side*0.092+register_offset.x*(forward-step)
		legs[j].position.z = side*(0.022*wait+0.026*resting)
		legs[j].rotation.y = side*wait*0.134
		legs[j].rotation.x = swing*0.38-0.046*gait-delta/0.883-0.26*knee
		legs[j].get_child(0).rotation.x = maxf(0,cos(t)*side)*gait*0.56+0.51*knee
	if tote:
		arms[0].rotation = Vector3(-0.141+0.131*gait*sin(t)-0.115*lift,0,-0.178)
		arms[0].get_child(0).rotation.x = -0.22-0.025*resting
		var forearm:Node3D = arms[0].get_child(0)
		tote.position = to_local(forearm.to_global(Vector3(0.002,-0.334,0.011)))
		tote.rotation = Vector3(0.112*gait*sin(t-0.8)-0.13*lift,torso.rotation.y*0.55,-0.037+0.016*sin(phase*1.72))
	var take := reach if mode=="shop" else 0.0
	arms[1].rotation.z = 0.121+0.018*sway+0.147*lift+0.112*step
	arms[1].rotation.y = 0.183*extend-0.147*lift
	arms[1].rotation.x = -0.039-gait*sin(t)*0.32-0.79*take-1.089*extend-0.153*lift
	arms[1].get_child(0).rotation.x = -0.258-0.158*gait-0.646*take-0.568*extend-0.622*lift
	bank_card.visible = handoff>=0.164
	if wrist:
		_watch_pose(dt,mode,t,resting,step,extend)

func _watch_pose(dt:float,mode:String,t:float,resting:float,step:float,extend:float):
	# A brief glance on arriving at the line. Leave pauses of different lengths.
	var idle := mode in ["queue","ready"] and gait<0.08
	queue_time = queue_time+dt if idle else 0.0
	var cycle := fposmod(queue_time,16.3)
	if cycle>7.15: cycle -= 7.15
	var lift := smoothstep(0.57,1.22,cycle)*(1.0-smoothstep(1.96,2.52,cycle))
	var gaze := smoothstep(0.83,1.36,cycle)*(1.0-smoothstep(1.92,2.34,cycle))
	watch_lift = move_toward(watch_lift,lift,dt*3.9)
	watch_gaze = move_toward(watch_gaze,gaze,dt*4.5)
	var weight := sin(phase*1.42+0.22)*resting
	hips.position.x += 0.011*weight
	torso.position.x = 0.011*weight+0.037*step
	torso.rotation.x += 0.002*(1.0-step)+0.027*watch_gaze
	torso.rotation.y += -0.126*resting+0.09*watch_lift
	torso.rotation.z = -0.027*weight
	for j in 2:
		legs[j].position.x -= 0.003*weight
		legs[j].position.z *= 0.41
		var side := 2*j-1
		legs[j].position.x -= 0.009*side
		legs[j].rotation.z = (0.037*side-0.008*weight)*(1.0-gait)
		legs[j].rotation.y += 0.059*side*resting
	head.rotation.x -= 0.017*resting+0.037*gait
	head.rotation.z = 0.014*weight
	head.rotation.y += 0.088*resting
	# Hold the dial towards the face, keeping the wrist axis along the forearm.
	var upper:Node3D = arms[0]
	var lower:MeshInstance3D = upper.get_child(0)
	var down := Basis.from_euler(Vector3(-0.043+0.31*gait*sin(t),0,-0.179-0.018*resting))
	var raised := Basis.from_euler(Vector3(-0.975,0,-0.176))
	var natural := Basis.from_euler(Vector3(-0.201-0.18*gait,-0.09,0.074))
	var axis := -Vector3(0.875,0.19,0.405).normalized()
	var back := Vector3(0.2,0.82,-0.65)
	var across := axis.cross(back).normalized()
	var bend := raised.inverse()*Basis(axis.cross(across),axis,across)
	upper.basis = down.slerp(raised,watch_lift)
	lower.basis = natural.slerp(bend,watch_lift)
	var target := torso.to_local(wrist.to_global(Vector3(0,0,0.039)))-HEAD_REST
	var yaw := atan2(target.x,target.z)
	var pitch := atan2(0.132-target.y,Vector2(target.x,target.z).length())
	head.rotation.x = lerpf(head.rotation.x,pitch*0.60,watch_gaze)
	head.rotation.y = lerpf(head.rotation.y,yaw,watch_gaze)
	head.rotation.z -= 0.038*watch_gaze
	# The lower cervical spine leans a little. Most of the nod happens
	# under the ears. Keep the base fixed relative to the upper chest.
	var cervical := Basis.IDENTITY.slerp(head.basis,0.34)
	head.position = NECK_ROOT + cervical*(HEAD_REST+SKULL_BASE-NECK_ROOT) - head.basis*SKULL_BASE
	var anchor := head.transform.affine_inverse()*Transform3D(Basis.IDENTITY,HEAD_REST)
	head.material_override.set_shader_parameter("collar_from_head",anchor)
	eyes.position.y = 0.132-0.0007*watch_gaze
	eyes.set_blend_shape_value(0,maxf(watch_gaze,step*0.46))
	lower.set_blend_shape_value(0,watch_lift)
	eyes.scale.y *= 0.9-0.09*watch_gaze
	arms[1].rotation.x += 0.081*extend
	arms[1].rotation.y += 0.006*extend
	arms[1].rotation.z += 0.063*(1.0-extend)+0.085*extend
	var payment:MeshInstance3D = arms[1].get_child(0)
	payment.rotation.z = -0.10*(1.0-extend)
	payment.rotation.x += lerpf(0.097,0.12,extend)
	payment.set_blend_shape_value(0,smoothstep(0.0,0.164,handoff))
	for j in 2:
		_bend(arms[j])
		_bend(legs[j])
