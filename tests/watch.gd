extends SceneTree

# The same actor, meshes and pose driver as the shop, with neutral studio lighting.
const Shopper = preload("res://src/shopper.gd")
var actor
var camera := Camera3D.new()
var scene := Node3D.new()
var out := "res://build/watch/"
var failed := false

func _initialize():
	call_deferred("_capture")

func look(at:Vector3,yaw:float,distance:float,lens:float,tilt:=0.0):
	camera.fov = lens
	camera.position = at+Vector3(sin(yaw),tilt,cos(yaw))*distance
	camera.look_at(at,Vector3.UP)

func expose(name:String):
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(out+name+".png")!=OK: failed = true
	if not name.is_valid_int(): print(name," OK")

func _light(angle:Vector3,color:String,power:float):
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angle
	lamp.light_color = Color(color)
	lamp.light_energy = power
	scene.add_child(lamp)

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child(scene)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d9d4c6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff9ef")
	env.ambient_light_energy = 0.53
	camera.environment = env
	scene.add_child(camera)
	_light(Vector3(-33,-39,0),"fff4e5",0.48)
	_light(Vector3(-12,63,0),"d6e8fe",0.14)
	_light(Vector3(-23,157,0),"fff9ef",0.62)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(30,30)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mat.albedo_color = env.background_color
	ground.material_override = floor_mat
	scene.add_child(ground)
	actor = Shopper.new()
	scene.add_child(actor)
	actor.setup(7,{})
	actor.pose(0.26,false,"ready")
	root.msaa_3d = Viewport.MSAA_4X
	look(Vector3(0,1.615,0.071),-0.44,1.23,31,0.027)
	await process_frame
	await RenderingServer.frame_post_draw
	if OS.get_environment("TOGETHER")=="1":
		var neighbor := Shopper.new()
		scene.add_child(neighbor)
		neighbor.setup(6,{})
		neighbor.position.x = -0.335
		neighbor.rotation.y = 0.34
		neighbor.pose(0.26,false,"ready")
		actor.position.x = 0.335
		actor.rotation.y = -0.31
		look(Vector3(0,1.465,0.075),0,1.87,26,0.027)
		await expose("neighbors")
		look(Vector3(0,0.92,0.06),0,3.8,31,0.064)
		await expose("together")
		quit(1 if failed else 0)
		return
	# Replay the same glance twice at half speed, from two locked cameras.
	if OS.get_environment("NOD")=="1":
		out += "nod/"
		DirAccess.make_dir_recursive_absolute(out)
		for take in 2:
			actor.pose(0.8,true,"enter")
			for warmup in 17: actor.pose(1.0/30,false,"ready")
			look(Vector3(0,1.595,0.065),PI/2 if take==0 else -0.5,1.24,26,0.02)
			for frame in 96:
				actor.pose(1.0/48,false,"ready")
				await expose("%03d" % (take*96+frame))
		quit(1 if failed else 0)
		return
	# Keep these cameras fixed for both revisions.
	if OS.get_environment("NECK")=="1":
		look(Vector3(0,1.56,0.04),PI/2,1.13,23)
		await expose("neutral")
		look(Vector3(0,1.53,0.045),-0.09,1.17,23,0.045)
		await expose("collar")
		for i in 36: actor.pose(1.0/30,false,"ready")
		look(Vector3(0,1.56,0.04),PI/2,1.13,23)
		await expose("tilt")
		look(Vector3(0,1.54,0.045),-2.24,1.07,24,0.08)
		await expose("nape")
		actor.pose(0.73,false,"pay")
		look(Vector3(0,1.51,0.363),1.21,1.11,23)
		await expose("turn")
		quit(1 if failed else 0)
		return
	await expose("portrait")
	look(Vector3(0,0.925,0.04),-0.46,3.80,31,0.064)
	await expose("full")
	look(Vector3(0,1.685,0.065),0,1.15,22)
	await expose("face")
	look(Vector3(0,1.60,0.064),1.37,1.37,32)
	await expose("profile")
	for i in 36: actor.pose(1.0/30,false,"ready")
	look(Vector3(0,1.465,0.202),-0.32,1.82,36,0.074)
	await expose("gesture")
	look(Vector3(-0.17,1.49,0.26),-2.09,1.41,34,0.52)
	await expose("wrist")
	actor.pose(0.73,false,"pay")
	look(Vector3(0,1.34,0.785),0.93,1.71,43,0.06)
	await expose("paying")
	if OS.get_environment("MOTION")=="1":
		actor.pose(0.8,true,"enter")
		for frame in 144:
			actor.sync_time(608.0+frame/6.0)
			actor.pose(1.0/24,false,"ready" if frame<107 else "pay")
			if frame<34:
				look(Vector3(0,1.374,0.17),-0.59+0.25*frame/34,1.95,37,0.10)
			elif frame<55:
				look(Vector3(-0.17,1.49,0.26),-2.09,1.41,34,0.52)
			else:
				look(Vector3(0,0.935,0.29),0.91,3.89,31,0.065)
			await expose("%03d" % frame)
	print("Complete ",Time.get_ticks_msec())
	quit(1 if failed else 0)
