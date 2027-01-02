shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Draws the whole crowd in one call. Movement comes from a picture of every point in every frame,
// made by tools/sculpt/make_crowd.py. Each zombie's seed picks its clothes, hair, hat and sign.
// INSTANCE_CUSTOM: x = hit flash + 2 x the arms it has lost, y = place in the clip (0 to 1), z = clip + 4 x the frame it came
// from, w = seed (0 to 1). COLOR: xy = lean in world space, z = how much of the old frame still
// shows, w = length of a step. A fallen body has z = -1 - its row in `falls`, and y = its frame.
// Its COLOR says which parts are missing (x) and which were torn off (y), as bits.
// CUSTOM0: the two parts of the body a point belongs to, and the share of the second.
#include "res://shaders/air.gdshaderinc"
uniform sampler2D positions : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_nearest, repeat_disable;
uniform sampler2D colour_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D slogans : source_color, filter_linear_mipmap, repeat_disable;
// First frame and frame count for idle, walk, run and attack.
uniform vec2 clips[4];
uniform vec3 shirts[8] : source_color;
uniform vec3 trousers[4] : source_color;
uniform vec3 hairs[6] : source_color;
// White for zombies, whose skin colour is in the picture. Citizens get human tones.
uniform vec3 skins[4] : source_color;
uniform vec3 eye_glow : source_color = vec3(0.4, 1.0, 1.0);
uniform float sign_share = 0.12;
uniform float women_share = 0.5;
// 1 for zombies: each one hunches, sways and holds its arms and head in its own way.
uniform float wreck = 1.0;
// Where the hero stands. Signs closer than sign_gap metres are lowered, so they never cover the fight.
uniform vec3 hero;
uniform float sign_gap = 4.5;
// The women's frames follow the men's in both pictures.
uniform int body_frames = 76;

// Where each part of each fallen body has gone: three texels per part, one row per body.
uniform sampler2D falls : filter_nearest, repeat_disable;

// The inside of a zombie, where something was torn off.
uniform vec3 flesh : source_color = vec3(0.3, 0.02, 0.04);

// Heights of the joints that the arms and the head hang from, in metres.
const float NECK = 1.6;
const float SHOULDER = 1.54;
const int SHIRT = 1;
const int TROUSERS = 2;
const int FIRST_HEAD = 4;
const int SIGN = 8;
const int STICK = 9;
const int EYES = 10;
const int LONG_HAIR = 11;
const int MENS_HEADS[4] = { 4, 5, 7, 4 };
const int WOMENS_HEADS[4] = { 6, 11, 11, 5 };
const vec2 BOARD = vec2(0.62, 0.5);

varying float flash;
varying flat vec3 dye;
varying flat vec3 stripe;
varying flat float board;
varying flat float glow;
varying float height;
// Above 0 on a part that is missing. The piece of the body a point belongs to. How near a wound it is.
varying float gone;
varying float piece;
varying float raw;
varying flat float torn;
varying float open;

float pick(float seed, float salt) {
	return fract(sin(seed * 91.7 + salt * 37.3) * 4375.85);
}

vec4 baked(sampler2D picture, int point, float row) {
	return texelFetch(picture, ivec2(point, int(row + 0.5)), 0);
}

