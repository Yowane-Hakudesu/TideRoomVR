shader_type spatial;
render_mode unshaded, cull_back;

void fragment() {
	vec3 n = normalize(NORMAL);
	float side = max(0.0, dot(VIEW, n));
	float wet = smoothstep(0.0, 0.94, side);
	vec3 light = mix(vec3(0.195,0.468,0.784),vec3(0.72,0.913,1.0),wet);
	light += 0.153 * smoothstep(0.03,0.71,-n.y);
	float shine = smoothstep(0.90,0.975,dot(n,normalize(vec3(-0.42,0.64,1.0))));
	ALBEDO = mix(light,vec3(1.0),shine);
}
