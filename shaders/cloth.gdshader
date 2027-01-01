shader_type spatial;
// Tops and trousers, with the pattern drawn by maths. UV and UV2.x are the place on the body in metres:
// torso from the chest bone, legs from the hips (x is always positive there), and sleeves as the way
// round the arm and the way down it. UV2.y says which: 0 torso, 1 sleeve, 2 leg.

uniform int kind = 0;  // In the order of Tailor.KINDS
uniform vec3 main : source_color = vec3(0.2);
uniform vec3 second : source_color = vec3(1.0);
uniform vec3 third : source_color = vec3(0.0);

varying vec3 at;
varying flat float part;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float line(float x, float width, float soft) { return 1.0 - smoothstep(width - soft, width + soft, abs(x)); }
float repeat(float x, float step_size) { return (fract(x / step_size + 0.5) - 0.5) * step_size; }

// A spot in each cell of a grid, turned and moved at random. Returns the place inside it, in cells.
vec3 spot(vec2 p, float size, float spread) {
	vec2 cell = floor(p / size);
	float luck = hash(cell);
	vec2 inside = fract(p / size) - 0.5 - (vec2(luck, hash(cell + 7.0)) - 0.5) * spread;
	float turn = luck * 6.283;
	return vec3(mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * inside, hash(cell + 3.0));
}

void vertex() {
	at = vec3(UV, UV2.x);
	part = UV2.y;
}

