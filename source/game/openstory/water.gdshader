shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 world_p;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p = world_p.xz;
	float a = sin(dot(p,vec2(.94,.29))-TIME*1.24 + .55*sin(p.y*.64+TIME*.34));
	float b = sin(dot(p,vec2(-.13,1.83))+TIME*.96);
	float c = sin(dot(p,vec2(1.64,-2.62))+TIME*2.11);
	float w = .5+.19*a+.14*b+.10*c;
	ALBEDO = mix(vec3(.027,.112,.14),vec3(.157,.324,.357),w);
	ROUGHNESS = .37 + .14*w;
	METALLIC = .38;
	EMISSION = vec3(.019,.051,.060)*w;
}
