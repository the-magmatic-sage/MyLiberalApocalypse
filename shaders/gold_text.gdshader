shader_type canvas_item;
// Big letters in polished gold: bright at the top, a dark line in the middle, warm below.

uniform float top = 0.0;
uniform float bottom = 100.0;

varying float down;

void vertex() {
	down = (VERTEX.y - top) / (bottom - top);
}

void fragment() {
	vec3 gold = mix(vec3(1.0, 0.97, 0.78), vec3(1.0, 0.78, 0.25), smoothstep(0.1, 0.5, down));
	gold = mix(gold, vec3(0.86, 0.48, 0.08), smoothstep(0.5, 0.56, down));
	gold = mix(gold, vec3(1.0, 0.84, 0.4), smoothstep(0.56, 0.95, down));
	COLOR.rgb = gold;
}
