extends "res://src/mesh_kit.gd"

const ATLAS = preload("res://art/labels.png")
const CASE = preload("res://art/props/cardboard_box_01.glb")
const Catalog = preload("res://src/catalog.gd")
const WHITE = "f3efdf"
const METAL = "b9c3c6"
const DARK = "232932"
const FACE = Vector3(PI/2,0,0)
const PAINT = ["d9a442","1c574b","172c47","852923","c37621","402621","321a15","256047","e8782c","96b6cb","ede7d6","6a2c44","224580","a8cdce","e9b9af","8871ae","327772","e9eee9","306769","bc5f42","ecdebd","395564","efca95","343e45","b45629","336386","a97249","ebba3f","af2637","397d73","8eae65","bf6265","9e694e"]
var meshes := {}
var print_mat := StandardMaterial3D.new()
var label:Vector4
var arc := false
var tag_x := 0.0

static func icon(index:int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = ATLAS
	tex.region = Rect2(index%9*360+3,floori(index/9.0)*480+3,354,474)
	return tex

func build(goods:Dictionary):
	print_mat.albedo_texture = ATLAS
	print_mat.roughness = 0.51
	print_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = 0.43
	for i in Catalog.ITEMS.size():
		var sku:String = Catalog.ITEMS[i][0]
		arc = false
		tag_x = 0
		_make(i,goods[sku].shape,PAINT[i] if i<PAINT.size() else goods[sku].main)
		var mesh := bake()
		_print(mesh,i)
		meshes[sku] = mesh
	_crate()

# Follow the exact polygon facets of round bottles. The inset avoids atlas bleeding.
func _print(mesh:ArrayMesh,i:int):
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var count := 8 if arc else 1
	for j in count+1:
		var u := float(j)/count
		var angle := (u-0.5)*PI*2/3
		var normal := Vector3(sin(angle),0,cos(angle)) if arc else Vector3.BACK
		var p := normal*(label.z+0.0016) if arc else Vector3((u-0.5)*label.w,0,label.z+0.0015)
		for t in 2:
			vs.append(p+Vector3(tag_x,label.x+t*label.y,0))
			ns.append(normal)
			uv.append(Vector2((i%9+0.012+u*0.976)/9.0,(floorf(i/9.0)+0.011+(1-t)*0.978)/8.0))
		if j<count:
			var a := j*2
			idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(1,print_mat)

func _lid(y:float,d:float,h:float,col:String,x:=0.0):
	cyl(Vector3(x,y,0),d,h,col)
	cyl(Vector3(x,y-h*0.39,0),d+0.004,h*0.14,Color(col).darkened(0.23))

func _make(i:int,kind:String,col:String):
	match kind:
		"loaf","bun","roll","crescent","ring","apple","pear","mandarin","cucumber","tomato","carrot":
			_market(kind,col)
		"brick","pizza","cheese","bar","chips","cupmilk":
			_packed(i,kind,col)
		"carton","juice","bag":
			var w := 0.232 if kind=="juice" else 0.277
			var h := 0.296 if kind=="juice" else 0.369
			var depth := 0.19
			if kind=="bag":
				loft([[0,0.205,0.112],[0.021,0.269,0.189],[0.081,0.28,0.19],[0.289,0.28,0.19],[0.336,0.273,0.038],[0.35,0.269,0.012]],col,20,0.27)
				box(Vector3(0,0.352,0),Vector3(0.28,0.018,0.019),"e6cb99")
				label = Vector4(0.042,0.245,0.095,0.24)
				return
			box(Vector3(0,h/2,0),Vector3(w,h,depth),col)
			label = Vector4(0.004,h-0.008,depth/2,w-0.006)
			if kind=="juice":
				loft([[h,w,depth],[h+0.064,w,0.014]],col,12,0.094)
				box(Vector3(0,h+0.069,0),Vector3(w,0.017,0.016),WHITE)
				cyl(Vector3(0.046,0.331,0.056),0.065,0.024,"235785" if i==10 else "327044",Vector3(0.977,0,0))
			else:
				box(Vector3(0,h+0.001,0.043),Vector3(w,0.003,0.101),Color(col).lightened(0.1))
			for side in [-1,1]:
				box(Vector3(w*side*0.502,0.11,0),Vector3(0.003,0.14,0.113),WHITE)
				for k in 8:
					box(Vector3(w*side*0.511,0.059+0.014*k,0),Vector3(0.004,0.004,0.083),DARK)
		"tin","can","jar","flask":
			var d:float = [0.217,0.155,0.219,0.152][["tin","can","jar","flask"].find(kind)]
			var h:float = [0.226,0.284,0.239,0.324][["tin","can","jar","flask"].find(kind)]
			loft([[0,d*0.87],[0.014,d],[h-0.028,d],[h-0.008,d*0.89]],col,24)
			_lid(0.011,d*0.97,0.017,METAL)
			_lid(h-0.008,d*0.935,0.014,METAL)
			if kind in ["jar","flask"]:
				_lid(h+0.007,d*0.94,0.047,DARK if i==23 else "b3924e")
			else:
				cyl(Vector3(0,h-0.001,0),d*0.84,0.005,"899093")
				part("cyl",Vector3(0,h+0.005,-0.012),Vector3(0.03,0.007,0.06),METAL)
			arc = true
			label = Vector4(0.026,h-0.058,d/2,0)
		"bottle":
			var d := 0.165 if i==6 else 0.148
			loft([[0,d*0.8],[0.029,d],[0.065,d],[0.088,d*0.95],[0.11,d],[0.25,d],[0.277,d*0.92],[0.307,d*0.66],[0.33,0.068],[0.38,0.064]],col,24)
			for y in [0.042,0.058,0.263]: cyl(Vector3(0,y,0),d+0.002,0.007,Color(col).lightened(0.09))
			_lid(0.368,0.076,0.041,"b82b31" if i==6 else "2c6083")
			arc = true
			label = Vector4(0.109,0.145,d/2,0)
		"jug","spray","pump":
			var jug := kind=="jug"
			var dx := -0.024 if jug else 0.03
			var w := 0.245 if jug else 0.177
			loft([[0,w*0.89,0.13],[0.024,w,0.155],[0.21,w,0.155],[0.244,w*0.86,0.134,dx],[0.293,0.09,0.086,dx],[0.32,0.082,0.08,dx]],col,20,0.32)
			if jug:
				_lid(0.334,0.104,0.066,"e4b770",dx)
				loft([[0.107,0.058,0.06,0.122],[0.15,0.035,0.052,0.16],[0.266,0.037,0.044,0.145],[0.304,0.13,0.046,0.069]],col)
			else:
				_lid(0.322,0.082,0.034,WHITE,dx)
				cyl(Vector3(dx,0.35,0),0.038,0.057,DARK)
				box(Vector3(-0.02,0.372,0),Vector3(0.164,0.033,0.058),WHITE)
				if kind=="spray":
					box(Vector3(-0.1,0.37,0),Vector3(0.037,0.047,0.055),DARK)
					box(Vector3(-0.045,0.32,0),Vector3(0.017,0.109,0.029),DARK,Vector3(0,0,-0.41))
			label = Vector4(0.021,0.186,0.078,w*0.78)
		_:
			_lifestyle(i,col)

func _lifestyle(i:int,col:String):
	# Retail display cards behind the goods, with a folded front brand tab.
	box(Vector3(0,0.193,-0.143),Vector3(0.307,0.386,0.012),col)
	box(Vector3(0,0.011,0),Vector3(0.307,0.022,0.307),Color(col).darkened(0.2))
	box(Vector3(0,0.052,0.145),Vector3(0.307,0.104,0.014),col)
	label = Vector4(0.006,0.128,0.154,0.132)
	tag_x = -0.085
	match i:
		18,19,22:
			var d := 0.284 if i==22 else 0.222
			var h := 0.191 if i==22 else 0.258
			loft([[0.022,0.139],[0.072,0.172],[h,d],[h+0.008,d-0.012],[h-0.002,d-0.021],[0.062,0.132],[0.061,0.001]],col,24)
			cyl(Vector3(0,h-0.036,0),d-0.004,0.01,WHITE)
			if i==18:
				for y in [0.117,0.221]: box(Vector3(0.116,y,0),Vector3(0.071,0.021,0.031),col)
				box(Vector3(0.142,0.17,0),Vector3(0.022,0.12,0.032),col)
		20:
			cyl(Vector3(0,0.153,0),0.235,0.26,col)
			cyl(Vector3(0,0.288,0),0.24,0.015,"986b49")
			cyl(Vector3(0,0.18,0),0.237,0.102,"73512f")
		21:
			for j in 4:
				var y := 0.026+j*0.072
				loft([[y,0.245,0.196],[y+0.015,0.288,0.23],[y+0.054,0.288,0.23],[y+0.07,0.25,0.196]],col if j%2 else WHITE,16,0.32)
			box(Vector3(0,0.17,0),Vector3(0.051,0.303,0.234),"cab894")
		24:
			ball(Vector3(0,0.167,0),Vector3.ONE*0.285,col)
			for yaw in [0.0,PI/3,2*PI/3]: cyl(Vector3(0,0.167,0),0.29,0.009,DARK,Vector3(PI/2,yaw,0))
		25,26,27:
			var robot := i==25
			var shape := "box" if robot else "sphere"
			part(shape,Vector3(0,0.155,0),Vector3(0.157,0.186,0.14),col)
			part(shape,Vector3(0,0.273,0),Vector3(0.175,0.14,0.154),col)
			for side in [-1,1]:
				if i==26: ball(Vector3(0.068*side,0.328,0),Vector3.ONE*0.065,col)
				part(shape,Vector3(0.099*side,0.153,0),Vector3(0.056,0.109,0.077),col)
				part(shape,Vector3(0.048*side,0.071,0.025),Vector3(0.084,0.093,0.131),DARK if robot else "dd9f59")
				ball(Vector3(0.033*side,0.285,0.072),Vector3.ONE*0.022,DARK)
			ball(Vector3(0,0.255,0.082),Vector3(0.097,0.035,0.052),"dc6e26" if i==27 else "f1cd9b")
		28:
			loft([[0.116,0.261,0.11],[0.165,0.301,0.134],[0.204,0.259,0.121],[0.251,0.134,0.115]],col,16,0.3)
			box(Vector3(0,0.219,0),Vector3(0.142,0.044,0.13),DARK)
			for x in [-0.099,0.099]:
				cyl(Vector3(x,0.128,0),0.086,0.153,DARK,FACE)
				cyl(Vector3(x,0.128,0),0.043,0.157,METAL,FACE)
		29:
			for j in 5: cyl(Vector3(0,0.058+j*0.057,0),0.269-0.041*j,0.054,[col,"c0483f","e9b746","536e97",WHITE][j])

func _crate():
	var scene := CASE.instantiate()
	var part_mesh:Mesh = scene.find_children("*","MeshInstance3D",true,false)[0].mesh
	var bounds := part_mesh.get_aabb()
	var scale_factor := Vector3(0.751,0.45,0.56)/bounds.size
	var center := bounds.get_center()
	var combined := ArrayMesh.new()
	for i in part_mesh.get_surface_count():
		var a := part_mesh.surface_get_arrays(i)
		var points:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for j in points.size():
			points[j] = (points[j]-center)*scale_factor+Vector3.UP*0.225
		a[Mesh.ARRAY_VERTEX] = points
		combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		combined.surface_set_material(i,part_mesh.surface_get_material(i))
	scene.free()
	meshes.crate = combined

func _market(kind:String,col:String):
	# A shallow slatted punnet leaves the food visible from the aisle.
	var bread := kind in ["loaf","bun","roll","crescent","ring"]
	var h := 0.079 if bread else 0.105
	box(Vector3(0,0.008,0),Vector3(0.338,0.016,0.29),"946445")
	for side in [-1,1]:
		for y in [h*0.33,h*0.82]:
			box(Vector3(0,y,side*0.145),Vector3(0.337,h*0.41,0.009),"d7ac74")
			box(Vector3(side*0.166,y,0),Vector3(0.01,h*0.41,0.285),"bd8e56")
		for end in [-1,1]:
			box(Vector3(side*0.151,h*0.55,end*0.131),Vector3(0.023,h*1.1,0.022),"855534")
	label = Vector4(0.01,h*1.13,0.15,0.145)
	match kind:
		"loaf","roll","bun":
			var w := 0.238 if kind=="bun" else 0.31
			var shape := "box" if kind=="roll" else "sphere"
			part(shape,Vector3(0,0.108,0),Vector3(w,0.171,0.222),col)
			for j in 4:
				part("sphere",Vector3((j-1.5)*0.046,0.184-0.007*absf(j-1.5),0),Vector3(0.014,0.023,0.116),"f4d296",Vector3(0,-0.23,0))
			if kind=="bun":
				for n in 26:
					ball(Vector3(sin(n*1.3)*0.056,0.19,cos(n*1.5)*0.043),Vector3.ONE*0.009,"4c312a")
		"ring","crescent":
			var closed := kind=="ring"
			for j in (20 if closed else 10):
				var t := j*TAU/20 if closed else (j-4.5)*0.415
				var d := 0.087 if closed else 0.127-absf(j-4.5)*0.017
				ball(Vector3(0.103*sin(t),0.073,-0.084*cos(t)),Vector3.ONE*d,Color(col).lightened((j%2)*0.06))
		"carrot","cucumber":
			for j in 5:
				var p := Vector3((j%3-1)*0.09+0.04*(j/3),0.068+j/3*0.078,0)
				part("taper" if kind=="carrot" else "sphere",p,Vector3(0.085,0.24,0.085),Color(col).lightened(j*0.035),Vector3(PI/2,0.05*j,0))
				ball(p+Vector3(0,0,-0.115),Vector3.ONE*0.033,"3e683d")
		_:
			for j in 5:
				var p := Vector3((j%2-0.5)*0.141,0.089,(j/2-0.5)*0.127) if j<4 else Vector3(0,0.19,0)
				var tint := Color(col).lightened(0.044*j)
				ball(p,Vector3(0.138,0.128,0.134),tint)
				if kind=="pear": ball(p+Vector3.UP*0.056,Vector3(0.087,0.102,0.089),tint)
				p.y += 0.102 if kind=="pear" else 0.065
				cyl(p,0.009,0.035,"674726")
				part("sphere",p+Vector3(0.021,0.01,0),Vector3(0.052,0.011,0.022),"4c803b",Vector3(0.12,j,0.3))

func _packed(i:int,kind:String,col:String):
	if kind=="cupmilk":
		var d := 0.219 if i==46 else 0.255
		loft([[0,d*0.75],[0.021,d*0.77],[0.045,d],[0.178,d],[0.19,d*1.03]],col,24)
		_lid(0.19,d*1.08,0.021,Catalog.ITEMS[i][7])
		arc = true
		label = Vector4(0.048,0.126,d/2,0)
	elif kind=="chips":
		loft([[0,0.258,0.054],[0.039,0.247,0.174],[0.224,0.281,0.18],[0.328,0.235,0.12],[0.36,0.294,0.018]],col,24,0.3)
		for j in 3: box(Vector3(0,0.36+j*0.006,0),Vector3(0.299,0.005,0.02),Catalog.ITEMS[i][7])
		label = Vector4(0.055,0.235,0.09,0.225)
	else:
		var dims:Vector3 = {"pizza":Vector3(0.33,0.34,0.074),"cheese":Vector3(0.232,0.165,0.15),"bar":Vector3(0.158,0.337,0.033),"brick":Vector3(0.229,0.143,0.116)}[kind]
		box(Vector3.UP*dims.y/2,dims,col)
		for side in [-1,1]:
			box(Vector3(side*dims.x*0.5,dims.y/2,0),Vector3(0.006,dims.y,dims.z*0.67),Catalog.ITEMS[i][7])
		label = Vector4(0.003,dims.y-0.006,dims.z/2,dims.x-0.004)
