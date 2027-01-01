shader_type spatial;
render_mode cull_disabled;
// Houses, fences, hedges and everything else Mason builds. COLOR.a says what it is made of:
// 1 = plaster or paint, 0.75 = sheet metal, 0.5 = leaves, 0.25 = brick.
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/tiling.gdshaderinc"


varying vec3 spot;
varying vec3 side;
varying vec3 world;
varying float leaf;

void vertex() {
	// Measured on the model, so the pattern stays put on things that move.
	spot = VERTEX;
	side = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 facing = abs(side);
	bool flat_top = facing.y > 0.7;
	vec3 along = flat_top || facing.z > facing.x ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 down = flat_top ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	vec2 uv = vec2(dot(spot, along), dot(spot, down)) * TILES_PER_METRE;
	leaf = COLOR.a > 0.4 && COLOR.a < 0.6 ? 1.0 : 0.0;
	bool brick = COLOR.a < 0.4;
	uv *= leaf > 0.5 ? 1.7 : 1.0;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	// Plain paint and metal need neither picture.
	vec4 top = vec4(0.5);
	vec4 bump = vec4(0.5, 0.5, 0.85, 1.0);
	if (brick) {
		shuffle_bricks(uv, dx, dy, top, bump);
	} else if (leaf > 0.5) {
		top = textureGrad(surface, vec3(uv, 0.0), dx, dy);
		bump = textureGrad(relief, vec3(uv, 0.0), dx, dy);
	}
	float broad = texture(noise_map, uv * 0.3).r;
	vec3 paint = COLOR.rgb;
	vec2 tilt = vec2(0.0);
	float gloss = 0.85;
	float cracks = 1.0;
	if (leaf > 0.5) {
		paint *= top.rgb * 1.5 + 0.2;
		tilt = (bump.rg * 2.0 - 1.0) * 0.9;
		gloss = 0.75;
		cracks = bump.a;
	} else if (brick) {
		paint *= top.rgb * 2.0;
		tilt = bump.rg * 2.0 - 1.0;
		gloss = bump.b;
		cracks = bump.a;
	} else {
		paint *= 0.82 + 0.36 * broad;
		gloss = COLOR.a < 0.9 ? 0.38 + 0.3 * broad : 0.85;
	}
	vec3 turned = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(turned + along * tilt.x + down * tilt.y, 0.0)).xyz);
	// Dirt and darkness gather where a wall meets the ground.
	float low = smoothstep(0.0, 0.7, world.y);
	ALBEDO = paint * mix(vec3(0.62, 0.54, 0.5), vec3(1.0), low);
	ROUGHNESS = gloss;
	SPECULAR = 0.4;
	AO = cracks * mix(0.55, 1.0, low);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = paint * LAMP * read_ground(world.xz).a * 0.5 * (1.0 - smoothstep(0.5, 3.0, world.y));
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
	// A roof or a tree between the camera and the hero opens up around the hero, with a dotted edge.
	// The camera always stands 17 m above the hero and 10.5 m to the south.
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 hero = eye - vec3(0.0, 16.0, 10.5);
	if (world.y > 0.3 && world.z > hero.z + 0.2 && eye.y > 12.0) {
		vec3 ray = normalize(world - eye);
		float off = length(cross(hero - eye, ray));
		float dots = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))));
		if (off < 1.1 + dots * 0.9) {
			discard;
		}
	}
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += lit * clamp(facing, 0.0, 1.0);
	// Subsurface scattering, the cheap way: sun from behind comes through a leaf, warmer and greener.
	float through = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.4)), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += lit * leaf * vec3(0.85, 1.0, 0.25) * (through * 1.1 + 0.25 * clamp(0.5 - facing, 0.0, 1.0));
	float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) / 25.0;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * glint * clamp(facing, 0.0, 1.0) * 0.05 * SPECULAR_AMOUNT;
}
