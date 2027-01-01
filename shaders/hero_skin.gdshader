shader_type spatial;
// A hero's whole body in one draw. The browser renderer has no built-in subsurface scattering,
// so skin light is worked out here: red light bends furthest round a curve and shines through thin parts.

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
// Red: how thin. Green: roughness. Blue: 0 not skin, 0.4 skin, 1 a vein. Made by tools/sculpt/make_chad.py.
uniform sampler2D surface_map : hint_default_black, filter_linear_mipmap;
// The skin colour painted in colour_map, as linear light, so that it can be swapped for the one worked out below.
const vec3 PAINTED = vec3(0.680, 0.328, 0.171);
uniform float melanin : hint_range(0.0, 1.0) = 0.2;
uniform float blood : hint_range(0.0, 2.0) = 0.6;
uniform float veins : hint_range(0.0, 2.0) = 1.0;
uniform float scatter : hint_range(0.0, 2.0) = 1.0;
uniform float transmission : hint_range(0.0, 2.0) = 1.0;

varying vec3 smooth_normal;
varying vec2 skin_and_thin;

// Melanin takes blue light first and red last; blood takes green. 0.2 is Chad, 1.0 is very dark skin.
vec3 skin_colour(float pigment, float red) {
	vec3 taken = vec3(1.25, 1.60, 2.25) * pow(vec3(max(pigment, 0.001)), vec3(0.99, 0.751, 0.45));
	return vec3(0.92, 0.80, 0.70) * exp(-taken - red * vec3(0.08, 0.70, 0.55));
}

void fragment() {
	vec3 colour = texture(colour_map, UV).rgb;
	vec3 surface = texture(surface_map, UV).rgb;
	float skin = smoothstep(0.1, 0.35, surface.b);
	float vein = clamp((surface.b - 0.4) / 0.6, 0.0, 1.0) * veins * skin;
	float thin = smoothstep(0.38, 0.9, surface.r) * skin;
	vec3 flesh = colour / PAINTED * skin_colour(melanin, blood + thin * 0.5);
	flesh *= mix(vec3(1.0), vec3(0.62, 0.86, 0.98), min(vein * (1.0 - 0.7 * melanin), 1.0));
	ALBEDO = mix(colour, flesh, skin);
	smooth_normal = NORMAL;
	skin_and_thin = vec2(skin, thin * (1.0 - 0.6 * melanin));
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = clamp(surface.g, mix(0.2, 0.5, skin), 1.0);
	SPECULAR = mix(0.35, 0.5, skin);
}

float gloss(float facing, float rough) {
	float a = rough * rough;
	float d = facing * facing * (a * a - 1.0) + 1.0;
	return a * a / max(d * d, 0.0001);
}

void light() {
	float skin = skin_and_thin.x;
	float sharp = dot(NORMAL, LIGHT);
	float broad = dot(normalize(smooth_normal), LIGHT);
	// Each colour of light ignores small bumps, and wraps past the edge of shadow, by its own amount.
	vec3 facing = mix(vec3(sharp), vec3(broad), vec3(0.75, 0.35, 0.15) * skin * min(scatter, 1.0));
	vec3 wrap = vec3(0.45, 0.16, 0.06) * skin * scatter;
	vec3 lit = clamp((facing + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	vec3 shade = mix(vec3(ATTENUATION), pow(vec3(ATTENUATION), vec3(0.55, 1.0, 1.25)), skin);
	// Light from behind a thin part. The part shades itself, so the shadow only half counts.
	float behind = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.35)), 0.0, 1.0), 3.0) + 0.10 * clamp(-broad, 0.0, 1.0);
	vec3 through = vec3(1.0, 0.24, 0.10) * behind * skin_and_thin.y * transmission * mix(ATTENUATION, 1.0, 0.5);
	DIFFUSE_LIGHT += (lit * shade + through) * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	float shine = max(dot(NORMAL, halfway), 0.0);
	float edge = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, halfway), 0.0), 5.0);
	// Skin has a tight oily highlight over a wide soft one.
	float spread = mix(gloss(shine, ROUGHNESS), 0.3 * gloss(shine, ROUGHNESS * 0.7) + 0.7 * gloss(shine, min(ROUGHNESS * 1.35, 1.0)), skin);
	SPECULAR_LIGHT += spread * edge * 0.25 * max(sharp, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
