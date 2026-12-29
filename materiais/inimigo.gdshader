shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Camada por cima dos inimigos: um leve tom vermelho, mais forte no contorno.

uniform vec4 cor : source_color = vec4(1.0, 0.12, 0.08, 1.0);
uniform float tom : hint_range(0.0, 1.0) = 0.14;
uniform float contorno : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	float borda = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = cor.rgb;
	ALPHA = clamp(tom + borda * contorno, 0.0, 1.0);
}
