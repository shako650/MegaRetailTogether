extends Node3D
const Business = preload("res://src/business.gd")
const Shopper = preload("res://src/shopper.gd")
const Kit = preload("res://src/mesh_kit.gd")
const STYLES = {"loader":1,"stock":8,"clean":5}

var people := {}
var paths := {}
var styles := {}

func reset():
	for node in people.values(): node.queue_free()
	people.clear()
	paths.clear()

func _spawn(key:String,crate:Mesh):
	var body := Shopper.new()
	add_child(body)
	body.setup(STYLES[key],styles)
	var kit := Kit.new()
	kit.box(Vector3(0,0.31,0.148),Vector3(0.115,0.058,0.012),"f7efdb")
	kit.box(Vector3(0,0.328,0.155),Vector3(0.11,0.014,0.006),"852b3c")
	kit.finish(body.torso)
	if key!="clean":
		var load_box := MeshInstance3D.new()
		load_box.name = "Carton"
		load_box.mesh = crate
		load_box.scale = Vector3.ONE*0.68
		load_box.position = Vector3(0,0.925,0.375)
		body.add_child(load_box)
	else:
		kit.cyl(Vector3(0.255,0.7,0.34),0.027,1.43,"bfc5bf",Vector3(-0.2,0,0))
		kit.box(Vector3(0.255,0.035,0.47),Vector3(0.46,0.05,0.14),"377875")
		kit.finish(body)
	people[key] = body

func advance(model,dt:float,crate:Mesh):
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map)==0: return
	for key in STYLES:
		if not Business.active(model.s,key):
			if people.has(key): people[key].hide()
			paths.erase(key)
			continue
		var shift := Business.schedule(model.s,key)
		if not people.has(key): _spawn(key,crate)
		var obj:Shopper = people[key]
		obj.show()
		var speed := 2.85 if model.s.business.trained.has(key) else 2.05
		var walking := false
		shift.pause = maxf(0,shift.pause-dt)
		if shift.pause<=0:
			if not shift.job:
				shift.job = model.find_job(key)
				if not shift.job: shift.pause = 1.0
			if shift.job:
				var target:Vector3 = shift.job.target
				if not paths.has(key):
					var route := NavigationServer3D.map_get_path(map,shift.pos,target,true)
					paths[key] = Array(route)
				var path:Array = paths[key]
				while path and shift.pos.distance_to(path.front())<0.08: path.pop_front()
				if path:
					var direction:Vector3 = path.front()-shift.pos
					obj.rotation.y = lerp_angle(obj.rotation.y,atan2(direction.x,direction.z),minf(1,dt*11))
					shift.pos = shift.pos.move_toward(path.front(),speed*dt)
					walking = true
				else:
					model.complete_leg(key,shift.pos.distance_to(target)<1.1)
					paths.erase(key)
					shift.pause = 0.41 if speed>2.5 else 0.85
		obj.position = shift.pos
		obj.pose(dt,walking,"shop" if shift.pause>0 else "enter")
		if key!="clean":
			var carrying:bool = shift.job.get("carrying",false)
			obj.get_node("Carton").visible = carrying
			# Keep both palms against the sides of the carton during the stride.
			for i in 2:
				var arm:Node3D = obj.arms[i]
				var elbow:Node3D = arm.get_child(0)
				elbow.rotation.z = 0
				if carrying:
					var side := 2*i-1
					arm.rotation = Vector3(-0.18,0,side*(0.30 if arm.position.abs().x<0.2 else 0.21))
					elbow.rotation = Vector3(-1.19,0,-side*0.04)
