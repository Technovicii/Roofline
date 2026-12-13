shader_type spatial;
// One box for a complete tenement or office facade. Variation and night
// interiors are analytic, so even the far skyline does not need window meshes.
// COLOR.rgb carries the district palette; alpha selects one of three styles.
uniform sampler2D aggregate : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 side;
varying vec2 breadth;
varying float height;
varying float seed;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031, .1030, .0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){
	local=VERTEX;
	side=NORMAL;
	breadth=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	height=length(MODEL_MATRIX[1].xyz);
	seed=hash(MODEL_MATRIX[3].xz+vec2(29.63,71.83));
}
void fragment(){
	int style=int(COLOR.a*2.+.5);
	float w=abs(side.x)>.5 ? breadth.y : breadth.x;
	float ux=abs(side.x)>.5 ? local.z : local.x;
	float down=(.5-local.y)*height;
	float across=(ux+.5)*w;
	float bays=floor(w/(style==1 ? 2.0 : 3.02)+.5);
	vec2 p=vec2((across-.45)*bays/(w-.90),(down-1.22)/3.36);
	vec2 cell=floor(p);
	vec2 st=fract(p);
	float lit=hash(cell+seed*199.1+side.xz*31.9);
	float lr=hash(cell+seed*113.8-25.3);
	float edge=min(across,w-across);
	float falloff=clamp(1.-down/max(height,1.),0.,1.);
	float shade=.48+.52*pow(falloff,.38);
	float weather=hash(vec2(floor(across*5.7),seed));
	vec3 plaster=COLOR.rgb*(.94+.042*weather+.055*lit);
	plaster*=1.-.19*(1.-smoothstep(0.,.29,down));
	vec2 a=abs(st-.5);
	float xlim=style==2 ? .322 : (style==1 ? .481 : .42);
	float ylim=style==1 ? .39 : .263;
	float frame=max(a.x-xlim,a.y-ylim);
	float aa=clamp(max(fwidth(p.x),fwidth(p.y))*.56,.001,.13);
	float aperture=(1.-smoothstep(-aa,aa,frame))*step(1.22,down)*step(.45,edge)*step(0.7,height-down)*step(abs(side.y),.2);
	float mullion=1.-smoothstep(.011,.021+aa,a.x);
	float lintel=1.-smoothstep(.003,.02+aa,abs(a.y-.463));
	float recess=1.-smoothstep(-.01,.027+aa,frame);
	float wall_ok=step(1.22,down)*step(.45,edge)*step(0.7,height-down)*step(abs(side.y),.2);
	plaster*=1.-(.28*recess+.17*lintel)*wall_ok;
	float illuminated=step(.735+seed*.13,lit);
	float blinds=smoothstep(.09,.14,st.y-lr*.23);
	float pane=aperture*(1.-mullion*.8);
	float transom=1.-smoothstep(.011,.025+aa,abs(st.y-.34));
	vec3 tint=mix(vec3(.108,.173,.211),vec3(.18,.28,.37),lr);
	tint*=.75+.5*st.y;
	tint=mix(tint,vec3(.51,.38,.255),illuminated*blinds*.6);
	vec3 light=mix(vec3(.97,.58,.235),vec3(.74,.88,.95),step(.78,lr));
	light*=illuminated*(.46+lr*.30)*pane*blinds*(1.-transom*.56);
	// Recessed glazing, soft shadow under the head flashing, partly drawn
	// curtains and sills. Fade before a four-pixel window becomes a stripe.
	float detail=1.-smoothstep(17.,58.,-VERTEX.z);
	if (detail>0. && abs(side.y)<.5){
		vec2 meters=vec2(across,down)+vec2(2.19,3.32)*seed;
		float mip=clamp(log2(max(1.,aa*2390.)),0.,7.);
		float grain=textureLod(aggregate,meters*.4,mip).g-.43;
		float stain=textureLod(rain_map,meters*vec2(.47,.046),max(0.,mip-4.)).r;
		float drip=smoothstep(.45,.81,stain+.48*grain)*(1.-smoothstep(.02,1.7,down));
		float cut=1.-smoothstep(.001,.005+aa,.5-abs(st.x-.5));
		float seam=1.-smoothstep(.006,.018+aa*2.4,abs(down-.59));
		float sill=1.-smoothstep(.004,.014+aa,abs(st.y-.512-ylim));
		sill*=1.-smoothstep(xlim,xlim+.038+aa,a.x);
		plaster*=1.+detail*(.36*grain-.23*drip-.16*cut-.16*seam+.21*sill*wall_ok);
		float upper_shade=1.-smoothstep(.00,.12,st.y-.5+ylim);
		float blinds_mask=1.-smoothstep(.006,.018+aa,abs(lr*.15-.04+.5-a.x-.33));
		float curtain=smoothstep(.21,.27,abs(st.x-.46+lit*.06))*step(.38,lr);
		tint*=1.-detail*(.30*upper_shade+.16*transom);
		tint=mix(tint,vec3(.32,.36,.43),.31*curtain*detail);
		light*=1.-detail*(.24*upper_shade+.50*curtain+.06*blinds_mask);
	}
	ALBEDO=mix(plaster,tint,pane)*shade;
	EMISSION=light*shade;
	METALLIC=mix(.05,.53,pane);
	ROUGHNESS=mix(.79,.21,pane);
}
