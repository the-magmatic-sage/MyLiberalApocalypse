shader_type spatial;
// Guns have no textures. Each corner carries a colour, and its alpha says who paints it:
// 1.0 keeps its own colour, 0.66 takes the main paint, 0.33 takes the second paint.

uniform vec3 main_paint : source_color = vec3(0.3);
uniform vec3 second_paint : source_color = vec3(0.1);
uniform float gloss : hint_range(0.0, 1.0) = 0.35;

varying flat float zone;

void vertex() {
	zone = COLOR.a;
}

void fragment() {
	float painted = 1.0 - step(0.83, zone);
	vec3 paint = mix(second_paint, main_paint, step(0.5, zone));
	// Painted corners store only their shade, with 0.5 as the usual one.
	vec3 colour = mix(COLOR.rgb, paint * COLOR.r * 2.0, painted);
	ALBEDO = colour;
	// Bare steel shines more than paint.
	METALLIC = mix(0.55, 0.1, painted);
	ROUGHNESS = mix(0.42, 1.0 - gloss * 0.75, painted);
	// A bright edge, as on worn corners, so a dark gun still reads from high above.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = colour * edge * 0.35 + vec3(0.012);
}
