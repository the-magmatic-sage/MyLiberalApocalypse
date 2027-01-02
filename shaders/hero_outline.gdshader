shader_type spatial;
// A thin dark line round a hero: the same model once more, a little fatter, drawn inside out.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

// How wide, as a share of the distance to the camera, so that it stays about as wide on screen.
uniform float width = 0.0011;
uniform float widest = 0.022;
uniform float behind_by = 0.07;  // metres
uniform vec3 line : source_color = vec3(0.07, 0.045, 0.06);

void vertex() {
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += normalize(NORMAL) * min(away * width, widest);
	// Sits a little further back, so that it rings the whole figure and draws no lines across the face.
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 behind = PROJECTION_MATRIX * vec4(seen.xyz * (1.0 + behind_by / away), 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = behind.z / behind.w * POSITION.w;
}

void fragment() {
	ALBEDO = line;
}
