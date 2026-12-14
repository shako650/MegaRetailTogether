extends RefCounted

const Kit = preload("res://src/mesh_kit.gd")
const DEPARTMENTS = [
	preload("res://art/signs/enamel0.png"),
	preload("res://art/signs/enamel1.png"),
	preload("res://art/signs/enamel2.png")
]
const BRAND = preload("res://art/signs/brand.png")
const DOCK = preload("res://art/signs/stockroom.png")
const EXIT = preload("res://art/signs/exit.png")
const HALF_DEPTH := 0.031
const METAL = "48413a"
const BRASS = "ae8856"

# Coordinates in the artwork, measured from the top left.
static func _quadratic(loop:PackedVector2Array,control:Vector2,last:Vector2):
	var start := loop[-1]
	for i in range(1,7):
		var t := i/6.0
		loop.append(start.lerp(control,t).lerp(control.lerp(last,t),t))

static func _outline() -> PackedVector2Array:
	var loop := PackedVector2Array([Vector2(149,22),Vector2(660,22)])
	_quadratic(loop,Vector2(681,22),Vector2(685,42))
	_quadratic(loop,Vector2(688,61),Vector2(715,62))
	loop.append(Vector2(715,142))
	_quadratic(loop,Vector2(688,143),Vector2(685,162))
	_quadratic(loop,Vector2(681,182),Vector2(660,182))
	var angle := atan2(80,48)
	for i in 44:
		var t := lerpf(angle,TAU-angle,i/44.0)
		loop.append(Vector2(101,102)+Vector2.from_angle(t)*Vector2(48,80).length())
	return loop

static func _corners(size:Vector2,r:float) -> PackedVector2Array:
	var loop := PackedVector2Array()
	for i in 4:
		var center := Vector2(size.x-r if i<2 else r,r if i==0 or i==3 else size.y-r)
		for j in 9:
			loop.append(center+Vector2.from_angle((i-1+j/8.0)*PI/2)*r)
	return loop

static func _quad(side:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	side.set_normal((b-a).cross(c-a).normalized())
	for point in [a,c,b,a,d,c]:
		side.add_vertex(point)

# Two independently lettered faces on one die-cut blank. Opposite UVs take
# their glyphs from the lower half of the same texture.
static func build_board(art:Texture2D,width:float,double_print:bool) -> ArrayMesh:
	var size := art.get_size()
	if double_print: size.y *= 0.5
	var path := _outline() if double_print else _corners(size,0.12*size.y)
	var scale := width/size.x
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = art
	mat.albedo_color = Color("e4e1df")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 0.46
	mat.metallic_specular = 0.18
	mat.emission_enabled = true
	mat.emission_texture = art
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.06
	surface.set_material(mat)
	var front := PackedVector3Array()
	var triangles := Geometry2D.triangulate_polygon(path)
	for p in path:
		var point := (p-size*0.5)*scale
		front.append(Vector3(point.x,-point.y,HALF_DEPTH))
	for face in [0,1]:
		var direction := 1.0 if face==0 else -1.0
		for i in path.size():
			var uv := path[i]/size
			if double_print: uv.y = (uv.y+face)*0.5
			surface.set_uv(uv)
			surface.set_normal(Vector3.BACK*direction)
			surface.add_vertex(front[i]*Vector3(1,1,direction))
		for j in triangles.size():
			var index := j if face==0 else triangles.size()-1-j
			surface.add_index(face*path.size()+triangles[index])
	var mesh := surface.commit()
	var side := SurfaceTool.new()
	side.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("643137" if art!=DOCK and art!=EXIT else "193b34")
	metal.metallic = 0.26
	metal.roughness = 0.34
	side.set_material(metal)
	var lip := PackedVector3Array()
	for i in front.size():
		var a := (front[i]-front[i-1]).normalized()
		var b := (front[(i+1)%front.size()]-front[i]).normalized()
		var outside := Vector3.BACK.cross(a+b).normalized()
		lip.append(front[i]+outside*0.008/maxf(0.55,outside.dot(Vector3.BACK.cross(a)))+Vector3.FORWARD*0.009)
	var back := Vector3(1,1,-1)
	for i in front.size():
		var j := (i+1)%front.size()
		_quad(side,front[i],front[j],lip[j],lip[i])
		_quad(side,lip[i],lip[j],lip[j]*back,lip[i]*back)
		_quad(side,lip[i]*back,lip[j]*back,front[j]*back,front[i]*back)
	side.commit(mesh)
	return mesh

static func place(parent:Node3D,art:Texture2D,width:float,at:Vector3,angle:=0.0):
	var panel := MeshInstance3D.new()
	panel.mesh = build_board(art,width,art in DEPARTMENTS)
	panel.name = art.resource_path.get_file().get_basename()
	parent.add_child(panel)
	panel.position = at
	panel.rotation.y = angle

static func install(parent:Node3D):
	var k := Kit.new()
	place(parent,BRAND,4.52,Vector3(-2.41,3.664,-7.521))
	place(parent,DOCK,1.94,Vector3(6.7,3.417,-7.675))
	place(parent,EXIT,1.94,Vector3(2,3.31,8.805),PI)
	for i in 3:
		var p:Vector3 = [Vector3(-6.991,3.20,1.31),Vector3(1.76,3.20,1.31),Vector3(6.88,3.15,4.35)][i]
		var width := 2.141 if i<2 else 1.87
		place(parent,DEPARTMENTS[i],width,p)
		var upper := width*80.0/728.0
		for sign_dir in [-1,1]:
			var anchor := p+Vector3(width*0.251*sign_dir,upper,0)
			var length := 4.82-anchor.y
			k.cyl(anchor+Vector3.UP*(length*0.5),0.013,length,METAL)
			k.cyl(anchor+Vector3.UP*length,0.112,0.052,METAL)
			k.cyl(anchor+Vector3.UP*(length-0.048),0.04,0.068,BRASS)
			k.cyl(anchor+Vector3.UP*0.067,0.035,0.086,BRASS)
			k.box(anchor+Vector3.UP*0.011,Vector3(0.065,0.037,0.085),METAL)
			for side in [-1,1]:
				k.box(anchor+Vector3(0,-0.017,side*0.037),Vector3(0.044,0.058,0.011),METAL)
				k.cyl(anchor+Vector3(0,-0.024,side*0.043),0.021,0.008,BRASS,Vector3(PI/2,0,0))
	k.material.metallic = 0.38
	k.material.roughness = 0.38
	k.finish(parent)