void fragment() {
	float soft = clamp(fwidth(at.y) * 0.8, 0.0006, 0.02);
	bool torso = part < 0.5;
	bool sleeve = part > 0.5 && part < 1.5;
	bool front = at.z > 0.0;
	// A flat map of the surface: round the body, and down it.
	vec2 flat_at = torso || !sleeve ? vec2(torso ? atan(at.x, at.z) * 0.2 : atan(at.x - 0.13, at.z) * 0.09, at.y) : at.xy;
	vec3 colour = main;
	float rough = 0.9;
	float weave = 0.0;
	vec3 glow = vec3(0.0);

	if (kind == 0) {  // Tracksuit
		if (torso) {
			colour = mix(colour, third, smoothstep(0.07 - soft, 0.07 + soft, at.y));
			colour = mix(colour, second, line(at.y - 0.07, 0.012, soft));
			if (front) colour = mix(colour, second, line(at.x, 0.006, soft));
			colour = mix(colour, third, step(at.y, -0.37));
		} else {
			float side = sleeve ? at.x : (abs(at.z) < 0.5 && at.x > 0.13 ? at.z : 1.0);
			colour = mix(colour, second, line(side, 0.017, soft));
			if (sleeve) colour = mix(colour, third, step(0.57, at.y));
		}
		rough = 0.5;
	} else if (kind == 1) {  // Tropical shirt
		vec3 leaf = spot(flat_at + 0.03, 0.085, 0.3);
		float blade = length(leaf.xy * vec2(1.0, 3.2)) - 0.44;
		colour = mix(colour, main * 0.45, 1.0 - smoothstep(-0.03, 0.03, blade + 0.05 * sin(leaf.x * 40.0)));
		vec3 bloom = spot(flat_at, 0.1, 0.35);
		float petals = length(bloom.xy) - 0.24 - 0.09 * cos(atan(bloom.y, bloom.x) * 5.0);
		colour = mix(colour, mix(second, third, step(0.55, bloom.z)), 1.0 - smoothstep(-0.02, 0.02, petals));
		colour = mix(colour, mix(third, second, step(0.55, bloom.z)), 1.0 - smoothstep(-0.02, 0.02, length(bloom.xy) - 0.08));
		if (torso && front) {
			colour = mix(colour, main * 0.3, line(at.x - 0.016, 0.002, soft));
			colour = mix(colour, vec3(0.9), line(length(vec2(at.x, repeat(at.y, 0.09))), 0.007, soft));
		}
	} else if (kind == 2) {  // Tuxedo
		rough = 0.75;
		if (torso && front) {
			float opening = 0.012 + max(at.y + 0.2, 0.0) * 0.27;
			float shirt = 1.0 - smoothstep(opening - soft, opening + soft, abs(at.x));
			float lapel = 1.0 - smoothstep(0.0, soft * 2.0, abs(at.x) - opening - 0.045 * smoothstep(-0.2, 0.02, at.y));
			colour = mix(colour, main * 2.6 + 0.02, lapel * step(-0.2, at.y));
			colour = mix(colour, second * (1.0 - 0.18 * step(0.5, fract(at.x / 0.014)) * step(0.02, abs(at.x))), shirt * step(-0.2, at.y));
			colour = mix(colour, main, shirt * line(length(vec2(at.x, repeat(at.y + 0.02, 0.07))), 0.006, soft));
			vec2 bow = vec2(abs(at.x), at.y - 0.115);
			colour = mix(colour, third, step(bow.x, 0.055) * (1.0 - smoothstep(0.0, soft, abs(bow.y) - 0.009 - bow.x * 0.32)));
			colour = mix(colour, main * 2.5 + 0.04, line(length(vec2(at.x, repeat(at.y + 0.02, 0.08))), 0.009, soft) * step(at.y, -0.2));
			vec2 pocket = vec2(at.x - 0.13, at.y + 0.02);
			colour = mix(colour, second, step(abs(pocket.x), 0.024) * step(-0.012, pocket.y) * (1.0 - smoothstep(0.0, soft, pocket.y - 0.012 + abs(pocket.x) * 0.6)));
		} else if (sleeve) {
			colour = mix(colour, second, step(0.6, at.y));
		} else if (!torso && at.x > 0.13) {
			colour = mix(colour, second * 1.5, line(at.z, 0.01, soft));
			rough = 0.45;
		}
	} else if (kind == 3) {  // Flannel
		vec2 p = flat_at;
		float a = step(0.5, fract(p.x / 0.09)), b = step(0.5, fract(p.y / 0.09));
		colour = mix(main, second, (a + b) * 0.44);
		colour = mix(colour, third, 0.55 * max(line(repeat(p.x + 0.0225, 0.09), 0.0022, soft), line(repeat(p.y + 0.0225, 0.09), 0.0022, soft)));
		if (torso && front) {
			colour = mix(colour, main * 0.35, line(abs(at.x) - 0.017, 0.0016, soft));
			colour = mix(colour, third, line(length(vec2(at.x, repeat(at.y, 0.085))), 0.0065, soft));
		}
		weave = 0.1;
	} else if (kind == 4) {  // Gold
		vec2 cell = floor(flat_at / 0.0125);
		vec2 inside = fract(flat_at / 0.0125) - 0.5;
		float luck = hash(cell);
		colour = mix(third, main, 0.35 + 0.65 * smoothstep(0.52, 0.34, length(inside)));
		float glint = pow(0.5 + 0.5 * sin(luck * 40.0 + dot(VIEW, vec3(23.0, 31.0, 11.0)) + TIME * 1.5), 14.0);
		glow = mix(main, second, 0.6) * glint * (1.0 - smoothstep(0.3, 0.45, length(inside))) * 1.3;
		rough = 0.3;
	} else {  // Ducks
		colour = mix(colour, colour * 1.12 + 0.03, step(0.5, fract(flat_at.x / 0.05)));
		vec2 p = flat_at / 0.1;
		p.x += 0.5 * mod(floor(p.y), 2.0);
		vec2 q = fract(p) - 0.5;
		float body = min(length((q - vec2(0.03, -0.08)) * vec2(0.75, 1.0)) - 0.16, length(q - vec2(-0.11, 0.11)) - 0.105);
		float beak = length((q - vec2(-0.25, 0.1)) * vec2(0.6, 1.0)) - 0.045;
		colour = mix(colour, third, 1.0 - smoothstep(-0.01, 0.01, beak));
		colour = mix(colour, second, 1.0 - smoothstep(-0.01, 0.01, body));
		colour = mix(colour, vec3(0.05), 1.0 - smoothstep(0.016, 0.024, length(q - vec2(-0.13, 0.14))));
	}
	float threads = sin(flat_at.x * 900.0) * sin(flat_at.y * 900.0) * (1.0 - smoothstep(0.0005, 0.0025, soft));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = colour * (1.0 + threads * (0.05 + weave)) * (FRONT_FACING ? 1.0 : 0.3);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	EMISSION = glow + colour * edge * 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
