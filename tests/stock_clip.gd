extends SceneTree
# Scripted camera inside the real scene. Duplicate still frames only for reading pauses.
const L = preload("res://src/layout.gd")
const OUT = "res://build/restock/"
const FPS = 24
var game
var tab
var frame := 0
var failed := false
var events := []

func _initialize():
	call_deferred("_capture")

func look(at:Vector3):
	var delta:Vector3 = at-game.eye.global_position
	game.player.rotation.y = atan2(-delta.x,-delta.z)
	game.eye.rotation.x = asin(delta.normalized().y)
	game._aim()

func click(id:String):
	var node = tab.screen.find_child(id,true,false)
	node.pressed.emit()
	events.append(["tap",frame])

func snap(copies:int=1):
	game.ui.toast.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var bytes := root.get_texture().get_image().save_png_to_buffer()
	for n in copies:
		var file := FileAccess.open(OUT+"%04d.png" % frame,FileAccess.WRITE)
		if not file:
			failed = true
			return
		file.store_buffer(bytes)
		file.close()
		frame += 1

func _capture():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	game = load("res://main.tscn").instantiate()
	game.settings_path = "user://clip-08.cfg"
	game.save_path = "user://clip-08.sav"
	game.mouse_lock = false
	root.add_child(game)
	await physics_frame
	await physics_frame
	game._command("new",false)
	game.set_physics_process(false)
	var m = game.store
	for sound in ["tap","slot"]:
		game.sounds.clips[sound].save_to_wav(OUT+sound+".wav")
	var p := L.RACKS[6]+Vector3(0,0,2.2)
	game.player.position = p
	m.act("basket","orange",1)
	m.act("checkout")
	m.act("lift",2)
	m.act("drop",p+Vector3(-0.49,0,-1.26))
	await physics_frame
	var box:Vector3 = m.s.floor[3].pos+Vector3.UP*0.22
	var start := L.RACKS[6]+Vector3(0,1.35,0)
	look(start)
	await snap(13)
	game.change("tablet")
	tab = game.ui.tablet
	tab.slide.pause()
	for n in 6:
		tab.slide.custom_step(1.0/FPS)
		await snap()
	await snap(32)
	click("App6")
	await snap(20)
	click("Stock")
	await snap(34)
	click("Supply1")
	print("From shelf to box ",frame)
	for n in 17:
		look(start.lerp(box,smoothstep(0,16,n)))
		await snap()
	if game.target.get("id")!=3 or game.target.get("type")!="floor":
		printerr("FAIL box ",game.target)
		quit(1)
		return
	await snap(7)
	game.interact(false)
	events.append(["tap",frame])
	var last := box
	for j in 3:
		var task:Dictionary = game.ui.locator.item
		if not task or task.id!=6 or task.slot!=15+j:
			printerr("FAIL marker ",task)
			quit(1)
			return
		var point := L.slot_point(6,15+j)+Vector3.UP*0.162
		var span := 22 if j==0 else 10
		for n in span:
			game.inventory.animate(1.0/FPS,0)
			look(last.lerp(point,smoothstep(0,span-1,n)))
			await snap()
		if game.target.get("id")!=6 or game.target.get("slot")!=15+j:
			printerr("FAIL aim ",game.target)
			quit(1)
			return
		await snap(6 if j==0 else 2)
		game.interact(false)
		events.append(["slot",frame])
		print("Place ",j," ",frame)
		for n in 5:
			game.inventory.animate(1.0/FPS,0)
			game._aim()
			await snap()
		last = point
	game.ui.locator.clear()
	m.act("drop",p+Vector3(0.75,0,-0.79))
	events.append(["tap",frame])
	for n in 15:
		look(last.lerp(start,smoothstep(0,14,n)))
		await snap()
	await snap(28)
	var report := FileAccess.open(OUT+"events.json",FileAccess.WRITE)
	report.store_string(JSON.stringify(events))
	report.close()
	print("Clip ",frame," frames, remaining ",m.s.floor[m.s.next-1].items.size())
	quit(1 if failed or m.chores().size() or m.s.racks[6].slots[17]!="orange" else 0)
