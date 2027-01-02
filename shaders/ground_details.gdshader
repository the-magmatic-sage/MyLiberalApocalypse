shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Flat things on the ground: manholes, drains, tar, stains and leaves. One mesh, one draw call.
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/ground_light.gdshaderinc"

uniform sampler2D pictures : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 top = texture(pictures, UV);
	vec4 map = read_ground(world.xz);
	ALBEDO = top.rgb * COLOR.rgb;
	ALPHA = top.a * COLOR.a;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	AO = 1.0 - map.g * 0.75;
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = ALBEDO * LAMP * map.a * 1.7;
	sun = 1.0 - map.r;
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}
