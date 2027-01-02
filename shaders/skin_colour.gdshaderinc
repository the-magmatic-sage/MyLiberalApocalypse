// Melanin takes blue light first and red last; blood takes green. 0.2 is Chad, 1.0 is very dark skin.
vec3 skin_colour(float pigment, float red) {
	vec3 taken = vec3(1.25, 1.60, 2.25) * pow(vec3(max(pigment, 0.001)), vec3(0.99, 0.751, 0.45));
	return vec3(0.92, 0.80, 0.70) * exp(-taken - red * vec3(0.08, 0.70, 0.55));
}
