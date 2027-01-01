shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Walks a sculpted zombie without a skeleton. The legs bend around fixed hip and knee points.
// INSTANCE_CUSTOM: x = hit flash, y = walk phase, z = stride from 0 (standing) to 1 (full).
uniform sampler2D colour_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec3 eye_glow : source_color = vec3(0.4, 1.0, 1.0);

const float HIP = 0.95;
const float KNEE = 0.52;
// Keep in step with Swarm.WALK_PER_METRE: a leg this long and a swing this wide set the stride.
const float SWING = 0.5;
const float BEND = 0.95;
// The sculpt stands mid-step, so each leg starts from its own lean.
const float LEFT_LEAN = 0.02;
const float RIGHT_LEAN = 0.17;

varying float flash;

vec2 turn(vec2 yz, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * yz.x + s * yz.y, c * yz.y - s * yz.x);
}

void vertex() {
	flash = INSTANCE_CUSTOM.x;
	float stride = INSTANCE_CUSTOM.z;
	float side = smoothstep(-0.03, 0.03, VERTEX.x);
	float phase = INSTANCE_CUSTOM.y + (1.0 - side) * PI;
	float in_leg = 1.0 - smoothstep(HIP - 0.16, HIP + 0.04, VERTEX.y);
	float in_shin = 1.0 - smoothstep(KNEE - 0.08, KNEE + 0.08, VERTEX.y);
	float lean = mix(RIGHT_LEAN, LEFT_LEAN, side);
	// A positive turn swings the foot forwards. The knee only folds back, while its leg moves forwards.
	float hip = (lean - SWING * sin(phase) * stride) * in_leg;
	float knee = -BEND * max(0.0, -cos(phase)) * stride * in_shin;
	// The foot stays nearly level with the ground.
	float ankle = -(hip + knee) * 0.75 * (1.0 - smoothstep(0.08, 0.2, VERTEX.y));

	vec2 body = VERTEX.yz;
	vec2 knee_at = vec2(KNEE, 0.05 - 0.5 * lean);
	vec2 hip_at = vec2(HIP, 0.0);
	vec2 ankle_at = vec2(0.1, -0.87 * lean);
	body = turn(body - ankle_at, ankle) + ankle_at;
	body = turn(body - knee_at, knee) + knee_at;
	body = turn(body - hip_at, hip) + hip_at;
	NORMAL.yz = turn(NORMAL.yz, hip + knee + ankle);
	TANGENT.yz = turn(TANGENT.yz, hip + knee + ankle);

	// Chest rocks, arms paw and the head lags a little behind.
	float above = max(0.0, VERTEX.y - HIP);
	float reach = max(0.0, VERTEX.z - 0.2) * above;
	float step_wave = sin(INSTANCE_CUSTOM.y) * stride;
	body.x += reach * sin(INSTANCE_CUSTOM.y * 0.5 + side * 2.0) * 0.5;
	VERTEX.x += step_wave * above * 0.16;
	body.y += above * 0.12 * cos(INSTANCE_CUSTOM.y * 2.0) * stride;
	// Both legs open by the same angle, so this keeps the standing foot on the ground.
	body.x -= HIP * (1.0 - cos(SWING * sin(INSTANCE_CUSTOM.y) * stride));
	VERTEX.yz = body;
}

void fragment() {
	vec4 paint = texture(colour_map, UV);
	float eye = clamp((1.0 - paint.a) * 2.0, 0.0, 1.0);
	NORMAL_MAP = texture(normal_map, UV).xyz;
	ALBEDO = mix(paint.rgb * COLOR.rgb, vec3(1.0), flash);
	EMISSION = eye_glow * eye * 1.4 + vec3(flash * 0.6);
}
