shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable, source_color;
uniform float wetness=.51;
varying float irradiance;
varying flat vec3 hue;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){
	// One phenotype per roof quadrant. The individual sprays keep their
	// original tier values, lighting the top of every tree more than its base.
	float tree=hash(floor(MODEL_MATRIX[3].xz/10.7)+vec2(5.7,3.2));
	float spring=step(.68,tree);
	float maple=step(.84,tree);
	vec3 native_leaf=COLOR.rgb;
	float value=native_leaf.g;
	vec3 bloom=vec3(.54,.245,.214)+vec3(1.,.96,.88)*value;
	vec3 autumn=vec3(.29,.069,.024)+vec3(1.04,.91,.29)*value;
	vec3 green=native_leaf*mix(vec3(.94,1.,.83),vec3(.76,.93,1.05),tree*1.39);
	hue=mix(green,mix(bloom,autumn,maple),spring);
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=sin(wp.x*1.19+wp.z*.59+TIME*1.58);
	float tip=sin(TIME*3.62+wp.z*8.1);
	float edge=min(1.,length(UV-.5)*1.67);
	VERTEX.x+=.047*sway+.013*tip*edge;
	VERTEX.z+=.014*tip*edge;
	irradiance=.89+.07*sway+.22*VERTEX.y;
}
void fragment(){
	vec4 mask=texture(leaves,UV);
	ALBEDO=mask.rgb*hue*irradiance*(1.13-.09*wetness);
	// Simulated diffuse return under the crown prevents black card backs.
	EMISSION=.108*ALBEDO;
	ALPHA=mask.a;
	ALPHA_SCISSOR_THRESHOLD=.46;
	ROUGHNESS=.83-.13*wetness;
	SPECULAR=.19;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
