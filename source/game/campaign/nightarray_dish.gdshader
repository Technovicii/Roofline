shader_type spatial;
render_mode cull_disabled;
global uniform bool roofline_low_spec;
// Each annular panel has its own bearing and narrow brushed-metal gasket.
// Use the mesh's polar coordinates, not per-pixel atan or extra geometry.
void fragment(){
	vec2 cell=UV;
	float r=cell.y;
	float split=mix(.5,1.,step(2.,r));
	cell.x*=split;
	vec2 da=clamp(fwidth(cell),vec2(.001),vec2(.48));
	vec2 d=abs(fract(cell+.5)-.5);
	vec2 gasket=(1.-smoothstep(vec2(.002),da+vec2(.013),d))*
		(1.-smoothstep(vec2(.032),vec2(.29),da));
	float seam=max(gasket.x,gasket.y);
	float tile=fract(dot(floor(cell),vec2(.619,.313)));
	float cap=1.-smoothstep(.24,.31,r);
	float dust=0.;
	if(!roofline_low_spec){
		float frost=abs(fract(r*6.)-.5);
		dust=(1.-smoothstep(.022,.25,frost))*.064*(1.-smoothstep(.006,.051,da.y));
	}
	vec3 steel=mix(vec3(.485,.594,.732),vec3(.742,.825,.901),tile*.52+r*.054);
	steel*=1.-.44*seam+.6*dust;
	ALBEDO=mix(steel,vec3(.128,.181,.29),cap);
	EMISSION=ALBEDO*vec3(.134,.164,.196);
	ROUGHNESS=.36+.094*tile+.136*seam;
	METALLIC=.38;
}
