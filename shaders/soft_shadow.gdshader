shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Shadows of everything that moves, worked out per pixel: a capsule laid along the sun's direction,
// sharp at the feet and softer towards the head. INSTANCE_CUSTOM: x = radius, y = height.
#include "res://shaders/air.gdshaderinc"

const vec3 SHADE = vec3(0.03, 0.022, 0.07);

varying vec2 from_feet;
varying flat vec2 size;
varying flat float strength;

void vertex() {
	size = INSTANCE_CUSTOM.xy;
	vec2 feet = MODEL_MATRIX[3].xz;
	vec2 reach = sun_fall * size.y;
	vec2 half_size = abs(reach) * 0.5 + size.x * 2.0 + 0.25;
	from_feet = reach * 0.5 + VERTEX.xz * 2.0 * half_size;
	VERTEX = vec3(from_feet.x, 0.0, from_feet.y);
	// Someone standing in a house's shadow casts none of their own.
	strength = 1.0 - read_ground(feet).r;
}

void fragment() {
	vec2 reach = sun_fall * size.y;
	float along = clamp(dot(from_feet, reach) / max(dot(reach, reach), 0.01), 0.0, 1.0);
	float away = length(from_feet - reach * along);
	float blur = 0.1 + 0.3 * along;
	float body = smoothstep(size.x * mix(1.0, 0.7, along) + blur, size.x * 0.6 - blur, away) * mix(0.62, 0.34, along);
	float contact = smoothstep(size.x * 1.7, 0.0, length(from_feet)) * 0.5;
	ALBEDO = SHADE;
	ALPHA = max(body * strength, contact);
}
