// Hides the repeat of small ground pictures, so they can stay small. Each tile covers 2 x 2 metres.
// scatter() is stochastic tiling after Heitz and Neyret (2018) and Mikkelsen (2022), written for this game:
// the ground is cut into triangles, every corner shifts the picture by a random amount, and the three
// shifts blend by weight and height. Weak corners are skipped, so most pixels read one or two of the three.
// Bricks and slabs have joints that must line up, so they swap whole stones instead, at no extra cost.

uniform sampler2DArray surface : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray relief : filter_linear_mipmap, repeat_enable;

const float TILES_PER_METRE = 0.5;
// Triangles per tile. Fewer shows larger pieces of the picture and blends less often.
const float PIECES = 1.3;
const vec2 BRICKS = vec2(4.0, 8.0);

vec2 chance(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

void scatter(vec2 uv, float layer, vec2 dx, vec2 dy, out vec4 top, out vec4 rough) {
	vec2 skewed = mat2(vec2(1.0, 0.0), vec2(-0.57735027, 1.15470054)) * uv * PIECES;
	vec2 cell = floor(skewed);
	vec2 f = skewed - cell;
	float far = step(1.0, f.x + f.y);
	// The corner both triangles of a cell do not share, then the two they do.
	vec3 share = far > 0.5 ? vec3(f.x + f.y - 1.0, 1.0 - f.y, 1.0 - f.x) : vec3(1.0 - f.x - f.y, f.x, f.y);
	vec2 corner[3] = { cell + far, cell + vec2(1.0, 0.0), cell + vec2(0.0, 1.0) };
	share = share * share * share;
	share = max(share / (share.x + share.y + share.z) - 0.12, 0.0);
	top = vec4(0.0);
	rough = vec4(0.0);
	float total = 0.0;
	for (int i = 0; i < 3; i++) {
		if (share[i] > 0.0) {
			vec3 at = vec3(uv + chance(corner[i]), layer);
			vec4 one = textureGrad(surface, at, dx, dy);
			// The higher of two pieces wins, so blades and pebbles stay whole.
			float weight = share[i] * (0.05 + one.a * one.a);
			top += one * weight;
			rough += textureGrad(relief, at, dx, dy) * weight;
			total += weight;
		}
	}
	top /= total;
	rough /= total;
}

// Every slab is the same picture, mirrored and shaded differently.
void turn_slabs(vec2 uv, vec2 dx, vec2 dy, out vec4 top, out vec4 rough) {
	vec2 luck = chance(floor(uv));
	vec2 way = sign(luck - 0.5);
	vec3 at = vec3(uv * way, 3.0);
	top = textureGrad(surface, at, dx * way, dy * way);
	rough = textureGrad(relief, at, dx * way, dy * way);
	rough.rg = (rough.rg - 0.5) * way + 0.5;
	top.rgb *= 0.9 + 0.2 * fract(luck.x * 7.0 + luck.y * 13.0);
}

// Every brick shows a random one of the 32 in the picture, from a row with the same stagger.
void shuffle_bricks(vec2 uv, vec2 dx, vec2 dy, out vec4 top, out vec4 rough) {
	float row = floor(uv.y * BRICKS.y);
	float column = floor(uv.x * BRICKS.x + mod(row, 2.0) * 0.5);
	vec2 luck = chance(vec2(column, row));
	vec3 at = vec3(uv + vec2(floor(luck.x * 4.0) / 4.0, floor(luck.y * 4.0) / 4.0), 4.0);
	top = textureGrad(surface, at, dx, dy);
	rough = textureGrad(relief, at, dx, dy);
}
