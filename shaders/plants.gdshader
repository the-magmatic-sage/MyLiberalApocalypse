shader_type spatial;
render_mode cull_disabled;
// Grass, flowers and trees from scripts/level/plants.gd. The colour is painted on the points, darker near
// the root. COLOR.a says how far a point moves in the wind.
#include "res://shaders/air.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gusts roll over the map, with a small shiver on top.
	float gust = sin(TIME * 1.1 - world.x * 0.35 - world.z * 0.2) + 0.5 * sin(TIME * 3.7 + world.x * 2.1 + world.z * 1.7);
	VERTEX.xz += vec2(0.07, 0.03) * gust * COLOR.a;
}

void fragment() {
	// Both sides of a leaf take the light of the side it was given, so thin leaves never flicker.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec4 ground = read_ground(world.xz);
	// Firs carry needles: fine streaks down every branch, light at the tips.
	float fir = smoothstep(0.8, 1.2, world.y);
	float needles = texture(noise_map, vec2((world.x + world.z) * 1.9, world.y * 0.5 + (world.x - world.z) * 0.4)).a;
	float clumps = texture(noise_map, world.xz * 0.5 + world.y * 0.31).a;
	vec3 paint = COLOR.rgb * mix(1.0, (0.35 + 0.9 * needles) * (0.6 + 0.8 * clumps), fir);
	paint = mix(paint, paint * vec3(1.1, 0.95, 0.7), fir * clumps);
	ALBEDO = paint;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	EMISSION = paint * LAMP * ground.a * 0.5 * (1.0 - smoothstep(0.5, 3.0, world.y));
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += lit * clamp(facing * 0.75 + 0.25, 0.0, 1.0);
	// Sun from behind comes through a leaf, warmer and greener.
	float through = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.4)), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += lit * vec3(0.85, 1.0, 0.25) * through * 0.8;
}
