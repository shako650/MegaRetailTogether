extends SubViewportContainer

# A separate orthographic camera keeps one display unit equal to one UI unit.
# The static housing is rendered only once. The live screen is a Control layer.
var mesh := SurfaceTool.new()

func _ring(w:float,h:float,r:float,z:float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 4:
		var mid := Vector3((w/2-r)*(1 if i in [0,3] else -1),(h/2-r)*(1 if i<2 else -1),z)
		for j in 17:
			var a := PI/2*(i+j/16.0)
			pts.append(mid+Vector3(cos(a)*r,sin(a)*r,0))
	return pts

func _vertex(pos:Vector3,color:Color):
	mesh.set_color(color)
	mesh.add_vertex(pos)

func _case():
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for profile in [[1210,746,36,-16,"343e46"],[1218,754,40,-11,"151a22"],[1218,754,40,-5,"515963"],
			[1215,751,39,-2,"a7b2b7"],[1211,747,37,0,"313940"],[1207,743,35,1,"10161a"],
			[1203,739,33,2,"272d31"],[1199,735,31,3,"161b20"],[1156,692,15,3,"0c1013"],[1150,686,12,2,"364147"]]:
		var next := _ring(profile[0],profile[1],profile[2],profile[3])
		if prev:
			for i in next.size():
				var j := (i+1)%next.size()
				for pt in [prev[i],prev[j],next[j],prev[i],next[j],next[i]]:
					var col := Color(profile[4])
					if profile[3]<=1:
						col = col.lightened(maxf(0,(pt.y-pt.x*0.15)/3200.0))
					_vertex(pt,col)
		prev = next
	var body := MeshInstance3D.new()
	body.mesh = mesh.commit()
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	body.material_override = paint
	return body

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1240,772)
	var view := SubViewport.new()
	view.size = Vector2i(size)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size.y
	cam.position.z = 700
	view.add_child(cam)
	view.add_child(_case())
	var k := preload("res://src/mesh_kit.gd").new()
	for x in [-419,-351,395]:
		k.box(Vector3(x,378,-6),Vector3(62,6,6),"737e85")
		k.box(Vector3(x,380,-3),Vector3(58,1,1),"bfc6ce")
	for side in [-1,1]:
		for i in 17:
			k.cyl(Vector3(594*side,(i-8)*5,4),2.6,1,"050708",Vector3(PI/2,0,0))
	for data in [[6.5,"353f45"],[5.5,"070c10"],[3.0,"243547"],[1.75,"111d2a"]]:
		k.cyl(Vector3(0,359,9-data[0]*0.5),data[0]*2,0.5,data[1],Vector3(PI/2,0,0))
	k.cyl(Vector3(1.33,360.5,10),1.7,1,"8698aa",Vector3(PI/2,0,0))
	k.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.finish(view)
