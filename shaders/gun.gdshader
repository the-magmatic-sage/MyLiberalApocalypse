shader_type spatial;
// Guns have no textures. Each corner carries a colour, and its alpha says who paints it:
// 1.0 keeps its own colour, 0.66 takes the main paint, 0.33 takes the second paint.

uniform vec3 main_paint : source_color = vec3(0.3);
uniform vec3 second_paint : source_color = vec3(0.1);
uniform float gloss : hint_range(0.0, 1.0) = 0.35;

// What is drawn in the second paint over the main one. The numbers are the rows of Armoury.WRAPS.
uniform int wrap = 0;

varying flat float zone;
varying vec3 place;

void vertex() {
	zone = COLOR.a;
	place = VERTEX;
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 share = smoothstep(0.0, 1.0, fract(at));
	vec4 corners = fract(sin(vec4(dot(cell, vec2(12.9, 78.2)), dot(cell + vec2(1, 0), vec2(12.9, 78.2)),
		dot(cell + vec2(0, 1), vec2(12.9, 78.2)), dot(cell + vec2(1, 1), vec2(12.9, 78.2)))) * 437.58);
	return mix(mix(corners.x, corners.y, share.x), mix(corners.z, corners.w, share.x), share.y);
}

// How much of the second paint lies here, 0 to 1. Forward is z, up is y.
float drawn(vec3 at) {
	vec2 side = vec2(at.z, at.y + at.x * 0.8) * 22.0;
	float value = -1.0;  // Above 0 is the second paint
	if (wrap == 1) {  // Slanted bars
		value = abs(fract((side.x + side.y) * 0.42) - 0.5) - 0.25;
	} else if (wrap == 2) {  // Blotches
		value = (noise(side * 0.9) * 0.65 + noise(side * 2.1 + 7.0) * 0.35 - 0.5) * 2.0;
	} else if (wrap == 3) {  // Squares
		vec2 half_cell = fract(side * 0.5) - 0.5;
		value = half_cell.x * half_cell.y * 4.0;
	} else if (wrap == 4) {  // Dots, every other row shifted
		vec2 grid = side * 0.85 + vec2(floor(side.y * 0.85) * 0.5, 0.0);
		value = 0.32 - length(fract(grid) - 0.5);
	} else if (wrap == 5) {  // One half each
		value = at.y * 22.0 - 1.2 + 0.35 * sin(at.z * 40.0);
	} else if (wrap == 6) {  // Tiger
		float wave = side.x * 0.75 + (noise(side * vec2(0.6, 1.1)) - 0.5) * 2.2;
		value = 0.2 + 0.05 * side.y - abs(fract(wave) - 0.5) * 1.1;
	} else if (wrap == 7) {  // Thrown at it
		vec2 cell = floor(side * 0.6);
		vec2 off = vec2(noise(cell * 3.7), noise(cell * 5.3 + 9.0));
		value = 0.1 + 0.3 * off.y - length(fract(side * 0.6) - 0.3 - 0.4 * off) + 0.12 * noise(side * 3.0);
	}
	float soft = max(fwidth(value), 0.001);
	return smoothstep(-soft, soft, value);
}

void fragment() {
	float painted = 1.0 - step(0.83, zone);
	float main_zone = step(0.5, zone);
	vec3 paint = mix(second_paint, main_paint, main_zone);
	if (wrap > 0 && painted * main_zone > 0.5) {
		paint = mix(paint, second_paint, drawn(place));
	}
	float mirror = wrap == 8 ? painted : 0.0;
	// Painted corners store only their shade, with 0.5 as the usual one.
	vec3 colour = mix(COLOR.rgb, paint * COLOR.r * 2.0, painted);
	ALBEDO = colour;
	// Bare steel shines more than paint.
	METALLIC = mix(mix(0.55, 0.1, painted), 0.85, mirror);
	ROUGHNESS = mix(mix(0.42, 1.0 - gloss * 0.75, painted), 0.2, mirror);
	// A bright edge, as on worn corners, so a dark gun still reads from high above.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = colour * edge * 0.35 + vec3(0.012);
}
