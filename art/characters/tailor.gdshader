shader_type spatial;

// A strip follows two rigid bones. Blend their rotations around the seam
// rather than mixing positions, to retain volume when the arm folds.
uniform vec4 cap;
uniform vec4 bend;
uniform float joint;
uniform float falloff;
uniform float side;

vec3 swivel(vec3 v, vec3 axis, float angle) {
	float c = cos(angle);
	return v * c + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0-c);
}

void vertex() {
	float y = VERTEX.y;
	// Only the sleeve has a fixed shoulder cap.
	if (joint > -0.35) {
		VERTEX.y -= 0.012*smoothstep(-0.100,0.055,y);
		VERTEX.x -= side*0.023*smoothstep(-0.03,0.055,y);
		float pin = smoothstep(-0.15, 0.06, y);
		float angle = pin * cap.w;
		VERTEX.x += side * 0.009 * (1.0-smoothstep(-0.08,0.015,y))*smoothstep(-0.27,-0.13,y);
		VERTEX = swivel(VERTEX, cap.xyz, angle);
		NORMAL = swivel(NORMAL, cap.xyz, angle);
	}
	float k = 1.0-smoothstep(joint-falloff, joint+falloff, y);
	vec3 pivot = vec3(0.,joint,0.);
	VERTEX = pivot + swivel(VERTEX-pivot,bend.xyz,k*bend.w);
	NORMAL = swivel(NORMAL,bend.xyz,k*bend.w);
	if (OUTPUT_IS_SRGB) {
		vec3 linear = COLOR.rgb;
		COLOR.rgb = mix(12.92 * linear, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.83;
}
