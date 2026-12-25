shader_type spatial;
render_mode unshaded,cull_disabled,skip_vertex_transform;
/* Perched winds. UV-coded body and feather materials, individual wingbeat
 * frequencies. Two rows encode equidistant points and unit tangents. */
uniform sampler2D flight_curve : repeat_enable,filter_linear;
uniform bool silver;
uniform float period;
varying vec3 plumage;
void vertex(){
	float t=TIME;
	float u=fract(t/period+INSTANCE_CUSTOM.r);
	float a=INSTANCE_CUSTOM.a*6.2831853;
	vec3 p=textureLod(flight_curve,vec2(u,.25),.0).xyz;
	vec3 tangent=normalize(textureLod(flight_curve,vec2(u,.75),.0).xyz);
	vec3 ahead=normalize(textureLod(flight_curve,vec2(u+.014,.75),.0).xyz);
	vec3 side=normalize(cross(tangent,vec3(0.,1.,0.)));
	vec3 up=cross(side,tangent);
	float bank=clamp(-dot(side,ahead)*1.3,-.52,.52);
	float wob=t*(silver?1.09:1.49)+a;
	p+=side*((INSTANCE_CUSTOM.g-.5)*2.4+.28*sin(wob));
	p+=up*((INSTANCE_CUSTOM.b-.5)*1.1+.18*cos(wob));
	vec3 local=VERTEX;
	float flutter=t*(silver?10.5:20.1)+a;
	float beat=sin(flutter)*(.03+.40*smoothstep(-.3,.45,sin(wob*1.17)));
	local.y+=beat*max(0.,abs(local.x)-.062)*.94;
	local.y+=bank*local.x;
	float k=floor(UV.x*10.);
	vec3 pigment=silver?vec3(.83,.84,.84):vec3(.11,.19,.24);
	if(k<.5)pigment=vec3(.08,.15,.19);
	if(k>1.5&&k<3.5&&silver)pigment=vec3(.53,.64,.67);
	if(k>3.5&&k<4.5)pigment=silver?vec3(.86,.91,.90):vec3(.72,.68,.58);
	if(k>5.5)pigment=silver?vec3(.69,.42,.24):vec3(.56,.30,.21);
	plumage=pigment*(.92+.12*beat);
	vec3 point=p+side*local.x+up*local.y-tangent*local.z;
	VERTEX=(VIEW_MATRIX*vec4(point,1.)).xyz;
}
void fragment(){ALBEDO=plumage;}
