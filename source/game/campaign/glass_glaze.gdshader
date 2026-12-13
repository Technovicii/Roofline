shader_type spatial;
render_mode cull_disabled;
// A single two-sided skin instead of drawing the front, back and end faces
// of every panel. The higher-opacity edges collect condensation and light.
global uniform bool roofline_low_spec;
uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;
varying vec2 offset;
varying float tint;
void vertex(){
	offset=fract(MODEL_MATRIX[3].xy*.193);
	tint=.91+.17*offset.y;
}
void fragment(){
	vec2 q=min(UV,1.-UV)*vec2(1.,3.);
	float rim=1.-smoothstep(.004,.1,min(q.x,q.y));
	float falloff=1.-abs(dot(NORMAL,VIEW));
	float glare=falloff*falloff;
	float frost=.0;
	if(!roofline_low_spec){
		float mist=texture(mottling,UV*vec2(.8,1.5)+offset).r;
		frost=smoothstep(.36,.69,mist)*(.13+.48*rim);
	}
	vec3 blue=mix(vec3(.225,.575,.51),vec3(.73,.89,.85),min(1.,glare*.76+frost));
	ALBEDO=tint*blue;
	ROUGHNESS=.165+frost*.45;
	METALLIC=.19;
	ALPHA=.16+.25*glare+.21*rim+.27*frost;
}
