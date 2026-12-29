shader_type spatial;
// Cor lisa com linhas a cada metro. As linhas acompanham o mundo, então
// você pode esticar um bloco sem deformar a textura.
uniform vec3 cor : source_color = vec3(0.4);
uniform float linha : hint_range(0.0, 1.0) = 0.12;
varying vec3 pos;
varying vec3 nor;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grade(vec2 p) {
	vec2 w = fwidth(p) + 0.0001;
	vec2 d = abs(fract(p - 0.5) - 0.5);
	vec2 l = 1.0 - smoothstep(vec2(0.012), vec2(0.012) + w * 1.5, d);
	return max(l.x, l.y) * clamp(1.0 - max(w.x, w.y) * 2.5, 0.0, 1.0);
}

void fragment() {
	vec3 n = abs(nor);
	vec2 p = n.y > 0.6 ? pos.xz : (n.x > n.z ? pos.zy : pos.xy);
	ALBEDO = mix(cor, vec3(1.0), grade(p) * linha);
	ROUGHNESS = 0.9;
}
