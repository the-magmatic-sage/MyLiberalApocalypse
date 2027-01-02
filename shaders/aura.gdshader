shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// An aura: a glow on the floor (UV.y below 0) and licks of light that rise around the hero (UV.y from 0 to 1).

uniform vec3 inner : source_color = vec3(1.0);
uniform vec3 outer : source_color = vec3(1.0);
uniform float strength = 1.0;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	float light;
	if (UV.y < 0.0) {
		float r = -UV.y - 1.0;
		float rays = 0.6 + 0.4 * sin(UV.x * 6.28318 * 9.0 + TIME * 1.3) * sin(UV.x * 6.28318 * 5.0 - TIME * 0.8);
		light = smoothstep(1.0, 0.45, r) * smoothstep(0.1, 0.6, r) * rays * 0.55;
	} else {
		float lanes = 26.0;
		float lane = floor(UV.x * lanes);
		float luck = hash(lane + 1.0);
		float across = abs(fract(UV.x * lanes) - 0.5) * 2.0;
		float rise = fract(UV.y * 0.8 - TIME * (0.45 + luck * 0.55) + luck);
		float lick = smoothstep(0.0, 0.25, rise) * smoothstep(1.0, 0.35, rise);
		light = lick * smoothstep(1.0, 0.15, across) * step(0.35, luck) * pow(1.0 - UV.y, 1.4) * 0.7;
		light += pow(1.0 - UV.y, 5.0) * 0.28;
	}
	ALBEDO = mix(outer, inner, clamp(light * 1.3, 0.0, 1.0));
	ALPHA = clamp(light * strength, 0.0, 1.0);
}
