shader_type spatial;
// Hats, glasses, backpacks and the rest. No pictures: each corner carries its colour, and its alpha is 0 where
// it glows. UV.x is how rough it is. UV.y is how far it may sway.

uniform vec3 pull = vec3(0.0);  // Where the wind and the run push loose parts, in the item's own space.

varying float glow;

void vertex() {
	float loose = UV.y;
	float wave = sin(TIME * 3.1 + VERTEX.y * 9.0 + VERTEX.x * 6.0) * 0.03 + sin(TIME * 1.7 + VERTEX.x * 11.0) * 0.015;
	VERTEX += (pull + NORMAL * wave * (1.0 + length(pull) * 4.0)) * loose;
	glow = 1.0 - COLOR.a;
}

void fragment() {
	float shine = 1.0 - UV.x;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	SPECULAR = 0.35 + 0.5 * shine;
	// There is nothing to mirror in this renderer, so shiny things get a painted sky: bright above, warm below.
	vec3 up = reflect(-VIEW, NORMAL);
	float sky = smoothstep(-0.1, 0.7, (INV_VIEW_MATRIX * vec4(up, 0.0)).y);
	EMISSION = COLOR.rgb * (glow * 1.6 + shine * shine * sky * 0.5) + mix(COLOR.rgb, vec3(1.0), 0.4) * edge * (0.12 + 0.35 * shine);
}
