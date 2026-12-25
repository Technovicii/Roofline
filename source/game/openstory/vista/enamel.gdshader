shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Hand-coloured single Blender batch, in LastLocal's coordinate frame.
// Thin details lose contrast with distance to soften subpixel brass.
varying vec3 paint;
varying vec3 p;
varying float lip;
void vertex(){
	vec3 c=COLOR.rgb;
	vec3 high=1.055*pow(max(c,vec3(.00001)),vec3(.41666667))-.055;
	paint=OUTPUT_IS_SRGB?mix(c*12.92,high,step(vec3(.0031308),c)):c;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	lip=max(.0,NORMAL.y);
}
void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-p;
	float d=length(eye);
	float face=clamp(dot(NORMAL,VIEW),.0,1.);
	float knee=(1.-face)*(1.-face);
	float fine=1.-smoothstep(11.,32.,d);
	float edge=clamp(.65+lip,.0,1.);
	vec3 pigment=mix(vec3(.14,.294,.334),paint,.29+.71*fine);
	float gold=smoothstep(.041,.261,pigment.r-pigment.g);
	vec3 side=vec3(.089,.138,.178)*(.29+.71*edge);
	side+=vec3(.063,.107,.141)*knee;
	vec3 warm=vec3(.314,.166,.037)*gold*edge;
	EMISSION=pigment*(side+warm)+vec3(.026,.057,.084)*knee;
	ALBEDO=pigment;
	METALLIC=.18+.197*gold;
	ROUGHNESS=.545-.145*gold;
	SPECULAR=.316;
}
