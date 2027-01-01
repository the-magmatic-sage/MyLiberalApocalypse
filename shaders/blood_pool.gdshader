shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// A flat, uneven blot on the ground. COLOR = its colour and strength, INSTANCE_CUSTOM.x = its shape.
// Dark, blotchy and without an edge line, so it cannot be taken for a red danger zone.

varying flat float shape;

void vertex() {
	shape = INSTANCE_CUSTOM.x * 40.0;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float turn = atan(at.y, at.x);
	float far = length(at);
	float edge = 0.62 + 0.13 * sin(turn * 3.0 + shape) + 0.1 * sin(turn * 5.0 - shape * 1.7) + 0.07 * sin(turn * 9.0 + shape * 2.3);
	// A few loose drops around it.
	vec2 cell = at * 5.0 + shape;
	float drop = fract(sin(dot(floor(cell), vec2(12.7, 78.2))) * 437.5);
	float loose = step(0.8, drop) * step(length(fract(cell) - 0.5), 0.45 * drop - 0.1) * step(far, 0.95);
	float solid = max(smoothstep(edge, edge - 0.05, far), loose);
	if (solid < 0.02) {
		discard;
	}
	ALBEDO = COLOR.rgb * (0.75 + 0.25 * smoothstep(edge - 0.3, edge, far));
	ALPHA = solid * COLOR.a;
}
