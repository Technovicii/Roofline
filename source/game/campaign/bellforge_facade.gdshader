shader_type spatial;
// One instanced terracotta or limestone facade. Window recesses are shaded
// separately from warm interior blinds and the diamond-shaped arch keys.
global uniform bool roofline_low_spec;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 metre;
varying vec2 count;
varying vec3 point;
varying float phase;
varying float side;
void vertex(){
	vec2 span=vec2(length(mat3(MODEL_MATRIX)*TANGENT),length(mat3(MODEL_MATRIX)*BINORMAL));
	count=max(vec2(1.),floor(span/vec2(2.8,3.43)+.37));
	vec2 panel=.5+vec2(dot(VERTEX,TANGENT),-VERTEX.y);
	metre=panel*count;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	phase=fract(dot(MODEL_MATRIX[3].xyz,vec3(.145,.637,.37)));
	side=1.-step(.85,abs(NORMAL.y));
}
float mask(float dist,float width,float aa){
	return 1.-smoothstep(width-aa*.56,width+aa,abs(dist));
}
void fragment(){
	vec2 window=floor(metre);
	vec2 uv=fract(metre)-.5;
	vec2 aa=max(fwidth(metre),vec2(.003));
	float fade=1.-smoothstep(.10,.32,max(aa.x,aa.y));
	float seed=fract(phase*17.9+dot(window,vec2(.6466,.2716)));
	float top=uv.y-.10;
	float roofDist=length(vec2(.86*uv.x,min(0.,top+.218)))-.212;
	float dist=max(max(abs(uv.x)-.247,uv.y-.307),roofDist);
	float frame=1.-smoothstep(.044-aa.x,.05+aa.x,dist);
	float arch=1.-smoothstep(-.01-aa.x,.004+aa.x,dist);
	float cornice=mask(fract(metre.y+.032),.052,aa.y);
	float pane=mask(uv.x,.012,aa.x);
	pane=max(pane,mask(uv.y+.08,.016,aa.y));
	float lit=step(.62,seed);
	float n=texture(grain,metre*.173+phase).r;
	float apron=mask(uv.y-.335,.021,aa.y)*mask(uv.x,.31,aa.x);
	float edge=min(min(metre.x,count.x-metre.x),.8);
	float dressed=mask(edge,.088,aa.x);
	vec3 stone=mix(vec3(.205,.107,.093),vec3(.403,.311,.232),phase)*(.8+n*.74);
	vec3 shadow=vec3(.041,.051,.066);
	vec3 copper=vec3(.154,.162,.149);
	vec3 reveal=mix(vec3(.417,.324,.237),vec3(.560,.508,.411),phase);
	vec3 interior=mix(vec3(.055,.101,.131),vec3(.696,.386,.156),lit);
	float blinds=1.;
	if(!roofline_low_spec){
		float courses=mask(fract(metre.y*12.),.048,aa.y*12.)*(1.-smoothstep(.015,.073,aa.y));
		stone*=1.-.115*courses;
		vec2 inset=abs(uv);
		blinds=1.-.34*mask(uv.x-.158,.083,aa.x)*step(.71,seed);
		blinds*=1.-.22*step(.96,fract(metre.y*18.))*fade;
		interior+=vec3(.08,.086,.11)*smoothstep(.27,.52,abs(uv.y-.19))*(1.-lit);
	}
	float cast=1.-.46*mask(uv.y-.382,.044,aa.y)*mask(uv.x,.32,aa.x);
	stone=mix(stone*cast,reveal,max(dressed,apron));
	stone=mix(stone,copper,cornice);
	stone=mix(stone,mix(reveal,shadow,.59),frame);
	vec3 glass=mix(interior*blinds,shadow,pane*fade);
	ALBEDO=mix(stone,glass,arch*side);
	EMISSION=vec3(.681,.321,.091)*lit*arch*side*blinds*(1.-pane*fade)*(.64+.25*seed);
	ROUGHNESS=.77-.48*arch;
	METALLIC=.071+.251*arch;
}
