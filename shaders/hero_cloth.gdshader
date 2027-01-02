shader_type spatial;
render_mode cull_disabled;
// Hi-vis cloth: an orange weave with a reflective band. Thin enough for the sun to show through.

uniform vec3 colour : source_color;
uniform vec3 band : source_color;
// Where the band runs, from the top of the cloth (0) to the hem (1).
uniform vec2 band_at = vec2(0.52, 0.76);

void fragment() {
	float threads = 0.94 + 0.06 * sin(UV.x * 900.0) * sin(UV.y * 260.0);
	float in_band = step(band_at.x, UV.y) * step(UV.y, band_at.y);
	float seam = smoothstep(0.03, 0.0, abs(UV.y - 0.96));
	// Folds hang from the belt and grow towards the hem. Dark edges match the painted depth on the rest of the clothes.
	float fold = abs(sin(UV.x * 46.0 + 1.3 * sin(UV.y * 3.0)));
	float hollow = (1.0 - smoothstep(0.0, 0.55, fold)) * smoothstep(0.05, 0.9, UV.y);
	float edge = smoothstep(0.965, 1.0, UV.y) + smoothstep(0.16, 0.0, UV.y) * 0.7;
	vec3 shade = mix(vec3(1.0), vec3(0.46, 0.50, 0.60), clamp(hollow * 0.55 + edge * 0.75 + seam * 0.4, 0.0, 1.0));
	ALBEDO = mix(colour, band, in_band) * threads * shade * (1.0 + 0.10 * smoothstep(0.8, 1.0, fold));
	ROUGHNESS = mix(0.8, 0.35, in_band);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = clamp((facing + 0.15) / 1.3, 0.0, 1.0) + 0.35 * clamp(-facing, 0.0, 1.0);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(60.0, 8.0, ROUGHNESS));
	SPECULAR_LIGHT += shine * (1.0 - ROUGHNESS) * 0.5 * ATTENUATION * LIGHT_COLOR / PI;
}
