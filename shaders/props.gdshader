shader_type spatial;
// Everything from tools/props: one pair of pictures for the props, one for the vehicles. The vertex colour
// is the paint a car was given. The colour picture keeps how rough
// a spot is in its alpha; nothing there means the spot shines by itself (screens, lamps).
#include "res://shaders/air.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;

varying vec3 world;
varying float shines;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 look = texture(paint, UV);
	shines = 1.0 - smoothstep(0.02, 0.16, look.a);
	NORMAL_MAP = texture(bumps, UV).rgb;
	ALBEDO = look.rgb * COLOR.rgb * (1.0 - shines);
	ROUGHNESS = max(look.a, 0.2);
	SPECULAR = 0.4;
	EMISSION = look.rgb * (shines * 1.05 + LAMP * read_ground(world.xz).a * 0.5 * (1.0 - smoothstep(0.5, 3.0, world.y)) * (1.0 - shines));
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * facing;
	float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) / 25.0;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * glint * facing * 0.05 * SPECULAR_AMOUNT;
}
