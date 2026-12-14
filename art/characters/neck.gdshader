shader_type spatial;

// Transform the rest pose at the collar into the current head's local space.
uniform mat4 collar_from_head = mat4(1.0);

void vertex() {
	// Blend below the mastoid. The chin stays rigid even when looking down.
	float t = clamp((VERTEX.y + 0.016 + max(0.0,VERTEX.z - 0.022)) / 0.091, 0., 1.);
	if (t < 1.) {
		float weight = t * t * (3.0 - 2.0 * t);
		vec3 anchor = (collar_from_head * vec4(VERTEX,1.)).xyz;
		// Differentiate the blend so lighting also follows the curved neck.
		vec3 gradient = vec3(0.,1.,step(0.022,VERTEX.z)) * (6.*t*(1.-t)/0.091);
		mat3 jacobian = mat3(collar_from_head) * (1.-weight) + mat3(weight);
		vec3 delta = VERTEX - anchor;
		jacobian += mat3(delta*gradient.x,delta*gradient.y,delta*gradient.z);
		NORMAL = normalize(cross(jacobian[1],jacobian[2])*NORMAL.x
			+ cross(jacobian[2],jacobian[0])*NORMAL.y + cross(jacobian[0],jacobian[1])*NORMAL.z);
		VERTEX = mix(anchor,VERTEX,weight);
	}
	if (OUTPUT_IS_SRGB) {
		vec3 linear = COLOR.rgb;
		COLOR.rgb = mix(12.92 * linear, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.81;
}
