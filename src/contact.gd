extends RefCounted

# A procedural opacity falloff under items whose geometry is instanced.
static var material:StandardMaterial3D

static func mesh(w:float,d:float) -> PlaneMesh:
	if not material:
		var img := Image.create(64,64,false,Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := (Vector2(x,y)-Vector2(31.5,31.5))/32.0
				var r := pow(absf(p.x),3)+pow(absf(p.y),3)
				img.set_pixel(x,y,Color(0.06,0.049,0.04,0.36*(1-smoothstep(0.0,1,r))))
		img.generate_mipmaps()
		material = StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(img)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,d)
	plane.material = material
	return plane

static func add(parent:Node,at:Vector3,w:float,d:float):
	var obj := MeshInstance3D.new()
	obj.mesh = mesh(w,d)
	obj.position = at
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
