shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// INSTANCE_CUSTOM: x = hit flash, y = hop phase, z = hop speed.
varying float flash;

void vertex() {
	float hop = TIME * INSTANCE_CUSTOM.z * 3.0 + INSTANCE_CUSTOM.y;
	VERTEX.y += abs(sin(hop)) * 0.16;
	VERTEX.x += sin(hop) * VERTEX.y * 0.10;
	flash = INSTANCE_CUSTOM.x;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, vec3(1.0), flash);
	EMISSION = vec3(flash * 0.6);
}
