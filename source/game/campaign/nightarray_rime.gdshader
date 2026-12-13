shader_type spatial;
render_mode cull_disabled;
global uniform bool roofline_low_spec;
uniform sampler2D stone : source_color,repeat_enable,filter_linear_mipmap;
uniform bool ridge;
varying vec3 pos;
varying vec3 world_n;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	// Non-planar projection keeps rock bands legible even on sheer faces.
	vec2 uv=(pos.xz+pos.y*vec2(.48,1.26))*(ridge?.028:.064);
	float grain=texture(stone,uv).r;
	float powder=grain;
	if(!roofline_low_spec){
		powder=texture(stone,uv.yx*vec2(.42,2.7)+vec2(.16,.43)).g;
	}
	float surface=clamp(.57*grain+.43*powder,.0,1.);
	float bank;
	vec3 base;
	if(ridge){
		bank=smoothstep(.34,.74,world_n.y+.0026*pos.y+.53*(surface-.53));
		base=mix(vec3(.112,.184,.28),vec3(.39,.51,.65),surface);
	}else{
		bank=smoothstep(.67,.935,UV.y+.17*(surface-.5));
		float melt=smoothstep(-22.6,-19.9,pos.y);
		base=mix(vec3(.066,.18,.286),vec3(.365,.74,.899),(.53+.46*grain)*melt);
	}
	vec3 snow=mix(vec3(.589,.734,.841),vec3(.907,.952,1.),powder);
	ALBEDO=mix(base,snow,bank)*(.764+.39*grain);
	ROUGHNESS=mix(.325,.815,bank);
	METALLIC=.092;
	EMISSION=ALBEDO*(ridge?.042:.093);
}