mat4 fall_of(float part, int body) {
	int x = int(part + 0.5) * 3;
	return transpose(mat4(texelFetch(falls, ivec2(x, body), 0), texelFetch(falls, ivec2(x + 1, body), 0),
		texelFetch(falls, ivec2(x + 2, body), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}

int above(int part) {
	return (part == 4 || part == 6 || part == 8 || part == 10) ? part - 1 : 0;
}

bool has(int bits, int part) {
	return ((bits >> part) & 1) == 1;
}

// The torn part that carries this part, or 0 for what is left of the body.
int piece_of(int part, int cuts) {
	if (part < 2) {
		return 0;
	}
	return has(cuts, part) ? part : (has(cuts, above(part)) ? above(part) : 0);
}

// Whether a wound opens this part, so that its inside can be seen.
bool is_open(int part, int cuts) {
	if (part == 0) {
		return has(cuts, 7) || has(cuts, 9);
	}
	if (part == 1) {
		return has(cuts, 2) || has(cuts, 3) || has(cuts, 5);
	}
	return has(cuts, part) || (above(part) > 0 ? has(cuts, above(part)) : part > 2 && has(cuts, part + 1));
}

// Turns a point about a line across the body.
void tip(inout vec3 point, inout vec3 normal, vec3 centre, float angle, int axis) {
	float c = cos(angle);
	float s = sin(angle);
	mat3 turn = axis == 0 ? mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c))
		: mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
	point = turn * (point - centre) + centre;
	normal = turn * normal;
}

// How much of a point belongs to the parts from first to last.
float share_of(int first, int last, int part_a, int part_b, float share) {
	return (part_a >= first && part_a <= last ? 1.0 - share : 0.0) + (part_b >= first && part_b <= last ? share : 0.0);
}

// How one zombie holds itself: lean to the side and forwards, how far the arms are raised, and how
// far ahead the shoulders are in this clip. Bent backs, a lurch with the steps, a lunge with the blow.
vec4 bearing(int move, float place, float seed) {
	float hunch = pick(seed, 15.0) * 0.26 - 0.04;
	float sway = sin(place * TAU);
	if (move == 3) {
		float back = smoothstep(0.0, 0.2, place) * smoothstep(0.35, 0.2, place);
		float lunge = smoothstep(0.25, 0.5, place) * smoothstep(0.9, 0.55, place);
		return vec4(0.0, hunch + 0.26 * lunge - 0.14 * back, 0.0, 0.1);
	}
	if (move == 0) {
		return vec4(0.05 * sway, hunch, pick(seed, 13.0) * 0.5, -0.05);
	}
	return vec4((0.03 + 0.12 * pick(seed, 16.0)) * sway, hunch, pick(seed, 13.0) * 1.3 - 1.05, move == 1 ? 0.15 : 0.3);
}

void vertex() {
	float seed = INSTANCE_CUSTOM.w;
	int kind = int(UV2.x + 0.5);
	bool woman = pick(seed, 10.0) < women_share;
	float shape = woman ? float(body_frames) : 0.0;
	bool down = INSTANCE_CUSTOM.z < -0.5;
	int code = down ? 0 : int(INSTANCE_CUSTOM.z + 0.5);
	vec2 clip = down ? vec2(INSTANCE_CUSTOM.y, 1.0) : clips[code % 4];
	clip.x += shape;
	float frame = down ? 0.0 : fract(INSTANCE_CUSTOM.y) * clip.y;
	float now = floor(frame);
	float next = mod(now + 1.0, clip.y);
	VERTEX = mix(baked(positions, VERTEX_ID, clip.x + now).xyz, baked(positions, VERTEX_ID, clip.x + next).xyz, frame - now);
	NORMAL = normalize(baked(normals, VERTEX_ID, clip.x + now).xyz * 2.0 - 1.0);
	int missing = down ? int(COLOR.x + 0.5) : int(floor(INSTANCE_CUSTOM.x * 0.5)) << 3;
	int cuts = down ? int(COLOR.y + 0.5) : missing;
	int part_a = int(CUSTOM0.x + 0.5);
	int part_b = int(CUSTOM0.y + 0.5);
	int mine = CUSTOM0.z > 0.5 ? part_b : part_a;
	bool split = false;
	torn = 0.0;
	open = 0.0;
	raw = 0.0;
	gone = 0.0;
	piece = 0.0;
	if (cuts + missing > 0) {
		int all = cuts | missing;
		split = piece_of(part_a, all) != piece_of(part_b, all);
		raw = split ? min(1.0, 3.0 * min(CUSTOM0.z, 1.0 - CUSTOM0.z)) : 0.0;
		gone = has(missing, mine) ? 1.0 : 0.0;
		piece = float(piece_of(mine, all));
		open = is_open(mine, all) ? 1.0 : 0.0;
		torn = 1.0;
	}
	if (down) {
		int body = int(-INSTANCE_CUSTOM.z - 0.5);
		// Across a wound the two sides let go of each other.
		float share = split ? step(0.5, CUSTOM0.z) : CUSTOM0.z;
		mat4 move = fall_of(CUSTOM0.x, body) * (1.0 - share) + fall_of(CUSTOM0.y, body) * share;
		VERTEX = (move * vec4(VERTEX, 1.0)).xyz;
		NORMAL = normalize(mat3(move) * NORMAL);
	} else {
		// Stride warping: the legs reach further or less far, in step with the speed.
		VERTEX.z *= mix(1.0, COLOR.w, smoothstep(1.0, 0.45, VERTEX.y));
		if (COLOR.z > 0.0) {
			// The pose it was in fades out, so a change of move never snaps.
			float old = COLOR.z * COLOR.z * (3.0 - 2.0 * COLOR.z);
			VERTEX = mix(VERTEX, baked(positions, VERTEX_ID, float(code / 4) + shape).xyz, old);
		}
		vec4 hold = vec4(0.0);
		if (wreck > 0.0) {
			hold = bearing(code % 4, fract(INSTANCE_CUSTOM.y), seed);
			if (COLOR.z > 0.0) {
				int was = code / 4;
				int move = 0;
				for (int k = 1; k < 4; k++) {
					move = was >= int(clips[k].x) ? k : move;
				}
				hold = mix(hold, bearing(move, (float(was) - clips[move].x) / clips[move].y, seed), COLOR.z * COLOR.z * (3.0 - 2.0 * COLOR.z));
			}
			float in_head = share_of(2, 2, part_a, part_b, CUSTOM0.z);
			float in_arms = share_of(3, 6, part_a, part_b, CUSTOM0.z);
			if (in_head > 0.0) {
				tip(VERTEX, NORMAL, vec3(0.0, NECK, 0.0), (pick(seed, 12.0) - 0.5) * 0.9 * in_head, 2);
			} else if (in_arms > 0.0 && pick(seed, 8.0) > sign_share) {
				// Sign carriers keep their arms, or the sign would leave the hand.
				tip(VERTEX, NORMAL, vec3(0.0, SHOULDER, hold.w), -hold.z * (VERTEX.x > 0.0 ? 1.0 : 1.0 - pick(seed, 14.0)) * in_arms, 0);
			}
		}
		// Lean and flinch: nothing at the feet, most at the head, like a reed.
		vec2 lean = vec2(dot(MODEL_MATRIX[0].xz, COLOR.xy), dot(MODEL_MATRIX[2].xz, COLOR.xy));
		// A lunge on top of a hit must not fold the body like a plank.
		lean += hold.xy;
		lean *= min(1.0, 0.55 / max(length(lean), 0.01));
		float high = max(VERTEX.y, 0.0);
		float curve = high * high * 0.5;
		VERTEX.xz += lean * curve;
		VERTEX.y -= dot(lean, lean) * curve * 0.45;
		NORMAL = normalize(NORMAL + vec3(0.0, -dot(lean, NORMAL.xz), 0.0) * high);
	}

	flash = down ? 0.0 : INSTANCE_CUSTOM.x - 2.0 * floor(INSTANCE_CUSTOM.x * 0.5);
	height = UV2.y;
	board = 0.0;
	glow = kind == EYES ? 1.0 : 0.0;
	dye = vec3(1.0);
	stripe = vec3(0.0);
	int choice = int(pick(seed, 1.0) * 4.0);
	int head = woman ? WOMENS_HEADS[choice] : MENS_HEADS[choice];
	if (kind == 0) {
		dye = skins[int(pick(seed, 11.0) * 4.0)];
	} else if (kind == SHIRT) {
		dye = shirts[int(pick(seed, 2.0) * 8.0)];
		if (pick(seed, 3.0) > 0.6) {
			stripe = shirts[int(pick(seed, 4.0) * 8.0)];
		}
	} else if (kind == TROUSERS) {
		dye = trousers[int(pick(seed, 5.0) * 4.0)];
	} else if (kind == 4 || kind == 6 || kind == LONG_HAIR) {
		dye = hairs[int(pick(seed, 6.0) * 6.0)];
	} else if (kind == 5 || kind == 7) {
		dye = shirts[int(pick(seed, 7.0) * 8.0)];
	}
	bool hidden = ((kind >= FIRST_HEAD && kind < SIGN) || kind == LONG_HAIR) && kind != head;
	if (kind == SIGN || kind == STICK) {
		hidden = down || pick(seed, 8.0) > sign_share || distance(MODEL_MATRIX[3].xz, hero.xz) < sign_gap;
		dye = vec3(0.55, 0.38, 0.22);
	}
	if (kind == SIGN && !hidden) {
		// The board faces the camera, so its joke can be read from any side.
		board = 1.0 + floor(pick(seed, 9.0) * 8.0);
		float grow = length(MODEL_MATRIX[1].xyz);
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.75));
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		world += right * (UV.x - 0.5) * 2.0 * BOARD.x * grow + up * (0.5 - UV.y) * 2.0 * BOARD.y * grow;
		world += INV_VIEW_MATRIX[2].xyz * 0.12;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
		float slot = board - 1.0;
		UV = (vec2(mod(slot, 4.0), floor(slot / 4.0)) + clamp(UV, 0.01, 0.99)) / vec2(4.0, 2.0);
	}
	if (hidden) {
		VERTEX = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	// A triangle with its corners on two pieces would stretch between them.
	if (torn > 0.5 && board < 0.5 && (gone > 0.001 || fwidth(piece) > 0.001)) {
		discard;
	}
	vec3 paint = texture(colour_map, UV).rgb;
	vec3 colour = dye;
	if (stripe != vec3(0.0) && fract(height * 7.0) > 0.5) {
		colour = stripe;
	}
	paint *= colour;
	if (board > 0.5) {
		paint = texture(slogans, UV).rgb;
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
	if (torn > 0.5 && board < 0.5) {
		paint = mix(paint, flesh, FRONT_FACING ? smoothstep(0.15, 0.5, raw) : step(0.5, open));
	}
	// Darker in the shade of a house or a tree.
	float shade = read_ground((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz).r;
	// A dark edge all round and a warm one on top, so that each body stands out from the crowd behind it.
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float solid = board > 0.5 ? 0.0 : 1.0 - glow;
	float rim = pow(1.0 - facing, 3.0) * smoothstep(0.1, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * solid;
	paint *= mix(1.0, smoothstep(0.02, 0.42, facing) * 0.62 + 0.38, solid * (1.0 - rim));
	ALBEDO = mix(paint * (1.0 - 0.45 * shade), vec3(1.0), flash);
	// Subsurface scattering, the cheap way: low sun comes through thin limbs, redder than it went in.
	BACKLIGHT = paint * vec3(0.5, 0.2, 0.14) * (1.0 - shade);
	EMISSION = vec3(flash * 0.6) + (board > 0.5 ? paint * 0.25 : vec3(0.0)) + eye_glow * glow * 1.5 + paint * vec3(1.0, 0.85, 0.65) * rim * 0.8 * (1.0 - shade);
}
