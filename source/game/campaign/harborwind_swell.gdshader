shader_type spatial;
render_mode cull_disabled;
// Two counter-running grain fields ride a three-wave normal. A small
// generated tile and the existing normal map replace a reflection pass.
global uniform bool roofline_low_spec;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D facets : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 swell;
void vertex(){
	vec2 xy = VERTEX.xz;
	float a=dot(xy,vec2(.107,.312))+TIME*1.28;
	float b=dot(xy,vec2(-.312,.211))+TIME*1.73;
	float c=dot(xy,vec2(.174,.065))+TIME*.95;
	VERTEX.y = sin(a)*.54+sin(b)*.31+sin(c)*.43;
	NORMAL = normalize(vec3(-.058*cos(a)+.097*cos(b)-.075*cos(c),1.,-.168*cos(a)-.065*cos(b)-.028*cos(c)));
	swell=VERTEX;
}
void fragment(){
	vec2 p=vec2(swell.x-.33*swell.z,swell.z+.33*swell.x);
	vec2 drift=p*vec2(.021,.057)+vec2(-.014,.092)*TIME;
	float gust=texture(grain,drift).r;
	vec2 crestuv=p*vec2(.062,.151)+TIME*vec2(-.033,.159);
	vec2 ripple=texture(facets,crestuv).rg-.5;
	float far_water=smoothstep(56.,144.,length(VERTEX));
	float spray=gust;
	if(!roofline_low_spec){
		vec2 fine=texture(facets,p.yx*vec2(.154,.087)+TIME*vec2(.141,.041)+.12*ripple).gr-.5;
		ripple+=fine*.59;
		spray=texture(grain,p*vec2(.126,.215)+vec2(-.048,.24)*TIME+.29*fine).r;
	}
	ripple+=vec2(gust-.5,spray-.5)*.63;
	float whitecap=.54*swell.y+1.31*gust+.76*spray;
	float foam=smoothstep(1.49,1.92,whitecap);
	// The facet frame stays aligned with the water instead of the camera.
	vec3 n=normalize(NORMAL+(VIEW_MATRIX*vec4(ripple.x,0.,ripple.y,0.)).xyz*(1.14-.87*far_water));
	float grazing=1.-clamp(dot(n,VIEW),.0,1.);
	float rim=grazing*grazing;
	float high=clamp(.38+.34*swell.y+.18*gust,0.,1.);
	vec3 deep=mix(vec3(.012,.078,.131),vec3(.062,.271,.306),high);
	vec3 glaze=vec3(.38,.56,.658)+.136*spray;
	vec3 body=mix(deep,glaze,.53*rim);
	ALBEDO=mix(body,vec3(.63,.801,.817),foam*(.53+.47*spray));
	ROUGHNESS=.214+.54*foam+.11*far_water;
	METALLIC=.23;
	EMISSION=ALBEDO*.145;
	NORMAL=n;
}
