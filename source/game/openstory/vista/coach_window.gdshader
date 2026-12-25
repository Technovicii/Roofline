shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// The old local has 39 single-sheet panes and a real modelled interior.
// No depth prepass or dependency on scene colour. The dark ribs seen
// as the camera travels alongside are the reflection of the concourse.
uniform bool powered=false;
varying vec3 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float hash12(vec2 v){
	vec3 a=fract(v.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float platform_sign(vec2 hit){
	// y = 3.4 on the two hanging timetable signs. The last bay is shorter.
	float z=min(min(abs(hit.y-6.6),abs(hit.y+5.5)),min(abs(hit.y+17.8),abs(hit.y+24.6)));
	vec2 d=vec2(hit.x-3.4,z);
	return 1./(1.+dot(d,d)*5.4);
}

void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-p;
	float dist=max(.01,length(eye));
	float face=clamp(eye.x/dist,.0,1.);
	float edge=(1.-face)*(1.-face);
	vec2 ray=-eye.yz/max(.25,eye.x);
	vec2 post=p.yz+ray*(-4.49-p.x);
	vec2 sign_hit=p.yz+ray*(-2.41-p.x);
	// Six 5.94 m bays, symmetric about the centre of the old hall.
	float span=clamp(round((post.y+8.5)/5.94),-3.,3.);
	float pier=1.-smoothstep(.119,.445,abs(post.y+8.5-span*5.94));
	float awning=(1.-smoothstep(3.79,4.27,post.x))*(1.-smoothstep(17.85,18.82,abs(post.y+8.5)));
	float lamp=platform_sign(sign_hit);
	float sky=smoothstep(.21,1.71,post.x);
	vec3 bronze=vec3(.947,.625,.302);
	vec3 glass=mix(vec3(.085,.162,.251),vec3(.388,.586,.783),sky);
	glass*=1.-awning*(.317+.539*pier);
	glass+=bronze*lamp*.754;
	if(powered){
		// Real restored strip at x=-3.11, y=4.136.
		vec2 batten=p.yz+ray*(-3.11-p.x);
		vec2 delta=vec2((batten.x-4.136)*5.73,batten.y+8.5);
		delta.y-=clamp(round(delta.y/6.166667+.5)-.5,-2.5,2.5)*6.166667;
		delta.y=max(.0,abs(delta.y)-1.13)*3.6;
		float pale=1./(1.+dot(delta,delta));
		glass+=vec3(.98,.859,.648)*pale;
		lamp+=.612*pale;
	}
	// Static rivulets: retained in world space, antialiased and removed
	// entirely before the droplets reach less than one output sample.
	vec2 q=p.zy*vec2(13.,7.9);
	float limit=1.-smoothstep(.067,.28,max(fwidth(q.x),fwidth(q.y)));
	float bead=.0;
	if(limit>.01){
		vec2 cell=floor(q);
		float h=hash12(cell);
		vec2 centre=.25+.5*vec2(fract(h*19.),fract(h*29.));
		vec2 v=(fract(q)-centre)*vec2(1.,.643+1.11*h);
		float r=dot(v,v);
		bead=smoothstep(.33,.72,h)*(1.-smoothstep(.0004,.023,r))*limit;
		glass+=vec3(.41,.489,.51)*bead;
	}
	ALBEDO=glass;
	ALPHA=clamp(.174+.451*edge+.059*awning*pier+.241*lamp+.173*bead,.14,.694);
}
