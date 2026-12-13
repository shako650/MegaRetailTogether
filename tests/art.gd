extends SceneTree

const Products = preload("res://src/products.gd")
const Catalog = preload("res://src/catalog.gd")
const Layout = preload("res://src/layout.gd")
const Shopper = preload("res://src/shopper.gd")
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
	check(prints.size()==30,"unique label UVs")
	check(products.meshes.crate.get_aabb().size.is_equal_approx(Vector3(0.751,0.45,0.56)),"shipment bounds")
	var styles := {}
	for i in 12:
		var customer := Shopper.new()
		root.add_child(customer)
		customer.setup(i,styles)
		customer.pose(0.16,true,"enter")
		var angle:float = customer.legs[0].rotation.x
		customer.pose(0.32,false,"ready")
		check(customer.legs[0].rotation.x!=angle and customer.arms[0].rotation.x < -0.5,"walk and reach "+str(i))
		customer.free()
	check(styles.size()==12,"costume count")
	print("Art: 30 products, 12 shoppers, %d failed" % failures)
	quit(1 if failures else 0)
