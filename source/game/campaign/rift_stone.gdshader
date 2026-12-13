shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 face;
uniform sampler2D grain : source_color,repeat_enable,filter_linear_mipmap;
void vertex() {
	p=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	face=normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz);
}
void fragment() {
	vec3 n=pow(abs(face),vec3(4.0));
	n/=max(.001,dot(n,vec3(1.0)));
	vec3 uv=p*vec3(.048,.13,.048);
	vec3 rock=texture(grain,uv.xy).rgb*n.z + texture(grain,uv.zy).rgb*n.x + texture(grain,uv.xz).rgb*n.y;
	float sediment=p.y+.48*sin(p.x*.29)+.31*cos(p.z*.37)+.23*sin(p.x*.17+p.z*.49);
	float seam=smoothstep(-.90,.18,sin(sediment*1.35))*.12 + smoothstep(-.76,.4,cos(sediment*.34))*.18;
	vec3 ochre=mix(vec3(.22,.061,.032),vec3(.57,.229,.086),seam+.4*COLOR.r);
	float plateau=smoothstep(.42,.89,abs(face.y));
	vec3 rockbase = mix(ochre,vec3(.60,.36,.22),plateau);
	ALBEDO=rockbase*clamp(.69+1.15*rock.r,.76,1.29);
	ROUGHNESS=.87;
}
