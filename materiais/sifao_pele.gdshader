shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform float frente[5];
uniform float cauda[5];
uniform float pulso[5];
uniform float volume;
uniform float pressao;
uniform vec3 palma;

// Mesma projeção da textura de pele, em centímetros no repouso da mão.
void fragment() {
	vec2 p = vec2(UV.x * 15.0 - 9.0, 18.5 - UV.y * 24.0);
	float face = dot(NORMAL, mat3(VIEW_MATRIX) * palma);
	if (p.y < 0.0) { discard; }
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
	// O polegar cruza a palma na diagonal, da polpa à base do indicador.
	float v = clamp((p.x+8.42)/8.25,0.0,1.0);
	float eixo = mix(8.48,3.2,smoothstep(0.0,0.66,v)) + 2.35*smoothstep(0.63,1.0,v);
	float faixa = abs(p.y-eixo+irregular);
	float onda = exp(-pow(abs(v-pulso[4])*13.0,2.0));
	float mascara = smoothstep(cauda[4]-0.13,cauda[4]+0.02,v)*(1.0-smoothstep(frente[4],frente[4]+0.06,v));
	mascara *= smoothstep(-8.8,-8.4,p.x)*(1.0-smoothstep(-0.18,0.18,p.x));
	tinta = max(tinta, mascara*(1.0-smoothstep(0.13,0.37+0.22*onda,faixa)));
	vec3 cor = mix(vec3(0.32,0.006,0.009),vec3(0.104,0.0005,0.005),tinta);
	cor += vec3(0.22,0.095,0.071)*reflexo;
	float sangue = tinta * smoothstep(-0.18,0.21,face) * 0.95;
	float rubor = pressao * smoothstep(0.0,4.0,p.y) * 0.29;
	float alfa = sangue + rubor*(1.0-sangue);
	cor = mix(vec3(0.68,0.019,0.022),cor,sangue/max(0.001,alfa));
	ALBEDO = OUTPUT_IS_SRGB ? pow(cor,vec3(0.4545)) : cor;
	ALPHA = alfa;
}
