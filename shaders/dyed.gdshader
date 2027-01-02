shader_type spatial;
// Hats, skirts, hoods, ties and hair in the colours of the locker: the painted light and dark stay, the colour goes.

uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
// Alpha 0: not dyed.
uniform vec4 dye_main : source_color = vec4(0.0);
uniform vec4 dye_second : source_color = vec4(0.0);
uniform vec4 dye_hair : source_color = vec4(0.0);
uniform vec3 dye_shades = vec3(0.2);
// UV2.x says which colour a point takes: 0 none, 1 main, 2 second, 3 hair. Written by tools/characters/game.py.
// Older models do not have it, and are dyed whole with dye_main.
uniform bool by_slot = false;

void fragment() {
	vec3 colour = texture(colour_map, UV).rgb;
	int slot = by_slot ? int(UV2.x) : 1;
	vec4 dye = slot == 1 ? dye_main : slot == 2 ? dye_second : slot == 3 ? dye_hair : vec4(0.0);
	float shade = slot == 2 ? dye_shades.y : slot == 3 ? dye_shades.z : dye_shades.x;
	ALBEDO = mix(colour, dye.rgb * clamp(dot(colour, vec3(0.2126, 0.7152, 0.0722)) / shade * 0.55, 0.0, 1.0), dye.a);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = 0.8;
}
