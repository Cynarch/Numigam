shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Campo de energia: quase invisível de frente, brilhante nas bordas.
uniform vec4 cor : source_color = vec4(0.6, 1.0, 0.35, 1.0);

void fragment() {
	float borda = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec2 grade = abs(fract(UV * vec2(24.0, 12.0) + vec2(TIME * 0.05, 0.0)) - 0.5);
	float linha = smoothstep(0.46, 0.5, max(grade.x, grade.y));
	ALBEDO = cor.rgb;
	ALPHA = clamp(0.05 + borda * 0.45 + linha * 0.12, 0.0, 0.6);
}
