extends Node3D
const L = preload("res://src/layout.gd")
const Kit = preload("res://src/mesh_kit.gd")

var kit := Kit.new()
var bodies := {}
var styles := {}
var legs:Mesh
var recoveries := 0

func _ready():
	# Share exact vertices between walkable grid cells. No runtime mesh baking required.
	var nav := NavigationMesh.new()
	var verts := PackedVector3Array()
	var faces := []
	var step := 0.5
	for iz in 37:
		for ix in 43:
			var p := Vector3(-10.5+ix*step,0,-7.0+iz*step)
			var n := verts.size()
			verts.append(p)
			if ix==0 or iz==0: continue
			var c := p-Vector3(0.25,0,0.25)
			var entrance := c.z>=8.25 and absf(c.x-2)<1.17
			if entrance or (c.z<8.5 and L.walkable(c,0.53)):
				faces.append(PackedInt32Array([n-44,n-43,n,n-1]))
	nav.vertices = verts
	for face in faces:
		nav.add_polygon(face)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	add_child(region)
	kit.box(Vector3(0,-0.228,0),Vector3(0.172,0.5,0.19),"30445e")
	kit.box(Vector3(0,-0.48,0.042),Vector3(0.189,0.139,0.31),"fff5e3")
	kit.box(Vector3(0,-0.524,0.042),Vector3(0.197,0.045,0.315),"243944")
	legs = kit.bake()

func _style(i:int) -> Mesh:
	if styles.has(i): return styles[i]
	var skin:String = ["ffca98","a86746","ffdab4","db8d61"][i%4]
	var top:String = ["fa704b","6865c8","f1af2e","42b891","c44878","4187c2","aabc3f"][i%7]
	var hair:String = ["592e27","262639","d27832","352331","f4bf5d"][i%5]
	kit.part("taper",Vector3(0,0.848,0),Vector3(0.56,0.63,0.416),top)
	kit.cyl(Vector3(0,1.151,0),0.211,0.19,skin)
	kit.cyl(Vector3(0,1.12,0),0.26,0.076,"fff6de")
	kit.ball(Vector3(0,1.426,0),Vector3(0.593,0.595,0.551),skin)
	kit.ball(Vector3(0,1.585,-0.03),Vector3(0.618,0.362,0.577),hair)
	kit.ball(Vector3(0,1.425,-0.141),Vector3(0.61,0.491,0.358),hair)
	if i%3==0:
		kit.cyl(Vector3(0,1.666,0),0.603,0.165,top)
		kit.box(Vector3(0,1.588,0.238),Vector3(0.515,0.042,0.326),top)
	elif i%3==1:
		kit.ball(Vector3(0,1.762,-0.097),Vector3.ONE*0.302,hair)
	else:
		kit.ball(Vector3(-0.15,1.58,0.176),Vector3(0.325,0.226,0.207),hair)
	kit.box(Vector3(0,1.329,0.255),Vector3(0.075,0.02,0.023),"833e37")
	for j in [-1,1]:
		kit.ball(Vector3(0.108*j,1.424,0.247),Vector3(0.055,0.081,0.039),"202333")
		kit.ball(Vector3(0.102*j,1.44,0.263),Vector3.ONE*0.016,"ffffff")
		kit.ball(Vector3(0.163*j,1.37,0.223),Vector3(0.082,0.036,0.023),"e7886e")
		kit.ball(Vector3(0.28*j,1.411,0),Vector3.ONE*0.118,skin)
		kit.part("cyl",Vector3(0.26*j,0.94,0.037),Vector3(0.159,0.335,0.16),top,Vector3(-0.27,0,j*0.184))
		kit.ball(Vector3(0.3*j,0.751,0.109),Vector3.ONE*0.166,skin)
	kit.box(Vector3(-0.32,0.472,0.155),Vector3(0.348,0.296,0.356),"c18b59")
	for x in [-0.431,-0.209]:
		kit.box(Vector3(x,0.669,0.15),Vector3(0.024,0.142,0.044),"956137")
	kit.box(Vector3(-0.32,0.742,0.15),Vector3(0.232,0.024,0.04),"956137")
	kit.box(Vector3(-0.32,0.478,0.34),Vector3(0.17,0.118,0.018),"13887d")
	styles[i] = kit.bake()
	return styles[i]

func _spawn(g:Dictionary):
	var torso := MeshInstance3D.new()
	torso.mesh = _style(g.id%12)
	torso.position = g.pos
	for x in [-0.112,0.112]:
		var foot := MeshInstance3D.new()
		foot.mesh = legs
		foot.position = Vector3(x,0.555,0)
		torso.add_child(foot)
	add_child(torso)
	bodies[g.id] = {"node":torso,"path":PackedVector3Array(),"target":Vector3.INF,
		"index":0,"stride":0.0,"time":0.0,"pause":0.0,"mode":""}

func clear():
	for v in bodies.values():
		v.node.queue_free()
	bodies.clear()

func advance(model,dt:float):
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map)==0: return
	if not NavigationServer3D.map_get_closest_point_owner(map,L.ENTRANCE).is_valid(): return
	for id in bodies.keys():
		if not model.s.guests.has(id):
			bodies[id].node.queue_free()
			bodies.erase(id)
	for id in model.s.guests.keys():
		var g:Dictionary = model.s.guests[id]
		if not bodies.has(id): _spawn(g)
		var v:Dictionary = bodies[id]
		var obj:MeshInstance3D = v.node
		var goal:Vector3 = model.destination(g)
		if v.target!=goal or v.mode!=g.mode:
			v.target = goal
			v.mode = g.mode
			v.path = NavigationServer3D.map_get_path(map,g.pos,goal,true)
			v.index = 0
			v.time = 0.0
			v.pause = 0.0
		while v.index<v.path.size() and g.pos.distance_to(v.path[v.index])<0.064:
			v.index += 1
		var reached:bool = g.pos.distance_to(goal)<0.19
		if not reached:
			v.time += dt
			if v.time>19.0 or (v.index>=v.path.size() and v.time>1.5):
				# Bounded recovery for disconnected routes and future shop layouts.
				g.pos = goal
				recoveries += 1
			elif v.index<v.path.size():
				var next:Vector3 = v.path[v.index]
				var delta:Vector3 = next-g.pos
				obj.rotation.y = lerp_angle(obj.rotation.y,atan2(delta.x,delta.z),minf(1,dt*11))
				g.pos = g.pos.move_toward(next,dt*2.35)
				v.stride += dt*11
		else:
			var yaw := PI if g.mode=="shop" else (0.0 if g.mode=="queue" else PI/2)
			obj.rotation.y = lerp_angle(obj.rotation.y,yaw,minf(1,dt*10))
			v.pause += dt
			if v.pause>0.38 and g.mode!="ready" and (g.mode!="queue" or model.s.queue.front()==id):
				model.arrived(id)
		var swing:float = 0.0 if reached else sin(v.stride)*0.46
		obj.get_child(0).rotation.x = swing
		obj.get_child(1).rotation.x = -swing
		obj.position = g.pos+Vector3.UP*absf(swing)*0.071
