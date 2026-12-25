shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
/* Restrained responses for three adjacent pieces of hand-made scenery.
 * The original UVs carry grain direction and original corners carry pigment.
 * Same two texture fetches as the stock wood. No view/scene copy or decals. */
uniform sampler2D boards : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D ridges : hint_normal,filter_linear_mipmap,repeat_enable;

varying vec3 wood;
varying vec3 weight;
vec3 encode(vec3 c) {
	vec3 raised=1.055*pow(max(c,vec3(.00001)),vec3(.41666667))-.055;
	return mix(c*12.92,raised,step(vec3(.0031308),c));
}
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 a=abs(p-vec3(71.05,20.,-107.225));
	vec3 b=abs(p-vec3(80.,13.6,-146.5));
	vec3 c=abs(p-vec3(77.8,16.4,-86.));
	float platform=1.-smoothstep(.99,1.12,max(a.x/5.3,max(a.y/.39,a.z/4.12)));
	float bell=1.-smoothstep(.99,1.13,max(b.x/5.13,max(b.y/.73,b.z/6.03)));
	float canopy=1.-smoothstep(.99,1.12,max(c.x/7.61,max(c.y/4.02,c.z/6.55)));
	float eye=1.-smoothstep(11.,37.,distance(p,CAMERA_POSITION_WORLD));
	float wet=.5+.5*n.y;
	vec3 area=vec3(platform*wet,bell*wet,canopy)*eye;
	weight=area*vec3(.883,.78,.818);
	// The source's raw pigment is deliberately dark. Restore its colour
	// locally, and only in compatibility rendering. Otherwise keep stock.
	float amount=dot(area,vec3(.87,.71,.81));
	wood=mix(COLOR.rgb,encode(COLOR.rgb),OUTPUT_IS_SRGB?amount:.0);
}
void fragment(){
	vec3 fresh=texture(boards,UV).rgb;
	vec3 spline=texture(ridges,UV).rgb;
	float change=min(1.,dot(weight,vec3(1.)));
	float incise=dot(fresh,vec3(.43,.47,.10))-(OUTPUT_IS_SRGB?.283:.067);
	float pith=clamp(incise*(OUTPUT_IS_SRGB?4.65:11.),-.32,.31);
	vec3 cut=weight.x*vec3(.31,.49,.69)+weight.y*vec3(.24,.36,.41)+weight.z*vec3(.39,.54,.57);
	vec3 colour=wood*fresh;
	ALBEDO=colour*(vec3(1.)+cut+change*pith);
	NORMAL_MAP=spline;
	NORMAL_MAP_DEPTH=.72+dot(weight,vec3(.34,.23,.10));
	SPECULAR=.50-dot(weight,vec3(.112,.062,.08));
	ROUGHNESS=clamp(.63+dot(weight,vec3(.045,-.076,.020))+change*(pith*.63-.066*abs(spline.y-.5)),.375,.916);
}
