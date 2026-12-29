shader_type canvas_item;
// Fundo do menu: a imagem imagens/menu/fundo.jpg, uma luz na cor do time e faíscas subindo.

uniform sampler2D imagem : source_color, filter_linear;
uniform vec4 cor : source_color = vec4(0.3, 0.76, 1.0, 1.0);
uniform vec4 brasa : source_color = vec4(0.25, 1.0, 0.4, 1.0);
uniform vec2 foco = vec2(0.67, 0.55);  // onde o herói está
uniform float escuro = 0.0;            // 0 = tela inicial, 1 = fundo bem apagado
uniform float luz_do_time = 0.0;       // força da luz na cor do time
uniform float proporcao = 1.78;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.85);
}

float brasas(vec2 uv, float tamanho, float ritmo) {
	uv = uv * tamanho + vec2(sin(TIME * 0.3 + uv.y * 4.0) * 0.3, TIME * ritmo);
	vec2 casa = floor(uv);
	float s = sorteio(casa);
	vec2 p = fract(uv) - 0.5 - 0.3 * vec2(sorteio(casa + 7.0) - 0.5, s - 0.5);
	return step(0.86, s) * smoothstep(0.055, 0.0, length(p)) * (0.6 + 0.4 * sin(TIME * 3.0 + s * 90.0));
}

void fragment() {
	// Preenche a tela sem esticar a imagem.
	float r = proporcao / 1.7778;
	vec2 uv = (UV - 0.5) * (r > 1.0 ? vec2(1.0, 1.0 / r) : vec2(r, 1.0)) + 0.5;
	vec3 c = texture(imagem, uv).rgb;
	c = mix(c, c * 0.34 + vec3(0.004, 0.006, 0.005), escuro);
	float luz = smoothstep(0.6, 0.0, length((UV - foco) * vec2(proporcao, 1.0)));
	c += cor.rgb * luz * luz_do_time;
	vec2 q = UV * vec2(proporcao, 1.0);
	c += brasa.rgb * (brasas(q, 9.0, 0.35) + 0.6 * brasas(q + 3.1, 16.0, 0.5)) * smoothstep(0.05, 0.9, UV.y);
	COLOR = vec4(c, 1.0);
}
