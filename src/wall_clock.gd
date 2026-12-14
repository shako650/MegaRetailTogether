extends Node3D
const Kit = preload("res://src/mesh_kit.gd")

var hour:MeshInstance3D
var minute:MeshInstance3D

func _disc(radius:float,z:float,depth:float,col:String):
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = depth
	shape.radial_segments = 72
	disc.mesh = shape
	disc.rotation.x = PI/2
	disc.position.z = z
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color(col)
	disc.material_override = finish
	add_child(disc)

func _ready():
	_disc(0.523,0,0.091,"303e3e")
	_disc(0.491,0.048,0.018,"ba976b")
	_disc(0.475,0.059,0.012,"fff4d8")
	var k := Kit.new()
	for i in 60:
		var big := i%5==0
		var p := Vector3(0,0.398 if big else 0.431,0.068)
		var rot := Vector3(0,0,i*TAU/60)
		k.box(p.rotated(Vector3.BACK,rot.z),Vector3(0.039,0.114,0.007) if big else Vector3(0.009,0.036,0.006),"202e2f",rot)
	k.finish(self)
	k.box(Vector3(0,0.109,0.079),Vector3(0.064,0.307,0.013),"222d2c")
	hour = k.finish(self)
	k.box(Vector3(0,0.143,0.094),Vector3(0.037,0.466,0.012),"872733")
	minute = k.finish(self)
	_disc(0.047,0.109,0.02,"283336")
	_disc(0.023,0.124,0.013,"d9ab70")
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sync(minutes:int):
	hour.rotation.z = -(minutes%720)*TAU/720.0
	minute.rotation.z = -(minutes%60)*TAU/60.0
