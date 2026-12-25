shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
/* The eaves, pressed nameplates, brass, dyed cotton and fired bricks
 * share one surface. Never sample the scene colour or the depth buffer. */
uniform sampler2D relief : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 pigment;
varying vec4 surface;
const vec3 cut[22]=vec3[22](
	vec3(0.1608,0.2353,0.2824),
	vec3(0.9333,0.8902,0.7412),
	vec3(0.1529,0.3255,0.3059),
	vec3(0.2667,0.5176,0.4706),
	vec3(0.1373,0.1529,0.2000),
	vec3(0.8941,0.8039,0.6157),
	vec3(0.6314,0.3020,0.2157),
	vec3(0.8392,0.6275,0.3490),
	vec3(0.5333,0.3137,0.2157),
	vec3(0.4196,0.2039,0.1961),
	vec3(0.4471,0.5765,0.5843),
	vec3(1.0000,0.8392,0.5608),
	vec3(0.7882,0.3843,0.2588),
	vec3(0.3373,0.4706,0.2549),
	vec3(0.8549,0.4431,0.3765),
	vec3(0.8980,0.6667,0.2549),
	vec3(0.9255,0.8196,0.6392),
	vec3(0.2392,0.3882,0.5176),
	vec3(0.1490,0.2353,0.3020),
	vec3(0.5137,0.5294,0.5294),
	vec3(0.3490,0.3843,0.4039),
	vec3(0.6275,0.6078,0.5569)
);
void vertex(){
	int k=int(clamp(floor(UV.x*32.),.0,21.));
	vec3 dye=cut[k];
	pigment=(OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2)))*clamp(UV.y,.44,1.);
	// Roughness, metallic, sheltered-light return and wear.
	surface=vec4(.668,.03,.131,.36);
	if(k==0||k==7)surface=vec4(.34,.57,.143,.67);
	if(k==10||k==18)surface=vec4(.247,.175,.185,.0);
	if(k==11||k==1)surface=vec4(.63,.03,.284,.17);
	if(k==8||k==6||k==2)surface=vec4(.582,.042,.141,.99);
	if(k>=19)surface=vec4(.516,.072,.124,1.18);
}
void fragment(){
	vec3 grain=texture(relief,UV2).rgb;
	float wear=clamp(dot(grain,vec3(.43,.47,.1))-(OUTPUT_IS_SRGB?.283:.067),-.158,.219)*surface.w;
	ALBEDO=pigment*(1.+wear*1.33);
	SPECULAR=.39;
	METALLIC=surface.y;
	ROUGHNESS=clamp(surface.x+wear*1.42,.22,.96);
	EMISSION=pigment*surface.z*(OUTPUT_IS_SRGB?1.:.57);
}
