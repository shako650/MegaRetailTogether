extends SceneTree

const Products = preload("res://src/products.gd")
const Catalog = preload("res://src/catalog.gd")
const Layout = preload("res://src/layout.gd")
const Shopper = preload("res://src/shopper.gd")
const Signs = preload("res://src/wayfinding.gd")
var failures := 0

func check(passed:bool,what:String):
	if not passed:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	call_deferred("_run")

func _run():
	var products := Products.new()
	var goods := Catalog.create()
	products.build(goods)
	var prints := {}
	for sku in goods:
		var mesh:Mesh = products.meshes[sku]
		var bounds := mesh.get_aabb()
		check(bounds.size.x<Layout.STEP and bounds.size.z<Layout.STEP and bounds.end.y<Layout.PITCH-0.041 and bounds.position.y>=-0.001,"slot clearance "+sku)
		check(mesh.get_surface_count()==2 and mesh.surface_get_material(1)==products.print_mat,"label material "+sku)
		var unique_uv:Vector2 = mesh.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV][0]
		prints[unique_uv] = true
	check(prints.size()==63,"unique label UVs")
	check(products.meshes.crate.get_aabb().size.is_equal_approx(Vector3(0.751,0.45,0.56)),"shipment bounds")
	var styles := {}
	for i in 12:
		var customer := Shopper.new()
		root.add_child(customer)
		customer.setup(i,styles)
		customer.pose(0.16,true,"enter")
		var angle:float = customer.legs[0].rotation.x
		customer.pose(0.32,false,"ready")
		check(customer.legs[0].rotation.x!=angle and not customer.bank_card.visible,"wait "+str(i))
		customer.pose(0.35,false,"pay")
		check(customer.arms[1].rotation.x < -0.5 and customer.bank_card.visible,"payment "+str(i))
		customer.pose(0.35,true,"leave")
		check(not customer.bank_card.visible and is_zero_approx(customer.hips.position.z),"leave "+str(i))
		customer.free()
	_test_regular(styles)
	_test_watch(styles)
	check(styles.size()==12,"costume count")
	for face in Signs.DEPARTMENTS:
		var sign := Signs.build_board(face,2.141,true)
		check(sign.get_surface_count()==2 and sign.get_aabb().size.z>=0.061,"solid panel")
		var uv:PackedVector2Array = sign.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var count := uv.size()>>1
		check(count>=50,"curved outline")
		for n in count:
			check(uv[n].y<0.5 and uv[n+count].is_equal_approx(uv[n]+Vector2(0,0.5)),"reverse UV")
	print("Art: 63 products, 12 shoppers, 3 signs, %d failed" % failures)
	quit(1 if failures else 0)

func _test_regular(styles:Dictionary):
	var customer := Shopper.new()
	root.add_child(customer)
	customer.setup(6,styles)
	check(customer.head.mesh==styles[6].Portrait and customer.eyes.mesh==styles[6].Eyes,"regular cached")
	customer.rotation.y = PI/2.0
	var reader:Vector3 = Layout.COUNTER+Vector3(-0.556,1.339,-0.417)
	var normal := Vector3.RIGHT.rotated(Vector3.BACK,0.274)
	for offset in [Vector3.ZERO,Vector3(-0.116,0,-0.109),Vector3(0.04,0,0.18),Vector3(0.14,0,-0.02)]:
		customer.position = Layout.queue_point(0)+offset
		customer.pose(0.42,false,"ready")
		check(not customer.bank_card.visible,"wait for scan")
		var mark := customer.to_local(Layout.queue_point(0))
		for frame in 24:
			customer.pose(1.0/30,false,"pay",mark)
			var forearm:Node3D = customer.arms[0].get_child(0)
			var grip := forearm.to_global(Vector3(0.002,-0.334,0.011))
			check(grip.distance_to(customer.tote.global_position)<0.001,"bag in hand")
			check(customer.tote.global_basis.y.normalized().dot(Vector3.UP)>0.98,"bag hangs down")
		var gap := reader-customer.bank_card.global_position
		check(customer.bank_card.visible and gap.length()<0.042 and gap.dot(normal)>0.019,"card near screen")
		check(customer.bank_card.global_basis.x.normalized().dot(normal)<-0.99,"card parallel to reader")
		customer.pose(0.4,true,"leave")
		check(not customer.bank_card.visible and is_zero_approx(customer.hips.position.z),"withdraw")
	customer.phase = 7.36-0.93
	customer.pose(0.062,false,"ready")
	check(customer.eyes.scale.y<0.05,"closed eyelids")
	customer.pose(0.14,false,"ready")
	check(customer.eyes.scale.y>0.99,"open eyelids")
	customer.free()

