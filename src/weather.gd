extends Node3D
const District = preload("res://src/district.gd")
var rain := MultiMeshInstance3D.new()
var clock := 0.0
var rainy := false
var material := ShaderMaterial.new()
var last_stamp := -1

func _ready():
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float seconds;
void vertex() {
	float t = fract(INSTANCE_CUSTOM.r + seconds * (1.3 + INSTANCE_CUSTOM.g * 0.4));
	VERTEX.x -= VERTEX.y * 0.088;
	VERTEX.y += (1.0 - t) * 6.0;
	VERTEX.x += t * 0.53;
}
void fragment(){
	ALBEDO = vec3(0.78,0.84,0.91);
	ALPHA = 0.34;
}"""
	material.shader = shader
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.011,0.155)
	streak.material = material
	drops.mesh = streak
	drops.instance_count = 1640
	drops.custom_aabb = AABB(Vector3(-14,-0.4,9),Vector3(28,7,11))
	var rng := RandomNumberGenerator.new()
	rng.seed = 121
	for i in drops.instance_count:
		var at := Vector3(rng.randf_range(-13,13),-0.18,rng.randf_range(9.6,19.5))
		drops.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0))
	rain.multimesh = drops
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func update_day(world,s:Dictionary,dt:float):
	if rainy:
		clock = fmod(clock+dt,3600.0)
		material.set_shader_parameter("seconds",clock)
	var stamp:int = s.day*1440+int(s.minutes)
	if stamp==last_stamp: return
	last_stamp = stamp
	rainy = District.rainy(s.day)
	rain.visible = rainy
	var env:Environment = world.get_world_3d().environment
	var light := clampf(sin((s.minutes-383.0)/878.0*PI),0.0,1.0)
	var dusk := smoothstep(990.0,1200.0,s.minutes)
	var sky := Color("a6ddf1").lerp(Color("f0b593"),dusk)
	env.background_color = (Color("95a7b5") if rainy else sky).lerp(Color("45556a"),dusk*dusk*0.68)
	env.ambient_light_color = Color("e1e9f4" if rainy else "fffbf6").lerp(Color("c3cfe2"),dusk*0.69)
	env.ambient_light_energy = 0.48+0.16*light-(0.045 if rainy else 0.0)
	world.sun.rotation_degrees = Vector3(-12-light*39,68-(s.minutes-480)*0.14,0)
	world.sun.light_color = Color("e3eaf0" if rainy else "fff4e5").lerp(Color("ffb278"),dusk)
	world.sun.light_energy = (0.054 if rainy else 0.19)*light
