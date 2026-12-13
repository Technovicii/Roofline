shader_type spatial;
// Cold-rolled deck panels. Frost gathers in unheated perimeter strips and
// fastener sockets, leaving a readable and relatively dry centre lane.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec2 st;
varying vec2 ext;
varying float top;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ext=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	st=VERTEX.xz * ext;
	top=step(.9,NORMAL.y);
}
void fragment() {
	vec2 pitch=ext/max(floor(ext/vec2(1.54,2.13)+.5),vec2(1.));
	vec2 q=abs(fract(st/pitch)-.5)*pitch;
	vec2 e=ext*.5-abs(st);
	float distance_from_edge=min(e.x,e.y);
	vec2 footprint=clamp(fwidth(st),vec2(.001),vec2(.16));
	float seam=max(1.-smoothstep(.004,.008+footprint.x,q.x),1.-smoothstep(.004,.008+footprint.y,q.y));
	float detail=clamp(.064/max(footprint.x,footprint.y),.0,1.);
	float rivet=length(q-.083);
	float recess=(1.-smoothstep(.028,.043+footprint.x,rivet))*detail;
	float pin=(1.-smoothstep(.014,.024+footprint.x,rivet))*detail;
	float ice=texture(grain,p.xz*vec2(.088,.17)).r;
	float sand=texture(grain,p.xz*.31).r;
	vec2 bump=texture(relief,p.xz*.31).xy*2.-1.;
	float scarf=smoothstep(.14,.38,.51*ice+.26*sand-.083);
	float drift=1.-smoothstep(-.45,1.26, distance_from_edge + 1.91*(.27-ice));
	float crust=clamp((drift*.88+scarf*.245)*top,.0,.97);
	vec3 steel=mix(vec3(.118,.157,.192),vec3(.263,.306,.339),.67*sand+.33*scarf);
	vec3 powder=vec3(.62,.745,.83)*(.7+.68*sand);
	vec3 coat=mix(steel,powder,crust);
	coat*=1.-top*(.44*seam*detail+.64*recess)*(1.-crust*.48);
	ALBEDO=coat+vec3(.22,.247,.28)*pin;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump.x,0.,-bump.y,0.)).xyz*.28);
	METALLIC=(1.-crust)*.31;
	ROUGHNESS=.41+.19*ice+.25*crust;
}
