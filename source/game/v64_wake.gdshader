shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 path[40];
uniform vec4 pressure;
uniform vec3 cream : source_color = vec3(1.0,0.895,0.735);
uniform vec3 mist : source_color = vec3(0.48,1.0,0.88);
varying float opacity;
void vertex() {
	int i = int(VERTEX.x+0.5);
	int group = i<20?0:20;
	vec4 p=path[i];
	vec3 tangent=path[max(i-1,group)].xyz-path[min(i+1,group+19)].xyz;
	vec3 view=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz-p.xyz;
	vec3 edge=cross(tangent,view);
	edge*=inversesqrt(max(dot(edge,edge),0.0000001));
	float t=clamp(p.w,0.0,1.0);
	float width=0.009+0.009*smoothstep(0.0,0.40,t);
	VERTEX=p.xyz+VERTEX.y*edge*width;
	opacity=(1.0-smoothstep(0.0,1.0,t))*pressure.w;
}
void fragment(){
	ALBEDO=mix(cream,mist,pressure.y);
	ALPHA=opacity;
}
