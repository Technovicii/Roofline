shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 flow = vec4(0.0);
varying vec3 weave_coord;
varying flat float mark;
void vertex() {
	weave_coord = VERTEX;
	mark = UV2.y;
	if (UV2.y > 5.5 && UV2.y < 11.5) {
		float sail = smoothstep(0.04,0.62,VERTEX.z);
		VERTEX.y += sail * (0.001 + flow.y * 0.00065) * sin(VERTEX.x * 26.0 + flow.w * 9.5);
	}
}
void fragment() {
	int id = int(mark+0.5);
	vec3 pigment = COLOR.rgb;
	float rough = COLOR.a;
	float metal = UV2.x;
	float textile = (id==4 || (id>5 && id<=11)) ? 1.0 : 0.0;
	vec2 xy = weave_coord.xz;
	vec2 yarn = 6.2831853 * (xy*vec2(47.0,42.0));
	float readable = 1.0 - smoothstep(0.47,2.8,max(fwidth(yarn.x),fwidth(yarn.y)));
	float loom = (sin(yarn.x + yarn.y) + cos(yarn.y-yarn.x)) * readable * 0.021;
	float rim = 1.0 - clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float sheen = rim*rim;
	vec3 light = vec3(0.0);
	if (id == 13) {
		vec3 signal_col = mix(vec3(.88,.66,.27),vec3(.25,1.,.82),flow.y);
		signal_col = mix(signal_col,vec3(1.,.36,.13),flow.z*(1.-flow.y));
		pigment = signal_col*.85;
		light = signal_col*(.63 + .72*flow.y + .40*flow.z + .21*abs(flow.x));
	}
	if (id==4) light += vec3(.20,.036,.013) * flow.z;
	if (id==7) light += vec3(.014,.085,.073) * flow.y;
	pigment *= (1. + textile*loom);
	ALBEDO = pigment;
	EMISSION = light + (vec3(.061,.066,.086) * sheen + pigment*.053) * textile;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + loom*textile,.19,.95);
	SPECULAR = mix(.44,.23,textile);
}
