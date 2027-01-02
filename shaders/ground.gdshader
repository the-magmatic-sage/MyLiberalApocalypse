shader_type spatial;
// The ground: lawn, dirt, road, slabs and bricks in one mesh, one draw call.
// UV2.x picks the surface: 0 lawn, 1 dirt, 2 asphalt, 3 slabs, 4 bricks, 5 road paint. COLOR tints it.
// 6 looks the surface up in the plan, a blurred picture of the place from above, and builds the kerbs,
// the edging stones and the worn grass along its outlines. So every outline is a curve at any distance.
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/tiling.gdshaderinc"
#include "res://shaders/ground_light.gdshaderinc"

const vec3 DIRT = vec3(0.29, 0.2, 0.125);
const vec3 STONE = vec3(0.6, 0.57, 0.52);
// Metres from fully outside to fully inside in the blurred plan.
const float SPREAD = 2.5;
const float KERB = 0.22;
const float EDGING = 0.17;

uniform vec2 pond;
uniform float pond_radius = 0.0;
// R = road, G = slabs, B = bricks, A = bare soil. The outline is at one half.
uniform sampler2D plan : filter_linear, repeat_disable;
// RGB = colour of the grass, A = shade of the slabs.
uniform sampler2D lawn : source_color, filter_linear, repeat_disable;
uniform vec3 road : source_color = vec3(0.25, 0.25, 0.28);
uniform vec3 slabs : source_color = vec3(0.8, 0.75, 0.62);
uniform vec3 bricks : source_color = vec3(0.7, 0.5, 0.4);
uniform float wet = 0.0;
uniform float stripe = 0.0;

varying vec3 world;
varying flat float kind;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = UV2.x;
}

