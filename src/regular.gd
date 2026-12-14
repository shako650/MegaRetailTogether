extends RefCounted

const MODELS = {
	6: preload("res://art/characters/regular.glb"),
	7: preload("res://art/characters/watch.glb")
}
const FABRIC = preload("res://art/characters/cloth.gdshader")

# The GLB is assembled for editing. All animated copies reuse its imported meshes.
static func meshes(style:int) -> Dictionary:
	var root:Node = MODELS[style].instantiate()
	var items := {}
	var cloth := ShaderMaterial.new()
	cloth.shader = FABRIC
	for child in root.find_children("*","MeshInstance3D",true,false):
		child.mesh.surface_set_material(0,cloth)
		items[String(child.name)] = child.mesh
	root.free()
	return items
