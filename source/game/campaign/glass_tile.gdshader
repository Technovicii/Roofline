shader_type spatial;
// Porcelain pavers. The glaze darkens at joints and under the wet edges.
// Position is object-relative so adjoining grout does not run up planters.
global uniform bool roofline_low_spec;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec2 ground;
varying vec2 local;
varying vec2 section;
varying float upper;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ground=p.xz;
	section=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	local=VERTEX.xz*section;
	upper=NORMAL.y>.5 ? 1. : 0.;
}
void fragment(){
	vec2 plate=ground*vec2(.83,1.19);
	plate.x+=step(1.,mod(floor(plate.y),2.))*.5;
	vec2 seam=abs(fract(plate+.5)-.5);
	// Derivatives are sampled before the step to avoid a blur at every other joint.
	vec2 aa=clamp(fwidth(ground)*vec2(.83,1.19),vec2(.001),vec2(.24));
	vec2 edge=1.-smoothstep(vec2(.002),aa+vec2(.008),seam);
	float near=1.-smoothstep(.018,.19,max(aa.x,aa.y));
	float grout=max(edge.x,edge.y)*near;
	vec2 border=section*.5-abs(local);
	float dist=min(border.x,border.y);
	float grain=texture(stone,ground*.168).g;
	vec3 pigment=mix(vec3(.36,.405,.355),vec3(.74,.76,.625),grain);
	float water=0.;
	if(!roofline_low_spec){
		// The same scan masks run-off and rough patches; no screen/reflection pass.
		vec3 speck=texture(grit,ground*.25).rgb;
		water=(1.-smoothstep(.08,1.25,dist))*(.28+.72*smoothstep(.29,.65,speck.r));
		vec2 mottle=fract(floor(plate)*vec2(.173,.291));
		pigment*=.898+.14*fract(mottle.x+mottle.y);
		pigment+=.042*near*(smoothstep(.004,.019,min(seam.x,seam.y))-
			smoothstep(.019,.034,min(seam.x,seam.y)));
	}
	float trim=1.-smoothstep(.022,.67,dist);
	// Contact shade around paired limestone planters on wide landings only.
	float pot=step(7.4,min(section.x,section.y))*(1.-smoothstep(.7,1.14,
		max(abs(border.x-(section.x<section.y?.83:1.25)),abs(border.y-(section.x<section.y?1.25:.83)))));
	pigment*=1.-.36*grout-.13*trim-.28*pot-.065*water;
	ALBEDO=mix(vec3(.36,.42,.405),pigment,upper);
	ROUGHNESS=clamp(.54+.21*grout+.09*(1.-grain)-.39*water,.16,.86);
	METALLIC=.075;
}
