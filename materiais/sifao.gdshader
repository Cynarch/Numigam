shader_type spatial;
render_mode unshaded;

// Reflexo largo do céu e brilho pontual sobre a película de sangue.
void fragment() {
	vec3 n = normalize(NORMAL);
	float borda = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float brilho = max(dot(n, normalize(VIEW + vec3(-0.48, 0.66, 0.0))), 0.0);
	vec3 rubi = mix(vec3(0.095, 0.001, 0.006), vec3(0.61, 0.006, 0.024), smoothstep(-0.85, 0.65, -n.y));
	rubi += vec3(0.21, 0.008, 0.016) * borda * borda;
	rubi += vec3(0.98, 0.71, 0.63) * (0.16 * pow(brilho, 7.0) + 0.84 * pow(brilho, 48.0));
	ALBEDO = OUTPUT_IS_SRGB ? pow(rubi, vec3(0.4545)) : rubi;
}
