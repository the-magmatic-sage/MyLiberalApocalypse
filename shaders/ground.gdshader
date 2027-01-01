shader_type spatial;
// The ground: lawn, dirt, road, slabs and bricks in one mesh, one draw call.
// UV2.x picks the surface: 0 lawn, 1 dirt, 2 asphalt, 3 slabs, 4 bricks, 5 road paint. COLOR tints it.
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/tiling.gdshaderinc"

// The road colour in scripts/level/level.gd, as linear light.
const vec3 ROAD = vec3(0.05, 0.051, 0.067);
const vec3 DIRT = vec3(0.27, 0.16, 0.09);
uniform vec2 pond;
uniform float pond_radius = 0.0;

varying vec3 world;
varying flat float kind;
varying float sun;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = UV2.x;
}

void fragment() {
	vec2 uv = world.xz * TILES_PER_METRE;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float layer = kind > 4.5 ? 2.0 : floor(kind + 0.5);
	vec4 map = read_ground(world.xz);
	float broad = texture(noise_map, world.xz * 0.019).r;
	float patchy = texture(noise_map, world.xz * 0.083 + 0.37).r;
	vec4 top;
	vec4 rough;
	if (layer < 2.5) {
		scatter(uv, layer, dx, dy, top, rough);
	} else if (layer < 3.5) {
		turn_slabs(uv, dx, dy, top, rough);
	} else {
		shuffle_bricks(uv, dx, dy, top, rough);
	}
	vec3 tint = COLOR.rgb;
	if (kind > 4.5) {
		// Old road paint: it has come off where the stones stick out.
		tint = mix(ROAD, tint, smoothstep(0.75, 0.55, top.a * 0.6 + patchy * 0.5));
	}
	vec3 paint = tint * top.rgb * 2.0;

	if (layer < 0.5) {
		// Dry grass in the open, and bare dirt where people cut the corner.
		paint *= mix(vec3(0.98, 0.86, 0.62), vec3(0.66, 0.84, 0.72), smoothstep(0.3, 0.7, broad));
		float worn = smoothstep(0.66, 0.86, patchy * 0.75 + map.b * 0.62 + (0.5 - top.a) * 0.35);
		if (worn > 0.0) {
			vec4 dirt = textureGrad(surface, vec3(uv * 0.8, 1.0), dx * 0.8, dy * 0.8);
			paint = mix(paint, DIRT * dirt.rgb * 2.2, worn);
			rough = mix(rough, textureGrad(relief, vec3(uv * 0.8, 1.0), dx * 0.8, dy * 0.8), worn);
		}
	} else if (layer < 1.5) {
		paint *= 0.72 + 0.56 * broad;
	} else {
		// Stains and dust, and sand drifting in from the edges.
		paint *= 0.8 + 0.4 * patchy;
		paint = mix(paint, DIRT * 1.3 * top.rgb * 2.0, 0.32 * smoothstep(0.58, 0.85, broad * 0.6 + patchy * 0.4 + map.b * 0.2));
	}

	float gloss = rough.b;
	if (pond_radius > 0.0) {
		// Splashed ground around the fountain.
		float wet = smoothstep(2.6, 0.2, distance(world.xz, pond) - pond_radius + (patchy - 0.5) * 2.5);
		paint *= mix(1.0, 0.55, wet);
		gloss = mix(gloss, 0.22, wet * 0.9);
	}

	vec3 bump = vec3(rough.r * 2.0 - 1.0, 0.0, rough.g * 2.0 - 1.0);
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(up + bump * 1.1, 0.0)).xyz);
	ALBEDO = paint;
	ROUGHNESS = gloss;
	SPECULAR = 0.4;
	AO = rough.a * (1.0 - map.g * 0.75);
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = paint * LAMP * map.a * 1.7;
	sun = 1.0 - map.r;
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 lit = LIGHT_COLOR * ATTENUATION * sun;
	DIFFUSE_LIGHT += lit * facing / PI;
	float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) / 25.0;
	SPECULAR_LIGHT += lit * glint * facing * 0.05 * SPECULAR_AMOUNT;
}
