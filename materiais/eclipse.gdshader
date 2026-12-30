shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 tinta : source_color = vec4(0.92, 0.05, 0.19, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	float borda = pow(1.0 - max(dot(n, VIEW), 0.0), 2.0);
	float angulo = atan(n.y, n.x);
	float onda = sin(angulo * 3.0 + n.z * 13.0 - TIME * 3.0 + sin(n.x * 5.0 + TIME));
	float veio = smoothstep(0.83, 1.0, onda);
	float luz = max(dot(n, normalize(vec3(-0.5, 0.65, 0.55))), 0.0);
	vec3 base = tinta.rgb * (0.28 + 0.65 * luz + 0.34 * veio);
	ALBEDO = mix(base, vec3(1.0, 0.93, 0.82), clamp(borda + pow(luz, 34.0) * 0.8 + veio * 0.15, 0.0, 1.0));
}
