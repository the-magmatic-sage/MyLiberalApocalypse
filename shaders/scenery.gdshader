shader_type spatial;
render_mode cull_disabled;
// Houses, fences, hedges and everything else Mason builds. COLOR.a says what it is made of, in steps of 0.05:
// the names are in scripts/level/mason.gd. The pictures come from tools/textures/make_walls.py.
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/tiling.gdshaderinc"

// For every material: its layer in the pictures (-1 = plain), how many metres one picture covers,
// how strong its relief is, and how much its edges wear.
const vec4 MATERIALS[21] = {
	vec4(-1.0, 2.0, 0.0, 0.0), vec4(-1.0, 2.0, 0.0, 0.0), vec4(-1.0, 2.0, 0.0, 0.0), vec4(-1.0, 2.0, 0.0, 0.0),
	vec4(-1.0, 2.0, 0.0, 0.0),
	vec4(0.0, 1.9, 1.0, 0.25),  // 5 brick
	vec4(-1.0, 2.0, 0.0, 0.0), vec4(-1.0, 2.0, 0.0, 0.0), vec4(-1.0, 2.0, 0.0, 0.0),
	vec4(3.0, 1.4, 1.0, 0.8),  // 9 bare wood
	vec4(9.0, 1.5, 1.0, 0.0),  // 10 leaves
	vec4(8.0, 1.5, 1.2, 0.0),  // 11 bark
	vec4(7.0, 2.2, 0.6, 0.0),  // 12 cloth
	vec4(-1.0, 1.0, 0.0, 0.0), vec4(-1.0, 1.0, 0.0, 0.0),  // 13 dark glass, 14 glass of a lit room
	vec4(6.0, 2.6, 1.0, 0.9),  // 15 metal
	vec4(5.0, 2.6, 1.2, 0.0),  // 16 shingles
	vec4(4.0, 2.8, 1.0, 0.6),  // 17 stone and concrete
	vec4(2.0, 2.5, 1.3, 0.3),  // 18 painted boards
	vec4(1.0, 2.0, 1.0, 0.4),  // 19 plaster
	vec4(-1.0, 2.0, 0.0, 0.7)  // 20 paint
};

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

// A room behind a flat pane, found by following the eye's ray to the walls of a box. No triangles.
vec3 room(vec2 at, vec2 pane, vec3 ray, float luck) {
	vec2 wall = pane + vec2(0.5, 0.35);
	vec3 depth = vec3((wall - at * sign(ray.xy)) / (abs(ray.xy) + 0.0001), 1.5 / ray.z);
	float far = min(depth.x, min(depth.y, depth.z));
	vec3 hit = vec3(at, 0.0) + ray * far;
	vec3 paint = mix(vec3(0.9, 0.72, 0.5), vec3(0.72, 0.74, 0.62), luck);
	if (far == depth.y) {
		paint = ray.y > 0.0 ? mix(vec3(0.62, 0.45, 0.3), vec3(0.4, 0.45, 0.42), step(0.6, luck)) : vec3(0.85, 0.68, 0.45);
	} else if (far == depth.z) {
		// Something stands against the back wall: a shelf, a sofa or a door.
		vec2 thing = vec2((luck - 0.5) * pane.x, wall.y);
		vec2 size = vec2(0.35 + 0.3 * luck, 0.7 + 0.7 * fract(luck * 7.0));
		if (abs(hit.x - thing.x) < size.x && hit.y > thing.y - size.y) {
			paint *= 0.3 + 0.25 * step(0.5, fract(hit.y * 3.0));
		}
	}
	// One lamp near the back.
	vec3 lamp = vec3(-sign(luck - 0.5) * pane.x * 0.5, -0.1 * pane.y, 1.1);
	float near = length(hit - lamp);
	return paint * (0.25 + 1.0 / (0.6 + near * near * 1.6));
}

