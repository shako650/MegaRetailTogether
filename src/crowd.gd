extends Node3D
const L = preload("res://src/layout.gd")
const Store = preload("res://src/store.gd")
const Shopper = preload("res://src/shopper.gd")


signal footstep(node:Node3D)

var bodies := {}
var styles := {}
var products := {}
var basket_mesh:Mesh

func _basket() -> Mesh:
	if basket_mesh: return basket_mesh
	var k := preload("res://src/mesh_kit.gd").new()
	var berry := "913849"
	k.box(Vector3(0,-0.23,0),Vector3(0.28,0.024,0.39),berry)
	for side in [-1,1]:
		for i in 4:
			k.box(Vector3(0,-0.21+0.048*i,0.19*side),Vector3(0.28,0.029,0.014),berry)
			k.box(Vector3(0.134*side,-0.21+0.048*i,0),Vector3(0.014,0.029,0.39),berry)
		for j in 6:
			k.box(Vector3(0.134*side,-0.14,(j-2.5)*0.074),Vector3(0.015,0.17,0.012),berry)
			k.box(Vector3((j-2.5)*0.051,-0.14,0.19*side),Vector3(0.012,0.17,0.015),berry)
		k.box(Vector3(0.065*side,-0.037,0),Vector3(0.154,0.015,0.017),"343839",Vector3(0,0,-side*0.48))
	basket_mesh = k.bake()
	return basket_mesh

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
	if torso.style_id not in [6,7]:
		var basket := MeshInstance3D.new()
		basket.name = "Basket"
		basket.mesh = _basket()
		torso.add_child(basket)
		for index in 4:
			var pack := MeshInstance3D.new()
			pack.position = Vector3(0.122*(index%2)-0.061,-0.215,0.18*(index/2)-0.09)
			pack.scale = Vector3(0.38,0.58,0.46)
			pack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			basket.add_child(pack)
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
		var basket := obj.get_node_or_null("Basket") as MeshInstance3D
		if basket:
			var count:int = 0 if g.mode=="ready" else g.cart.size()
			if basket.get_meta("units",-1)!=count:
				basket.set_meta("units",count)
				for index in 4:
					var item:MeshInstance3D = basket.get_child(index)
					item.mesh = products.get(g.cart[index].sku) if index<count else null
			obj.arms[0].rotation = Vector3(-0.11+0.04*sin(obj.phase),0,-0.29)
			obj.arms[0].get_child(0).rotation.x = -0.07
			basket.position = obj.to_local(obj.arms[0].get_child(0).to_global(Vector3(0,-0.34,0)))
		if not reached and previous!=floori(obj.phase*10.4/PI): footstep.emit(obj)
