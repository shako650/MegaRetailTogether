shader_type spatial;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D packed_map : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = world_pos.xz;
	vec2 uv = p*0.36;
	vec2 line = abs(fract(p/0.8)-0.5);
	float grout = smoothstep(0.492,0.5,max(line.x,line.y));
	float lum = dot(texture(aggregate,uv).rgb,vec3(0.27,0.59,0.14));
	vec3 base = vec3(0.73,0.73,0.71) * (0.77+0.38*lum);
	ALBEDO = base*(1.0-0.18*grout);
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = 0.22;
	ROUGHNESS = 0.32+0.33*texture(packed_map,uv).g;
	SPECULAR = 0.19;
}
