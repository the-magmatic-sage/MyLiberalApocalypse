shader_type spatial;
// A hero's own hat in the colour of the work clothes: the painted light and dark stay, the colour goes.

uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform float shade = 0.2;

void fragment() {
	float light = dot(texture(colour_map, UV).rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = dye * clamp(light / shade * 0.55, 0.0, 1.0);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = 0.8;
}
