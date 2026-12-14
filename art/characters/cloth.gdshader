shader_type spatial;

// glTF stores linear vertex colours. Compatibility shades directly in sRGB.
void vertex() {
	if (OUTPUT_IS_SRGB) {
		vec3 linear = COLOR.rgb;
		COLOR.rgb = mix(12.92 * linear, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.81;
}
