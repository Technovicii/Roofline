shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// One 4 x 8 atlas of original prints. Alpha-tested rather than blended:
// details still receive fog, shadow and reflection, and never need sorting.
uniform sampler2D prints : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
uniform float wetness=.51;
varying flat vec2 card;
varying flat float light;
varying flat float id;
varying vec2 coords;
varying vec2 surface;
varying flat float seed;

void vertex() {
	id=round(INSTANCE_CUSTOM.x);
	light=INSTANCE_CUSTOM.y;
	card=vec2(mod(id,4.),floor(id*.25));
	seed=MODEL_MATRIX[3].x*3.23+MODEL_MATRIX[3].z*4.21;
	coords=UV;
	if(id>20.5 && id<23.5){
		float vertex_weight=id<21.5 ? UV.y : 1.-UV.y;
		VERTEX.x+=vertex_weight*(.032*sin(TIME*2.17+seed)+.021*sin(TIME*3.7+MODEL_MATRIX[3].x));
		VERTEX.z+=vertex_weight*.046*cos(TIME*3.12+seed);
	}
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=(pos.xy+vec2(-pos.z,pos.z))*.43;
}
void fragment() {
	vec2 uv=coords;
	// Rotor animation stays below the original fixed cage.
	if(id==18.){
		float a=TIME*(2.15+sin(seed)*.41)+seed;
		uv=.5+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(uv-.5);
	}
	vec2 p=clamp(uv,vec2(.01,.02),vec2(.99,.98));
	vec4 tex=texture(prints,(card+p)*vec2(.25,.125));
	float grain=texture(grit,surface).g-.43;
	bool is_leaf=(id>=21. && id<=23.) || id==28. || id==29.;
	bool is_paint=(id>=5. && id<=15.) || id==26. || id==31.;
	float finish=is_paint ? .74 : 1.;
	// Match low-contrast concrete grain on pigments and drybrushed prints.
	ALBEDO=tex.rgb*finish*(.96+(is_paint ? .81 : .37)*grain);
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.43;
	ROUGHNESS=is_leaf ? .83 : (is_paint ? .71-.33*wetness : .49);
	METALLIC=is_leaf || is_paint ? .01 : .24;
	EMISSION=light*tex.rgb;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
