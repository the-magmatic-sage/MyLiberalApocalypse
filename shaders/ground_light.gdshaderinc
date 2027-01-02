// The sun on everything that lies flat on the ground. `sun` is how much of it the painted shadow lets through.
varying float sun;

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 lit = LIGHT_COLOR * ATTENUATION * sun;
	DIFFUSE_LIGHT += lit * facing / PI;
	float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) / 25.0;
	SPECULAR_LIGHT += lit * glint * facing * 0.05 * SPECULAR_AMOUNT;
}
