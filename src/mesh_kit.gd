extends RefCounted

# Combine colored primitives into a single surface for each reusable mesh.
var primitives := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var material := StandardMaterial3D.new()

func _init():
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.79
	material.metallic_specular = 0.23
	primitives.box = BoxMesh.new().get_mesh_arrays()
	for key in ["sphere","cyl","taper","cone"]:
		var shape:PrimitiveMesh
		if key=="sphere":
			shape = SphereMesh.new()
			shape.radial_segments = 10
			shape.rings = 5
		else:
			shape = CylinderMesh.new()
			shape.height = 1.0
			shape.radial_segments = 12
			shape.rings = 0
			if key=="taper": shape.top_radius = 0.34
			if key=="cone": shape.top_radius = 0.0
		primitives[key] = shape.get_mesh_arrays()

func part(kind:String,p:Vector3,size:Vector3,paint:Variant,rot:=Vector3.ZERO):
	var arr:Array = primitives[kind]
	var col:Color = paint if paint is Color else Color(paint)
	var basis := Basis.from_euler(rot).scaled_local(size)
	var n_basis := basis.inverse().transposed()
	var offset := vertices.size()
	for v in arr[Mesh.ARRAY_VERTEX]:
		vertices.append(p+basis*v)
		colors.append(col)
	for n in arr[Mesh.ARRAY_NORMAL]:
		normals.append((n_basis*n).normalized())
	for index in arr[Mesh.ARRAY_INDEX]:
		indices.append(offset+index)

func box(p:Vector3,size:Vector3,paint:Variant,rot:=Vector3.ZERO):
	part("box",p,size,paint,rot)

func ball(p:Vector3,size:Vector3,paint:Variant):
	part("sphere",p,size,paint)

func cyl(p:Vector3,diameter:float,height:float,paint:Variant,rot:=Vector3.ZERO):
	part("cyl",p,Vector3(diameter,height,diameter),paint,rot)

func bake() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vertices
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,material)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	return mesh

func finish(parent:Node,at:=Vector3.ZERO) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = bake()
	obj.position = at
	parent.add_child(obj)
	return obj

# Cross sections are [height, width, depth?, x?, z?]. Duplicate a ring to
# separate normals at a crease. All dimensions are local metres.
func loft(profile:Array,paint:Variant,segments:=16,power:=1.0):
	var color:Color = paint if paint is Color else Color(paint)
	var start := vertices.size()
	for j in profile.size():
		var r:Array = profile[j]
		for i in segments:
			var a := i*TAU/segments
			var x := sin(a)
			var z := cos(a)
			var depth:float = r[2] if r.size()>2 else r[1]
			var center := Vector3(r[3] if r.size()>3 else 0,r[0],r[4] if r.size()>4 else 0)
			vertices.append(center+Vector3(signf(x)*pow(absf(x),power)*r[1]*0.5,0,signf(z)*pow(absf(z),power)*depth*0.5))
			normals.append(Vector3.ZERO)
			colors.append(color)
	for j in profile.size()-1:
		for i in segments:
			var a := start+j*segments+i
			var b := start+j*segments+(i+1)%segments
			var c := a+segments
			var d := b+segments
			var n := (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).normalized()
			if n.length_squared()<0.1: continue
			for v in [a,b,c,d]: normals[v] += n
			indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
	for i in range(start,vertices.size()):
		normals[i] = normals[i].normalized() if normals[i].length_squared()>0.0001 else Vector3.UP

# A folded-metal face. Width runs along X, rise sets the other edge.
func gradient_panel(origin:Vector3,rise:Vector3,width:float,low:Color,high:Color):
	var i := vertices.size()
	var right := Vector3.RIGHT*width*0.5
	var n := right.cross(rise).normalized()
	vertices.append_array(PackedVector3Array([origin-right,origin+right,origin-right+rise,origin+right+rise]))
	normals.append_array(PackedVector3Array([n,n,n,n]))
	colors.append_array(PackedColorArray([low,low,high,high]))
	indices.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))
