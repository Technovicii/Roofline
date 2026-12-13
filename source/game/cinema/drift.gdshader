shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Metre-sized, camera-wrapped airfield. New tiles have faded out long before
// their coordinates wrap. The particle origin stays in world coordinates, so
// a player can run past a flurry or drift of ember without it following them.
uniform vec3 wind;
uniform vec3 hue;
uniform int family;
uniform float radius;
uniform float density;
uniform vec3 light;
varying flat vec4 paint;
void vertex(){
	vec3 period=vec3(22.,20.,22.);
	vec4 seed=INSTANCE_CUSTOM;
	float phase=seed.w*TAU;
	float t=TIME*(.72+.58*seed.y);
	vec3 centre=seed.xyz*period+t*wind;
	float s=sin(phase*4.+t*.78);
	centre+=vec3(.58*s,.25*cos(t*1.27+phase),.46*sin(t*.83+phase*2.));
	centre.x+=.35*sin(.44*t+phase)*sin(.71*t);
	vec3 rel=mod(centre-CAMERA_POSITION_WORLD+period*.5,period)-period*.5;
	float dist=length(rel);
	// Non-physical artistic glint has a soft cap, never a strobe.
	float into=max(0.,dot(rel/max(.01,dist),light));
	float gate=smoothstep(.85,2.3,dist)*(1.-smoothstep(6.,9.7,dist));
	float alpha=density*gate*(.4+.58*seed.w);
	float bright=.74+.30*seed.w;
	float spin=phase+t*.74;
	vec2 p=UV-.5;
	float size=radius*(.65+.75*seed.z);
	vec3 tint=hue;
	if(family==0){ // trapped dust, pollen and sea salt
		bright+=.37*into*into;
		alpha*=.58+.41*s*s;
	} else if(family==1){ // two-tone petals, tumbling about the long axis
		p.x*=.35+.58*abs(sin(t*3.1+phase));
		spin=spin+.45*sin(t*2.6);
		tint=mix(hue,vec3(.99,.84,.71),seed.w);
	} else if(family==2){ // irregular facets of spindrift
		p.y*=1.+.35*seed.y;
		bright+=.16*s*s;
	} else if(family==3){ // embers: older, cooler particles are shorter
		p.y*=1.32+.53*seed.y;
		tint=mix(vec3(1.,.28,.09),hue,seed.y);
		bright=1.+.78*s*s;
		spin=.32*s;
	} else { // teardrops in a windy squall
		p.y*=1.92;
		spin=.27+.26*s;
	}
	vec2 turn=vec2(cos(spin),sin(spin));
	vec2 q=mat2(turn,vec2(-turn.y,turn.x))*p*size;
	VERTEX=CAMERA_POSITION_WORLD+rel+INV_VIEW_MATRIX[0].xyz*q.x+INV_VIEW_MATRIX[1].xyz*q.y;
	paint=vec4(tint*bright,alpha);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	vec3 tint=paint.rgb;
	float mask=1.-smoothstep(.03,1.,d);
	if(family==1){
		p.x*=1.58-.4*p.y;
		p.y+=.14*max(0.,1.-abs(p.x)*5.);
		mask=1.-smoothstep(.59,1.,dot(p,p));
		tint*=.84+.22*smoothstep(-.16,.03,p.x);
	} else if(family==3){
		tint+=vec3(.38,.21,.07)*(1.-smoothstep(.025,.27,d));
	} else if(family==2){
		mask=1.-smoothstep(.19,1.,d);
	}
	ALBEDO=tint;
	ALPHA=mask*paint.a;
}
