shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The six tapered and swallow-tailed flags share this material.
// Attachment edge uses U=0 in the first atlas tile; X/Y offset fades to zero there.
global uniform bool roofline_low_spec;
uniform bool moving=false;
uniform sampler2D cloth : source_color,filter_linear_mipmap,repeat_disable;
varying vec2 panel;
void vertex(){
	panel=clamp((UV*4.-.026)/.948,vec2(0.),vec2(1.));
	if(moving && !roofline_low_spec) {
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float u=panel.x;
		float t=TIME*(1.614+.191*sin(MODEL_MATRIX[3].x*.382));
		float phi=dot(p,vec3(.734,.529,.319))-4.2*u+t;
		float weight=u*u*(.42+.58*smoothstep(0.,.662,u));
		float lift=sin(phi*1.33+.374);
		float bend=(.121*sin(phi)+.037*cos(t*.591+1.15*phi))*weight;
		VERTEX+=vec3(-.035*weight*lift,.061*lift*weight,bend);
		NORMAL.x+=bend*.49;
		NORMAL=normalize(NORMAL);
	}
}
void fragment(){
	vec2 uv=panel;
	float hem=1.-smoothstep(.028,.036+fwidth(uv.y),min(uv.y,1.-uv.y));
	vec3 dye=mix(COLOR.rgb,vec3(.69,.52,.282),hem*.52);
	ALBEDO=dye*(.42+.68*texture(cloth,UV).rgb);
	SPECULAR=.197;
	ROUGHNESS=.843;
	if (!FRONT_FACING) NORMAL=-NORMAL;
}
