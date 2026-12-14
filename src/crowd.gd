extends Node3D
const L = preload("res://src/layout.gd")
const Store = preload("res://src/store.gd")
const Shopper = preload("res://src/shopper.gd")


signal footstep(node:Node3D)

var bodies := {}
var styles := {}

var recoveries := 0

var region := NavigationRegion3D.new()
var layout_key := -1

func _ready():
	add_child(region)
	# The room can be installed and loaded in one frame. Commit this small grid synchronously.
	NavigationServer3D.map_set_use_async_iterations(get_world_3d().navigation_map,false)
	NavigationServer3D.region_set_use_async_iterations(region.get_rid(),false)
	rebuild({})

func rebuild(up:Dictionary,free_sites:Array=[],grid:Dictionary={}):
	if layout_key==hash([up,free_sites,grid]): return
	layout_key = hash([up,free_sites,grid])
	# Share exact vertices between walkable grid cells. No runtime mesh baking required.
	var nav := NavigationMesh.new()
	var verts := PackedVector3Array()
	var faces := []
	var step := 0.5
	var columns := 56 if up.has("wing") else 43
	for iz in 50:
		for ix in columns:
			var p := Vector3(10.5-(columns-1-ix)*step,0,-13.5+iz*step)
			var n := verts.size()
			verts.append(p)
			if ix==0 or iz==0: continue
			var c := p-Vector3(0.25,0,0.25)
			var entrance := c.z>=8.25 and absf(c.x-2)<1.17
			if entrance or (c.z<8.5 and L.walkable(c,0.42,up,free_sites,grid)):
				faces.append(PackedInt32Array([n-columns-1,n-columns,n,n-1]))
	nav.vertices = verts
	for face in faces:
		nav.add_polygon(face)
	region.navigation_mesh = nav

func _spawn(g:Dictionary):
	var torso := Shopper.new()
	torso.setup(g.get("style",Store.customer_style(g.id)),styles)
	torso.position = g.pos
	add_child(torso)
	bodies[g.id] = {"node":torso,"path":PackedVector3Array(),"target":Vector3.INF,
		"index":0,"time":0.0,"pause":0.0,"mode":""}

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
		var obj:Shopper = v.node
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

		else:
			var yaw := PI if g.mode=="shop" else (0.0 if g.mode=="queue" else PI/2)
			obj.rotation.y = lerp_angle(obj.rotation.y,yaw,minf(1,dt*10))
			v.pause += dt
			if v.pause>0.38 and g.mode not in ["ready","paying"] and (g.mode!="queue" or not g.has("queue_wait") or model.s.queue.front()==id):
				model.arrived(id)
		var paying:bool = g.mode=="paying" or g.mode=="ready" and g.scanned==g.cart.size()
		if obj.wrist: obj.sync_time(model.s.minutes)
		obj.position = g.pos
		var previous := floori(obj.phase*10.4/PI)
		obj.pose(dt,not reached,"pay" if paying else g.mode,obj.to_local(goal) if paying else Vector3.ZERO)
		if not reached and previous!=floori(obj.phase*10.4/PI): footstep.emit(obj)
