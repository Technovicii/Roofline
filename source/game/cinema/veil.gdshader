shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, world_vertex_coords;

// Slowly deforming strands of blown spray, suspended dust or smoke. No
// fullscreen pass: fragments are limited to a sparse group of world quads.
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 hue;
uniform float density;
uniform vec3 wind;
varying flat float opacity;
varying vec2 offset;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	vec3 period=vec3(72.,31.,72.);
	float t=TIME*(.3+.18*seed.w);
	vec3 centre=seed.xyz*period+t*wind;
	centre.y+=.6*sin(seed.x*TAU+TIME*.41);
	vec3 rel=mod(centre-CAMERA_POSITION_WORLD+period*.5,period)-period*.5;
	float dist=length(rel);
	float gate=smoothstep(4.,10.,dist)*(1.-smoothstep(22.,34.,dist));
	gate*=1.-smoothstep(11.,15.,abs(rel.y));
	opacity=density*gate;
	vec2 p=(UV-.5)*vec2(16.,4.)*(.8+.66*seed.z);
	offset=seed.zw+vec2(.019*t,-.013*t);
	VERTEX=CAMERA_POSITION_WORLD+rel+INV_VIEW_MATRIX[0].xyz*p.x+INV_VIEW_MATRIX[1].xyz*p.y;
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float edge=1.-smoothstep(.06,.99,dot(p,p));
	float base=texture(cloud,UV*.73+offset).r;
	float wisps=texture(cloud,UV*vec2(2.6,1.24)-offset*.89).r;
	float gas=smoothstep(.32,.76,.69*base+.31*wisps);
	float raw=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 h=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,raw),1.);
	float contact=smoothstep(0.,1.175,VERTEX.z-h.z/max(h.w,.00001));
	ALBEDO=hue;
	ALPHA=opacity*edge*gas*contact;
}
