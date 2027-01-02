// What every outdoor surface shares: the painted shadows, the lamp light and the mist.
// scripts/level/terrain.gd fills these in. Without a level they stay empty and do nothing.

// One picture of the whole map from above: R = sun blocked, G = corners light cannot reach,
// B = worn ground along paths, A = lamp light.
// Where the hero stands. Main sets it every frame.
global uniform vec2 hero_at;
global uniform sampler2D ground_map : filter_linear, repeat_disable;
// 1 / width of that picture in metres, or 0 when there is none.
global uniform float ground_scale;
// R = large patches, G = mist, B = caustics, A = fine noise.
global uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
// Metres a shadow moves per metre of height.
global uniform vec2 sun_fall;
global uniform float mist;
// What the sky does to the mist and the water: 1 at dusk, darker and bluer at night.
global uniform vec3 sky_tint;

const vec3 LAMP = vec3(1.0, 0.62, 0.28);
const float MIST_TOP = 2.6;

vec4 read_ground(vec2 at) {
	return ground_scale > 0.0 ? textureLod(ground_map, at * ground_scale + 0.5, 0.0) : vec4(0.0);
}

// Real volumetric fog needs a stronger renderer. This walks the view ray through the lowest metres
// of air in three steps. A step is dark when the painted shadow says its sunbeam is blocked, so
// houses and trees cut shafts into the mist. It thins out around the hero to keep the fight clear.
vec4 mist_over(vec3 world, vec3 eye) {
	// From below is the pond's mirror: the water adds its own mist.
	if (mist <= 0.0 || ground_scale <= 0.0 || eye.y < world.y) {
		return vec4(0.0);
	}
	vec3 ray = (eye - world) / max(eye.y - world.y, 0.1);
	float depth = max(MIST_TOP - world.y, 0.0);
	float thick = 0.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float up = depth * (float(i) + 0.5) / 3.0;
		vec3 p = world + ray * up;
		vec2 drift = vec2(TIME * 0.011, TIME * 0.004) * (1.0 + 0.5 * float(i));
		float puff = textureLod(noise_map, p.xz * 0.027 + drift, 0.0).g;
		puff = smoothstep(0.38, 0.85, puff) * (1.0 - p.y / MIST_TOP) * depth;
		vec4 under = read_ground(p.xz + sun_fall * p.y);
		thick += puff;
		glow += puff * (mix(vec3(0.5, 0.32, 0.2), vec3(0.13, 0.13, 0.24), under.r) * sky_tint + LAMP * under.a * 0.8);
	}
	float clear = mix(0.15, 1.0, smoothstep(3.0, 13.0, distance(world.xz, hero_at)));
	return vec4(glow / max(thick, 0.001), (1.0 - exp(-thick * 0.15)) * mist * clear);
}
