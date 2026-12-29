shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Barra que sempre olha para a câmera.
uniform float vida : hint_range(0.0, 1.0) = 1.0;
uniform bool inimigo = false;
uniform float escudo : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 borda = step(vec2(0.02, 0.16), UV) * step(UV, vec2(0.98, 0.84));
	vec3 cheia = mix(vec3(0.95, 0.2, 0.15), vec3(0.3, 0.9, 0.4), smoothstep(0.2, 0.6, vida));
	if (inimigo) {
		cheia = vec3(0.95, 0.25, 0.2);
	}
	float dentro = borda.x * borda.y;
	float x = (UV.x - 0.02) / 0.96;
	ALBEDO = mix(vec3(0.03), x <= vida ? cheia : (x <= vida + escudo ? vec3(1.0, 0.8, 0.25) : vec3(0.18)), dentro);
}