void fragment() {
	int kind = clamp(int(COLOR.a * 20.0 + 0.5), 0, 20);
	vec4 what = MATERIALS[kind];
	leaf = kind == 10 ? 1.0 : 0.0;
	bool glass = kind == 13 || kind == 14;
	vec3 sx = dFdx(spot);
	vec3 sy = dFdy(spot);
	// The flat face this pixel lies on, even where the light bends around a curve.
	vec3 face = normalize(side);
	if (UV2.x < 0.0) {
		face = normalize(cross(sx, sy));
		face *= dot(face, side) < 0.0 ? -1.0 : 1.0;
	}
	vec3 along = vec3(1.0, 0.0, 0.0);
	vec3 down = vec3(0.0, 0.0, 1.0);
	if (UV2.x < 0.0) {
		// Round things are seen along the nearest axis, or the picture would jump from facet to facet.
		along = abs(face.x) > max(abs(face.z), abs(face.y)) ? vec3(0.0, 0.0, 1.0) : along;
		down = abs(face.y) > max(abs(face.x), abs(face.z)) ? down : vec3(0.0, -1.0, 0.0);
	} else if (abs(face.y) < 0.95) {
		along = normalize(vec3(face.z, 0.0, -face.x));
		down = cross(along, face);
	}
	float shift = dot(spot, along);
	vec2 uv = vec2(shift, dot(spot, down)) / what.y;
	vec2 dx = vec2(dot(sx, along), dot(sx, down)) / what.y;
	vec2 dy = vec2(dot(sy, along), dot(sy, down)) / what.y;
	bool upright = kind == 9 && UV2.y > UV2.x;
	if (kind == 9) {
		// Every plank shows another piece of the picture, with the grain along it.
		uv += chance(floor(vec2(shift - UV.x, dot(spot, down) - UV.y) * 8.0 + 0.37));
		if (upright) {
			uv = uv.yx;
			dx = dx.yx;
			dy = dy.yx;
		}
	}
	vec4 top = vec4(0.5);
	vec4 bump = vec4(0.5, 0.5, 0.85, 1.0);
	if (what.x >= 0.0) {
		top = textureGrad(surface, vec3(uv, what.x), dx, dy);
		bump = textureGrad(relief, vec3(uv, what.x), dx, dy);
	}
	if (kind == 10) {
		// Ragged edges: gaps between the leaves open up where a bush turns away, and all around a patch of ivy.
		vec3 view = normalize(CAMERA_POSITION_WORLD - world);
		float thin = smoothstep(0.55, 0.05, abs(dot(view, normalize(side))));
		if (UV2.x > 0.0) {
			thin = smoothstep(0.35, 1.05, length(UV / UV2) + 0.9 * (texture(noise_map, spot.xy * 0.23 + spot.z).r - 0.5));
		}
		if (top.a < thin * 0.9) {
			discard;
		}
	}
	vec2 flat_spot = vec2(shift, dot(spot, down));
	float broad = texture(noise_map, flat_spot * 0.15).r;
	vec3 paint = COLOR.rgb * top.rgb * 2.0 * (0.8 + 0.4 * broad);
	vec2 tilt = (bump.rg * 2.0 - 1.0) * what.z;
	tilt = upright ? tilt.yx : tilt;
	float gloss = bump.b;
	float cracks = bump.a;
	if (kind == 15) {
		gloss = 0.3 + 0.35 * broad;
	}
	vec3 glow = vec3(0.0);
	// Rain leaves streaks on everything upright.
	if (abs(face.y) < 0.5 && leaf < 0.5 && !glass) {
		float streak = texture(noise_map, flat_spot * vec2(0.3, 0.03)).a;
		paint *= mix(1.0, 0.72 + 0.5 * streak, 0.45);
	}
	// Edges: the light bends around them and the paint wears off.
	if (what.w > 0.0 && UV2.x > 0.0) {
		float wide = min(0.05, min(UV2.x, UV2.y) * 0.45);
		vec2 near = 1.0 - clamp((UV2 - abs(UV)) / wide, 0.0, 1.0);
		tilt += sign(UV) * near * near * 0.9;
		float edge = max(near.x, near.y);
		float chip = smoothstep(0.35, 0.65, texture(noise_map, flat_spot * 0.9).a + edge * 0.25);
		paint = mix(paint, paint * 1.25 + 0.05, edge * chip * what.w);
	}
	if (glass) {
		vec3 wx = normalize((MODEL_MATRIX * vec4(along, 0.0)).xyz);
		vec3 wy = normalize((MODEL_MATRIX * vec4(down, 0.0)).xyz);
		vec3 wz = normalize((MODEL_MATRIX * vec4(face, 0.0)).xyz);
		vec3 view = normalize(world - CAMERA_POSITION_WORLD);
		vec3 ray = vec3(dot(view, wx), dot(view, wy), max(-dot(view, wz), 0.05));
		float luck = chance(floor(vec2(shift - UV.x, dot(spot, down) - UV.y) * vec2(1.7, 0.4) + vec2(0.31, 0.2))).x;
		float shine = pow(1.0 - ray.z, 3.0);
		vec3 sky = mix(vec3(0.05, 0.07, 0.1), vec3(0.34, 0.3, 0.32) * sky_tint, shine * (0.5 + broad));
		paint = COLOR.rgb * 0.15;
		if (kind == 14) {
			vec3 inside = room(UV, UV2, ray, luck);
			// Curtains, drawn back.
			float cloth = smoothstep(0.66, 0.7, abs(UV.x) / UV2.x + 0.05 * sin(UV.y * 3.0 + luck * 6.0));
			inside = mix(inside, vec3(0.8, 0.66, 0.5) * (0.62 + 0.2 * sin(UV.x * 55.0)), cloth * step(0.3, luck));
			glow = inside * mix(vec3(1.0), COLOR.rgb, 0.5) * 2.1 + sky * 0.25;
		} else {
			glow = sky * 0.5;
		}
		// Darker at the frame, where the putty is.
		vec2 rim = clamp((UV2 - abs(UV)) / 0.05, 0.0, 1.0);
		glow *= 0.45 + 0.55 * min(rim.x, rim.y);
		gloss = 0.12;
	}
	vec3 turned = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 way_x = (MODEL_MATRIX * vec4(along, 0.0)).xyz;
	vec3 way_y = (MODEL_MATRIX * vec4(down, 0.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(turned + way_x * tilt.x + way_y * tilt.y, 0.0)).xyz);
	// Dirt and darkness gather where a wall meets the ground.
	float low = smoothstep(0.0, 0.7, world.y);
	ALBEDO = paint * mix(vec3(0.62, 0.54, 0.5), vec3(1.0), low);
	ROUGHNESS = gloss;
	SPECULAR = 0.4;
	AO = cracks * mix(0.55, 1.0, low);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = glow + paint * LAMP * read_ground(world.xz).a * 0.5 * (1.0 - smoothstep(0.5, 3.0, world.y));
	FOG = mist_over(world, CAMERA_POSITION_WORLD);
	// A roof or a tree between the camera and the hero opens up around the hero, with a dotted edge.
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 hero = vec3(hero_at.x, 1.0, hero_at.y);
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
