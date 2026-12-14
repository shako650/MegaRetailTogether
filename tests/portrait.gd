extends SceneTree

# The same actor, meshes and pose driver as the shop, with neutral studio lighting.
const Shopper = preload("res://src/shopper.gd")
var actor
var camera := Camera3D.new()
var scene := Node3D.new()
var out := "res://build/portraits/"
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
	actor.setup(6,{})
	actor.pose(0.26,false,"ready")
	root.msaa_3d = Viewport.MSAA_4X
	look(Vector3(0,1.479,0.02),-0.44,1.23,31,0.027)
	await process_frame
	await RenderingServer.frame_post_draw
	await expose("portrait")
	look(Vector3(0,0.854,0.0),-0.46,3.43,31,0.064)
	await expose("full")
	look(Vector3(0,1.523,0.018),0,1.04,22)
	await expose("face")
	look(Vector3(0,1.47,0),1.37,1.23,32)
	await expose("profile")
	actor.pose(0.43,false,"pay")
	look(Vector3(0,1.145,0.742),0.932,1.67,43,0.05)
	await expose("gesture")
	if OS.get_environment("MOTION")=="1":
		actor.pose(0.5,false,"ready")
		for frame in 144:
			actor.pose(1.0/24,false,"pay" if frame>=74 and frame<120 else "ready")
			if frame<54:
				look(Vector3(0,1.395,0.07),-0.58+0.25*frame/54,1.5,31,0.015)
			else:
				look(Vector3(0,0.85,0.284),-0.89,3.54,31,0.058)
			await expose("%03d" % frame)
	print("Complete ",Time.get_ticks_msec())
	quit(1 if failed else 0)
