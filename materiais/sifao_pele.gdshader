shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec4 frente;
uniform vec4 cauda;
uniform vec4 pulso;
uniform float volume;
uniform vec3 palma;

// Mesma projeção da textura de pele, em centímetros no repouso da mão.
void fragment() {
	vec2 p = vec2(UV.x * 15.0 - 9.0, 18.5 - UV.y * 24.0);
	float face = dot(NORMAL, mat3(VIEW_MATRIX) * palma);
	if (face < -0.18 || p.y < 2.9 || p.x < -5.0) { discard; }
	float irregular = sin(7.0*p.x + 3.2*p.y) * 0.04 + sin(12.0*p.y - p.x*8.0)*0.018;
	float lago = length((p - vec2(-0.15,5.55)) * vec2(0.82,0.72)) + irregular;
	float tinta = (1.0 - smoothstep(volume*1.04,volume*1.04+0.14,lago))*volume;
	float reflexo = 0.0;
	for(int i=0; i<4; i++){
		float ponta = vec4(16.65,17.49,16.6,14.43)[i];
		float junta = vec4(8.65,8.94,8.58,7.91)[i];
		float t = clamp((p.y-junta)/(ponta-junta),0.0,1.0);
		float x = vec4(-2.98,-0.94,1.13,3.07)[i] + vec4(-1.02,-0.16,0.74,1.5)[i]*t;
		float a = clamp((p.y-5.55)/(junta-5.55),0.0,1.0);
		x = mix(-0.15,x,a) + sin(p.y*1.83 + float(i))*0.10 + irregular;
		float u = 1.0 - 0.4*a - 0.6*t;
		float onda = exp(-pow(abs(u-pulso[i])*15.0,2.0));
		float largura = 0.194 + 0.056*sin(p.y*2.46+float(i)) + 0.149*onda + 0.06*t;
		float d = (p.x-x)/largura;
		float mascara = smoothstep(cauda[i]-0.13,cauda[i]+0.02,u)*(1.0-smoothstep(frente[i],frente[i]+0.065,u));
		mascara *= smoothstep(5.23,5.6,p.y)*(1.0-smoothstep(ponta,ponta+0.32,p.y));
		tinta = max(tinta, mascara*(1.0-smoothstep(0.49,1.47,abs(d))));
		reflexo = max(reflexo, mascara*onda*exp(-14.0*(d+0.38)*(d+0.38)));
	}
	vec3 cor = mix(vec3(0.32,0.006,0.009),vec3(0.104,0.0005,0.005),tinta);
	cor += vec3(0.22,0.095,0.071)*reflexo;
	ALBEDO = OUTPUT_IS_SRGB ? pow(cor,vec3(0.4545)) : cor;
	ALPHA = tinta * smoothstep(-0.18,0.21,face) * 0.95;
}
