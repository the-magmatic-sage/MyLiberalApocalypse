shader_type spatial;
// A sculpted boss in one draw. UV2.x is how much a spot shines by itself (eyes, hair, glasses),
// UV2.y is where the hair takes this boss's own colour. Made by tools/sculpt/make_boss.py.
#include "res://shaders/air.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform vec3 hair : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(1.0);
// 1 for a moment after a hit, and how much of a shield shows on the edges.
uniform float flash = 0.0;
uniform vec3 shield : source_color = vec3(0.4, 0.8, 1.0);
uniform float shielded = 0.0;

varying vec3 world;
varying float sun;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 paint = texture(colour_map, UV).rgb;
	paint *= mix(vec3(1.0), hair, UV2.y);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	vec4 map = read_ground(world.xz);
	sun = 1.0 - map.r * 0.75;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(paint, vec3(1.0, 0.95, 0.9), flash * 0.55);
	ROUGHNESS = 0.62;
	SPECULAR = 0.4;
	EMISSION = paint * mix(glow, vec3(1.0), UV2.y) * UV2.x * 1.5
		+ paint * LAMP * map.a * 0.5
		+ paint * edge * vec3(0.35, 0.5, 0.75) * 0.9
		+ shield * edge * shielded * 1.6
		+ vec3(flash * 0.25);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT) * 0.85 + 0.15, 0.0, 1.0);
	vec3 lit = LIGHT_COLOR * ATTENUATION * sun;
	DIFFUSE_LIGHT += lit * facing / PI;
	float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) / 25.0;
	SPECULAR_LIGHT += lit * glint * facing * 0.1 * SPECULAR_AMOUNT;
}
