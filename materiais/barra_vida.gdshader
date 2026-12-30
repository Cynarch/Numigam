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
	vec3 cheia = vec3(0.16, 0.94, 0.66);
	if (inimigo) {
		cheia = vec3(0.95, 0.25, 0.2);
	}
	float dentro = borda.x * borda.y;
	float x = (UV.x - 0.02) / 0.96;
	ALBEDO = mix(vec3(0.03), x <= vida ? cheia : (x <= vida + escudo ? (inimigo ? vec3(1.0, 0.8, 0.25) : vec3(0.25, 0.65, 1.0)) : vec3(0.18)), dentro);
}
