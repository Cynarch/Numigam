shader_type spatial;
render_mode unshaded;

varying float filamento;
void vertex() {
	// A tensão superficial concentra a massa na frente da gota.
	float z = VERTEX.z;
	filamento = smoothstep(2.0, 4.0, length(MODEL_MATRIX[2].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.00001));
	VERTEX.xy *= mix(0.92 + 0.78*z - 0.42*z*z, 1.17 + 0.27*z, filamento);
	NORMAL.z -= (0.78 - 0.84*z) * dot(VERTEX.xy, NORMAL.xy);
	NORMAL = normalize(NORMAL);
}

// Reflexo largo do céu e brilho pontual sobre a película de sangue.
void fragment() {
	vec3 n = normalize(NORMAL + 0.039 * sin(UV.yxx * vec3(19.0, 31.0, 12.0) + TIME*3.0));
	float borda = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float brilho = max(dot(n, normalize(VIEW + vec3(-0.48, 0.66, 0.0))), 0.0);
	vec3 rubi = mix(vec3(0.048, 0.0004, 0.003), vec3(0.53, 0.004, 0.012), smoothstep(-0.85, 0.65, -n.y));
	rubi += vec3(0.21, 0.008, 0.016) * borda * borda;
	rubi += vec3(0.98, 0.71, 0.63) * (1.0 - 0.88*filamento) * (0.09 * pow(brilho, 7.0) + 0.76 * pow(brilho, 48.0));
	ALBEDO = OUTPUT_IS_SRGB ? pow(rubi, vec3(0.4545)) : rubi;
}
