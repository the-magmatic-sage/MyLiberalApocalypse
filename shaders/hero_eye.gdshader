shader_type spatial;
// An eye drawn by sums instead of a picture, so any colour stays sharp up close.
// UV is the place on the eye seen from the front, with (0, 0) in the middle and 1 about 12 mm out.

uniform vec3 iris : source_color = vec3(0.25, 0.45, 0.36);
uniform vec3 inner_iris : source_color = vec3(0.62, 0.45, 0.20);
uniform vec3 white : source_color = vec3(0.93, 0.90, 0.85);
uniform float iris_size : hint_range(0.3, 1.0) = 0.66;
uniform float pupil : hint_range(0.1, 0.8) = 0.36;
// Where he looks, in the same units as UV.
uniform vec2 gaze = vec2(0.0);
uniform float seed = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

// Noise round a circle: `turns` must be whole so that the ends meet.
float ring_noise(float angle, float radius, float turns) {
	vec2 p = vec2((angle / TAU + 0.5) * turns, radius);
	vec2 cell = floor(p);
	vec2 part = smoothstep(0.0, 1.0, fract(p));
	float a = mix(hash(vec2(mod(cell.x, turns), cell.y)), hash(vec2(mod(cell.x + 1.0, turns), cell.y)), part.x);
	float b = mix(hash(vec2(mod(cell.x, turns), cell.y + 1.0)), hash(vec2(mod(cell.x + 1.0, turns), cell.y + 1.0)), part.x);
	return mix(a, b, part.y);
}

void fragment() {
	vec2 at = UV - gaze;
	float out_to = length(at);
	// The iris sits behind a clear dome, so it slides a little as the view moves.
	vec3 across = normalize(VIEW);
	at -= across.xy / max(across.z, 0.3) * 0.10 * smoothstep(iris_size, 0.0, out_to);
	float r = length(at) / iris_size;
	float angle = atan(at.y, at.x);
	float open = pupil + 0.03 * (ring_noise(angle, 0.0, 9.0) - 0.5);
	float across_iris = clamp((r - open) / (1.0 - open), 0.0, 1.0);
	float fibres = ring_noise(angle + 0.25 * sin(r * 9.0), r * 2.5, 64.0) * 0.6 + ring_noise(angle, r * 5.0, 150.0) * 0.4;
	float crypts = smoothstep(0.62, 0.9, ring_noise(angle, across_iris * 3.0, 17.0));
	vec3 colour = mix(inner_iris, iris, smoothstep(0.05, 0.45, across_iris + 0.25 * (fibres - 0.5)));
	colour *= 0.55 + 0.95 * fibres;
	colour *= 1.0 - 0.5 * crypts;
	colour *= 1.0 - 0.75 * smoothstep(0.72, 1.0, r);  // the dark ring round the iris
	colour *= smoothstep(open - 0.04, open + 0.05, r);  // the pupil
	float veiny = smoothstep(0.80, 0.97, ring_noise(angle + 0.5 * sin(out_to * 7.0), out_to * 1.5, 40.0)) * smoothstep(1.0, 1.7, out_to);
	vec3 ball = mix(white, vec3(0.72, 0.22, 0.18), veiny * 0.45);
	ball *= 1.0 - 0.30 * smoothstep(0.55, 1.05, abs(UV.y));  // shade from the eyelids
	ALBEDO = mix(colour, ball, smoothstep(0.94, 1.06, r));
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	// The far side of a wet eye always catches some light: one small fixed glint keeps it alive.
	EMISSION = vec3(0.9) * smoothstep(0.16, 0.10, length(UV - vec2(0.24, 0.30)));
}
