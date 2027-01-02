shader_type spatial;
// A hero's whole body in one draw. The browser renderer has no built-in subsurface scattering,
// so skin light is worked out here: red light bends furthest round a curve and shines through thin parts.

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
// Red: how thin. Green: roughness. Blue: 0 not skin, 0.4 skin, 1 a vein. Made by tools/sculpt/make_hero.py.
uniform sampler2D surface_map : hint_default_black, filter_linear_mipmap;
// The skin colour painted in colour_map, as linear light, so that it can be swapped for the one worked out below.
const vec3 PAINTED = vec3(0.680, 0.328, 0.171);
uniform float melanin : hint_range(0.0, 1.0) = 0.2;
uniform float blood : hint_range(0.0, 2.0) = 0.6;
uniform float veins : hint_range(0.0, 2.0) = 1.0;
uniform float scatter : hint_range(0.0, 2.0) = 1.0;
uniform vec3 rim_light : source_color = vec3(1.0, 0.90, 0.78);
uniform float transmission : hint_range(0.0, 2.0) = 1.0;

// The mouth is drawn here instead of sculpted, so it can move. UV2 is the place on the face, with the mouth in the middle.
uniform float mouth_open : hint_range(0.0, 1.0) = 0.0;
uniform float smile : hint_range(-1.0, 1.0) = 0.0;
uniform float smirk : hint_range(-1.0, 1.0) = 0.0;  // lifts his left corner
uniform float mouth_width = 0.56;
uniform vec2 lips = vec2(0.09, 0.13);  // upper and lower
uniform vec3 lip_tint = vec3(0.78, 0.50, 0.50);

// What the mall sells for this hero. Red: main work clothes. Green: second colour. Blue: hair. Made by tools/clothes/make_dyes.py.
uniform sampler2D dye_map : hint_default_black, filter_linear_mipmap;
// Without alpha the painted colour stays.
uniform vec4 dye_main : source_color = vec4(0.0);
uniform vec4 dye_second : source_color = vec4(0.0);
uniform vec4 dye_hair : source_color = vec4(0.0);
// How bright each of the three is painted, so that folds and shadows stay. Paint sits at about half its full colour.
uniform vec3 dye_shades = vec3(0.2);

varying vec3 smooth_normal;
varying vec2 skin_and_thin;

#include "res://shaders/skin_colour.gdshaderinc"

vec4 mouth(vec2 at, vec3 flesh) {
	float x = at.x / mouth_width;
	float bend = max(0.0, 1.0 - x * x);
	float y = at.y - (smile * 0.16 + 0.02) * x * x - smirk * 0.13 * smoothstep(-0.2, 1.0, x) + smile * 0.05;
	float top = mouth_open * 0.07 * bend + 0.010 * bend;
	float low = -mouth_open * 0.42 * sqrt(bend) - 0.010 * bend;
	float soft = fwidth(at.y) + 0.012;
	float inside = smoothstep(-soft, soft, top - y) * smoothstep(-soft, soft, y - low) * step(abs(x), 1.0);
	float upper = lips.x * bend * (1.0 - 0.28 * exp(-x * x * 40.0));
	float lower = lips.y * pow(bend, 0.8);
	float lip = smoothstep(-soft, soft, top + upper - y) * smoothstep(-soft, soft, y - low + lower) * smoothstep(1.0, 0.9, abs(x));
	// Round each lip a little: lighter in the middle of the lower one, darker at the line between them.
	float fold = 1.0 - 0.35 * exp(-pow((y - 0.5 * (top + low)) / 0.03, 2.0)) + 0.14 * exp(-pow((y - low + lower * 0.5) / 0.04, 2.0));
	vec3 colour = flesh * mix(vec3(1.0), lip_tint * fold, lip * 0.9);
	vec3 dark = vec3(0.10, 0.02, 0.02);
	float teeth = smoothstep(-soft, soft, y - (top - 0.10)) * smoothstep(0.03, 0.15, mouth_open) * smoothstep(0.92, 0.7, abs(x));
	float tongue = smoothstep(0.0, 0.10, low + 0.15 * bend - y) * smoothstep(0.3, 0.7, mouth_open);
	dark = mix(mix(dark, vec3(0.45, 0.12, 0.12), tongue), vec3(0.80, 0.76, 0.68), teeth);
	return vec4(mix(colour, dark, inside), max(inside, lip));
}

void fragment() {
	vec3 colour = texture(colour_map, UV).rgb;
	vec3 dyed = texture(dye_map, UV).rgb * vec3(dye_main.a, dye_second.a, dye_hair.a);
	vec3 folds = clamp(vec3(dot(colour, vec3(0.2126, 0.7152, 0.0722))) / dye_shades * 0.55, 0.0, 1.0);
	colour = mix(colour, dye_main.rgb * folds.r, dyed.r);
	colour = mix(colour, dye_second.rgb * folds.g, dyed.g);
	colour = mix(colour, dye_hair.rgb * folds.b, dyed.b);
	vec3 surface = texture(surface_map, UV).rgb;
	float skin = smoothstep(0.1, 0.35, surface.b);
	float vein = clamp((surface.b - 0.4) / 0.6, 0.0, 1.0) * veins * skin;
	float thin = smoothstep(0.38, 0.9, surface.r) * skin;
	vec3 flesh = colour / PAINTED * skin_colour(melanin, blood + thin * 0.2);
	flesh *= mix(vec3(1.0), vec3(0.62, 0.86, 0.98), min(vein * (1.0 - 0.7 * melanin), 1.0));
	ALBEDO = mix(colour, flesh, skin);
	float wet = 0.0;
	if (abs(UV2.x) < 1.0 && abs(UV2.y) < 0.9) {
		vec4 drawn = mouth(UV2, flesh / max(flesh.r, 0.001) * max(flesh.r, 0.12));
		ALBEDO = mix(ALBEDO, drawn.rgb, drawn.a);
		wet = drawn.a;
	}
	smooth_normal = NORMAL;
	skin_and_thin = vec2(skin, thin * (1.0 - 0.6 * melanin));
	// Light from behind and above draws the outline, so the hero stands out from any ground.
	float up = 0.5 + 0.5 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * up;
	EMISSION = (ALBEDO * 0.9 + 0.06) * rim_light * rim;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = mix(clamp(surface.g, mix(0.2, 0.5, skin), 1.0), 0.38, wet);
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
