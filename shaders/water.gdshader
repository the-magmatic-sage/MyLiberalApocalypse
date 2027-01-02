shader_type spatial;
render_mode specular_disabled;
// The pond. Opaque and painted: the floor is looked up where a bent ray would hit it, caustics move
// over it, and `mirror` holds the scene drawn upside down by a second camera (scripts/level/pond.gd).
#include "res://shaders/air.gdshaderinc"

uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float mirror_on = 0.0;
uniform vec2 middle;
uniform float radius = 8.0;
uniform float depth = 0.9;
uniform vec3 shallow : source_color = vec3(0.34, 0.66, 0.64);
uniform vec3 deep : source_color = vec3(0.05, 0.22, 0.3);
uniform vec3 sky_low : source_color = vec3(0.95, 0.6, 0.42);
uniform vec3 sky_high : source_color = vec3(0.3, 0.4, 0.62);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 waves(vec2 p) {
	// Slopes, from the same noise read twice while it slides, plus rings from the fountain.
	vec2 e = vec2(0.06, 0.0);
	vec2 a = p * 0.11 + vec2(TIME * 0.018, TIME * 0.011);
	vec2 b = p * 0.17 - vec2(TIME * 0.013, -TIME * 0.016);
	float here = texture(noise_map, a).g + texture(noise_map, b).g;
	float right = texture(noise_map, a + e.xy * 0.11).g + texture(noise_map, b + e.xy * 0.17).g;
	float down = texture(noise_map, a + e.yx * 0.11).g + texture(noise_map, b + e.yx * 0.17).g;
	vec2 out_way = p - middle;
	float far = length(out_way);
	float ring = cos(far * 7.0 - TIME * 5.0) * exp(-max(far - 1.4, 0.0) * 0.55) * 0.13;
	return vec2(right - here, down - here) / e.x * 0.35 + out_way / max(far, 0.01) * ring;
}

void fragment() {
	vec2 slope = waves(world.xz);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 bent = refract(look, up, 0.75);
	float far = distance(world.xz, middle);
	float deepness = depth * smoothstep(radius, radius - 3.5, far) + 0.12;
	vec2 bed = world.xz + bent.xz / max(-bent.y, 0.2) * deepness;

	// Caustics: two nets sliding over each other. Only where they agree is it bright.
	float net = min(texture(noise_map, bed * 0.3 + vec2(TIME * 0.021, TIME * 0.012)).b,
		texture(noise_map, bed * 0.37 - vec2(TIME * 0.017, TIME * 0.023) + 0.4).b);
	float sunlit = 1.0 - read_ground(world.xz).r * 0.8;
	float tile = texture(noise_map, bed * 0.3).r;
	vec3 floor_paint = shallow * (0.55 + 0.5 * tile) * (0.75 + net * 2.2 * sunlit);
	vec3 body = mix(floor_paint, deep * (0.8 + net * 1.2 * sunlit), 1.0 - exp(-deepness * 1.5));

	body *= min(sky_tint, vec3(1.0));

	vec3 bounce = reflect(look, up);
	vec3 sky = mix(sky_low, sky_high, clamp(bounce.y * 1.4 - 0.1 - bounce.x * 0.18, 0.0, 1.0));
	sky *= sky_tint;
	sky *= 0.75 + 0.5 * textureLod(noise_map, world.xz * 0.012 + bounce.xz * 0.35, 0.0).r;
	vec4 copy = textureLod(mirror, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + slope * vec2(0.03, -0.03), 0.0);
	vec3 seen = mix(sky, copy.rgb, copy.a * mirror_on);
	float fresnel = 0.1 + 0.9 * pow(1.0 - clamp(dot(-look, up), 0.0, 1.0), 4.0);
	fresnel = mix(fresnel, 0.5, copy.a * mirror_on);

	// Sun glints, far over white so the bloom picks them up.
	vec3 to_sun = normalize(vec3(-sun_fall.x, 1.0, -sun_fall.y));
	float glint = pow(clamp(dot(bounce, to_sun), 0.0, 1.0), 220.0) * 7.0;
	float sparkle = smoothstep(0.72, 0.9, texture(noise_map, world.xz * 0.9 + TIME * 0.03).a * 0.6 + length(slope) * 0.9) * 0.25;
	float rim = smoothstep(0.28, 0.0, radius - far - texture(noise_map, world.xz * 0.5 + TIME * 0.02).a * 0.35);

	ALBEDO = vec3(0.0);
	EMISSION = mix(body, seen, fresnel) + vec3(1.0, 0.7, 0.42) * (glint + sparkle) * sunlit + vec3(0.75, 0.8, 0.78) * rim * 0.35;
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}