func _check_neck(customer:Shopper):
	# Undo the head pose at the collar. The shader blends toward this
	# transform only at the base, leaving the chin and eyes on the head.
	var anchor:Transform3D = customer.head.material_override.get_shader_parameter("collar_from_head")
	var fixed := customer.head.transform*anchor
	check(fixed.origin.is_equal_approx(Shopper.HEAD_REST) and fixed.basis.is_equal_approx(Basis.IDENTITY),"collar fixed to torso")

func _test_watch(styles:Dictionary):
	var customer := Shopper.new()
	root.add_child(customer)
	customer.setup(7,styles)
	var store = preload("res://src/store.gd").new()
	var path := "user://watch-clock-test.sav"
	store.act("open")
	store.tick(52.5)
	check(store.save(path),"save shift with clock")
	var restored = preload("res://src/store.gd").new()
	check(restored.restore(path),"reload clock")
	customer.sync_time(restored.s.minutes)
	check(is_equal_approx(customer.minute_hand.rotation.z,-PI/2),"12:30 minute")
	check(is_equal_approx(customer.hour_hand.rotation.z,PI/2-PI/12),"12:30 hour")
	DirAccess.remove_absolute(path)
	customer.sync_time(1080)
	check(is_equal_approx(customer.hour_hand.rotation.z,-PI/2),"18:00 hour")
	check(is_equal_approx(customer.minute_hand.rotation.z,PI/2),"18:00 minute")
	check(customer.wrist.mesh==styles[7].watch and customer.head.mesh!=styles[6].Portrait,"individual watch and face")
	customer.rotation.y = PI/2.0
	customer.position = Layout.queue_point(0)+Vector3(-0.109,0,-0.081)
	customer.pose(0.25,true,"enter")
	for frame in 44:
		customer.pose(1.0/30,false,"queue")
		_check_neck(customer)
	var dial := customer.wrist.to_global(Vector3(0,0,0.038))
	var eye := customer.head.to_global(Vector3(0,0.132,0.105))
	var direction := eye.direction_to(dial)
	check(customer.watch_gaze>0.95 and customer.watch_lift>0.95,"watch glance")
	check(customer.wrist.global_basis.z.normalized().dot(-direction)>0.84,"dial faces eyes")
	check(customer.head.global_basis.z.normalized().dot(direction)>0.82,"looks towards watch")
	check(not customer.bank_card.visible,"no premature card")
	var hand:MeshInstance3D = customer.arms[1].get_child(0)
	var other:MeshInstance3D = customer.arms[0].get_child(0)
	check(other.find_blend_shape_by_name("Rest")==0 and other.get_blend_shape_value(0)>0.95,"loose fingers at dial")
	check(customer.eyes.find_blend_shape_by_name("Glance")==0 and customer.eyes.get_blend_shape_value(0)>0.95,"eyes on dial")
	check(hand.find_blend_shape_by_name("Hold")==0 and is_zero_approx(hand.get_blend_shape_value(0)),"relaxed payment hand")
	check(customer.arms[0].material_override!=customer.arms[1].material_override,"independent sleeves")
	var mark := customer.to_local(Layout.queue_point(0))
	for step in 24:
		customer.pose(1.0/30,false,"pay",mark)
		_check_neck(customer)
		if customer.bank_card.visible:
			check(is_equal_approx(hand.get_blend_shape_value(0),1.0),"fingers close before card appears")
	check(is_zero_approx(other.get_blend_shape_value(0)),"lowered hand relaxes")
	var normal := Vector3.RIGHT.rotated(Vector3.BACK,0.274)
	var gap := Layout.COUNTER+Vector3(-0.556,1.339,-0.417)-customer.bank_card.global_position
	check(customer.watch_lift<0.01 and customer.watch_gaze<0.01 and customer.bank_card.visible,"interrupt glance on pay")
	check(gap.length()<0.042 and gap.dot(normal)>0.019,"tap distance")
	check(customer.bank_card.global_basis.x.normalized().dot(normal)<-0.99,"card parallel to reader")
	customer.pose(0.46,true,"leave")
	check(is_zero_approx(hand.get_blend_shape_value(0)),"release after payment")
	check(not customer.bank_card.visible and is_zero_approx(customer.queue_time),"reset before departure")
	customer.free()
