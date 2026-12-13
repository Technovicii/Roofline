shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// One recycled batch; slot 0 = a damp shoe impression, 1 = the escaping
// ripple, and 2..15 = particles thrown away from the moving heel.
uniform float clock;
uniform int surface;
uniform vec3 hue;
varying flat int kind;
varying flat float opacity;
varying flat float progress;
varying flat float hand;
void vertex(){
	int slot=INSTANCE_ID%16;
	vec4 seed=INSTANCE_CUSTOM;
	// Negative force is the left shoe. A two-foot landing instead sends a
	// short fan of spray in both directions; no stamp underneath a roll.
	float amp=abs(seed.w);
	float t=clock-seed.x;
	float lifetime=slot==0 ? 3.8 : (slot==1 ? .45 : .27+seed.y*.13);
	float p=clamp(t/lifetime,0.,1.);
	vec3 coord=vec3(0.);
	float alpha=0.;
	int mode=2;
	if(slot==0){
		coord=vec3((UV.x-.5)*.145,.012,(UV.y-.5)*.313);
		alpha=amp>.95 || surface==0 ? 0. : (1.-p)*(1.-p);
		mode=0;
	} else if(slot==1){
		coord=vec3((UV.x-.5),.017,(UV.y-.5))*(.25+.79*p)*amp;
		alpha=surface==1 ? (1.-p)*amp*.38 : 0.;
		mode=1;
	} else {
		float a=seed.z*TAU;
		float rise=.39+(surface==1 ? 1.43 : .85)*seed.y;
		float side=.26+seed.z*1.11;
		vec2 d=vec2(cos(a)*side,sin(a)*side+.85);
		if(amp>.95) d.y-=.65;
		float f=surface==0 ? .64 : 1.;
		float y=max(0.,(rise*t-4.905*t*t)*amp);
		vec3 travel=vec3(d.x*t*amp,.012+y,d.y*t*amp);
		if(surface==0) travel.y=(.09+.21*seed.y)*p;
		coord=travel;
		float r=surface==0 ? (.057+.25*p) : (.013+.030*seed.z);
		vec2 q=(UV-.5)*r*sqrt(amp);
		if(surface==1) q.y*=1.6;
		coord+=transpose(mat3(MODEL_MATRIX))*(INV_VIEW_MATRIX[0].xyz*q.x+INV_VIEW_MATRIX[1].xyz*q.y);
		float lift=surface==0 ? .14 : .85*smoothstep(.0,.026,y);
		alpha=lift*(1.-p)*(1.-p*.25)*amp*f;
	}
	if(t<0. || t>lifetime || amp<.01){
		coord=vec3(0.);
		alpha=0.;
	}
	VERTEX=coord;
	kind=mode;
	opacity=alpha;
	progress=p;
	hand=sign(seed.w);
}
float tread(vec2 p){
	p.x+=.048*p.y;
	float w=.748+.092*smoothstep(-.17,.34,-p.y);
	w-=.20*(1.-smoothstep(.0,.49,abs(p.y-.23)))*smoothstep(.0,.57,p.x);
	vec2 q=vec2(p.x/w, max(0.,abs(p.y)-.58)*2.92);
	float mask=1.-smoothstep(.72,1.05,dot(q,q));
	float chevron=abs(fract((p.y-.115*abs(p.x))*5.)-.5);
	float groove=smoothstep(.08,.19,chevron);
	return mask*(.36+.64*groove)*smoothstep(.04,.13,abs(p.y-.34));
}
void fragment(){
	vec2 p=UV*2.-1.;
	vec3 col=hue;
	float a=opacity;
	if(kind==0){
		col=surface==1 ? vec3(.10,.164,.201) : vec3(.32,.47,.62);
		a*=tread(vec2(p.x*hand,p.y))*.58;
	} else if(kind==1){
		float r=length(p)+.034*sin(p.y*12.+progress*3.)*sin(p.x*13.-progress);
		float width=max(.024,fwidth(r));
		float lead=1.-smoothstep(.0,width*1.28,abs(r-.87));
		float tail=1.-smoothstep(.0,width*1.72,abs(r-.58));
		float breakup=.63+.37*sin(p.x*7.+2.*p.y);
		a*=breakup*(lead+.28*tail);
	} else {
		a*=1.-smoothstep(.03,1.,dot(p,p));
		if(surface==1) col*=1.01;
	}
	ALBEDO=col;
	ALPHA=a;
}