void fragment() {
	vec2 uv = world.xz * TILES_PER_METRE;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec4 map = read_ground(world.xz);
	float broad = texture(noise_map, world.xz * 0.019).r;
	float patchy = texture(noise_map, world.xz * 0.083 + 0.37).r;
	float layer = kind > 4.5 ? 2.0 : floor(kind + 0.5);
	vec3 tint = COLOR.rgb;
	// Metres to the nearest outline, and how worn the lawn is next to one.
	float edge = 1.0;
	float trodden = map.b;
	float soil = 0.0;
	float stone = 0.0;
	vec2 lean = vec2(0.0);

	if (kind > 5.5) {
		vec2 spot = world.xz * ground_scale + 0.5;
		vec4 inside = (texture(plan, spot) - 0.5) * SPREAD;
		vec4 grass = texture(lawn, spot);
		// Grass and dirt creep over the stones, so those outlines wobble. The road's does not.
		inside.yzw += (texture(noise_map, world.xz * 0.16).a - 0.5) * 0.1;
		edge = abs(inside.x);
		if (inside.x > 0.0) {
			layer = 2.0;
			tint = road;
		} else if (inside.x > -KERB) {
			stone = 1.0;
			edge = min(edge, inside.x + KERB);
		} else if (inside.y > 0.0) {
			layer = 3.0;
			tint = slabs * grass.a;
			edge = min(-inside.x - KERB, inside.y);
		} else if (inside.z > 0.0) {
			layer = 4.0;
			tint = bricks;
			stone = step(inside.z, EDGING);
			edge = min(-inside.y, min(inside.z, abs(inside.z - EDGING)));
		} else {
			layer = 0.0;
			tint = grass.rgb;
			float near = max(max(inside.x + KERB, inside.y), inside.z);
			edge = -near;
			trodden = max(trodden, smoothstep(-0.9, 0.0, near) * 0.62);
			soil = smoothstep(-0.1, 0.1, inside.w);
		}
		if (stone > 0.5) {
			// A row of cut stones along the outline, a little rounded where it faces down.
			layer = 2.0;
			vec2 step_out = vec2(0.3 * ground_scale, 0.0);
			vec4 side = inside.x > -KERB ? vec4(1.0, 0.0, 0.0, 0.0) : vec4(0.0, 0.0, -1.0, 0.0);
			float here = dot(texture(plan, spot), side);
			vec2 way = vec2(dot(texture(plan, spot + step_out.xy), side), dot(texture(plan, spot + step_out.yx), side)) - here;
			way /= max(length(way), 0.0001);
			float along = dot(world.xz, vec2(-way.y, way.x));
			edge = min(edge, abs(fract(along * 1.1) - 0.5) / 1.1 + 0.012);
			tint = STONE * (0.85 + 0.3 * chance(vec2(floor(along * 1.1 + 0.5), 3.0)).x);
			lean = way * smoothstep(0.13, 0.0, side.x > 0.5 ? -inside.x : inside.z) * 0.9;
		}
	}

	vec4 top;
	vec4 rough;
	if (layer < 2.5) {
		scatter(uv, layer, dx, dy, top, rough);
	} else if (layer < 3.5) {
		turn_slabs(uv, dx, dy, top, rough);
	} else {
		shuffle_bricks(uv, dx, dy, top, rough);
	}
	if (kind > 4.5 && kind < 5.5) {
		// Old road paint: it has come off where the stones stick out.
		tint = mix(road, tint, smoothstep(0.75, 0.55, top.a * 0.6 + patchy * 0.5));
	}
	vec3 paint = tint * top.rgb * 2.0;
	float flatten = 1.0;
	float gloss = rough.b;
	vec3 shine = vec3(0.0);

	if (layer < 0.5) {
		// Dry grass in the open, and bare dirt where people cut the corner.
		paint *= mix(vec3(0.98, 0.86, 0.62), vec3(0.66, 0.84, 0.72), smoothstep(0.3, 0.7, broad));
		if (stripe > 0.0) {
			// Mown up and down, and never quite straight.
			float row = sin((world.x + (broad - 0.5) * 5.0) * PI / stripe);
			paint *= 1.0 + 0.09 * smoothstep(-0.25, 0.25, row) - 0.045;
		}
		float worn = smoothstep(0.66, 0.86, patchy * 0.75 + trodden * 0.62 + (0.5 - top.a) * 0.35);
		worn = max(worn * 0.85, soil);
		if (worn > 0.0) {
			vec4 dirt = textureGrad(surface, vec3(uv * 0.8, 1.0), dx * 0.8, dy * 0.8);
			paint = mix(paint, DIRT * mix(1.0, 0.5, soil) * dirt.rgb * 2.2, worn);
			rough = mix(rough, textureGrad(relief, vec3(uv * 0.8, 1.0), dx * 0.8, dy * 0.8), worn);
			gloss = rough.b;
		}
	} else if (layer < 1.5) {
		paint *= 0.72 + 0.56 * broad;
	} else {
		// Stains and dust, and sand drifting in from the edges.
		paint *= 0.8 + 0.4 * patchy;
		float sand = broad * 0.6 + patchy * 0.4 + map.b * 0.2 + 0.16 * smoothstep(0.7, 0.0, edge);
		paint = mix(paint, DIRT * 1.3 * top.rgb * 2.0, 0.32 * smoothstep(0.58, 0.85, sand));
		if (wet > 0.0 && stone < 0.5 && kind > 5.5) {
			// Puddles fill the low spots between the stones first, and mirror the sky and the lamps.
			float low = texture(noise_map, world.xz * 0.075 + 0.61).r * 0.75 + broad * 0.25 + (0.5 - top.a) * 0.07;
			float shore = 0.79 - 0.15 * wet;
			float damp = smoothstep(shore - 0.07, shore, low);
			float water = smoothstep(shore - 0.005, shore + 0.01, low);
			paint *= 1.0 - 0.35 * damp - 0.2 * water;
			gloss = mix(gloss, 0.3, damp);
			flatten = 1.0 - 0.92 * water;
			float cloud = texture(noise_map, world.xz * 0.11 + TIME * 0.006).g;
			cloud = smoothstep(0.3, 0.75, cloud + (rough.r - 0.5) * 0.1);
			shine = water * (mix(vec3(0.1, 0.08, 0.1), vec3(0.5, 0.36, 0.28), cloud * cloud) * sky_tint * (1.0 - map.r * 0.7) + LAMP * map.a * 0.6);
		}
	}
	// The dark gap between two surfaces. It also hides the hard step from one to the other.
	float gap = smoothstep(0.0, 0.04, edge);
	paint *= 0.45 + 0.55 * gap;

	if (pond_radius > 0.0) {
		// Splashed ground around the fountain.
		float splash = smoothstep(2.6, 0.2, distance(world.xz, pond) - pond_radius + (patchy - 0.5) * 2.5);
		paint *= mix(1.0, 0.55, splash);
		gloss = mix(gloss, 0.22, splash * 0.9);
	}

	vec3 bump = vec3(rough.r * 2.0 - 1.0, 0.0, rough.g * 2.0 - 1.0) * flatten;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(up + bump * 1.1 + vec3(lean.x, 0.0, lean.y), 0.0)).xyz);
	ALBEDO = paint;
	ROUGHNESS = gloss;
	SPECULAR = 0.4;
	AO = rough.a * (1.0 - map.g * 0.75);
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = paint * LAMP * map.a * 1.7 + shine;
	sun = 1.0 - map.r;
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}
