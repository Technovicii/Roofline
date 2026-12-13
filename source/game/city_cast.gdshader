shader_type spatial;
// Cast-in-place equipment shelters, climbing obstacles and wall-run panels.
// All dimensions are in metres: broad runoff, aggregate, tie cavities and
// the grime at the wall/floor junction each have their own physical scale.
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float saturation = .51;

varying vec2 plane;
varying vec2 local;
varying flat vec2 size_m;
varying flat vec3 face;
varying flat float feature;

void vertex() {
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
	vec3 basis_p=VERTEX*dim;
	size_m=abs(face.x)>.5 ? dim.zy : (abs(face.y)>.5 ? dim.xz : dim.xy);
	plane=abs(face.x)>.5 ? at.zy : (abs(face.y)>.5 ? at.xz : at.xy);
	local=abs(face.x)>.5 ? basis_p.zy : (abs(face.y)>.5 ? basis_p.xz : basis_p.xy);
	// Surface-local position lines up with the existing wall lamps.
	feature=face.x>.5 && dim.z>11. && dim.y>4. ? 1. : (face.z>.5 && abs(dim.y-2.48)<.01 ? 2. : 0.);
}

void fragment() {
	vec2 uv=vec2(plane.x,-plane.y)*.48;
	vec3 chips=texture(aggregate,uv).rgb;
	float dust=dot(chips,vec3(.28,.56,.16))-.43;
	float runoff=texture(rain_map,plane*vec2(.51,.044)).r;
	float stain=texture(rain_map,plane*vec2(.102,.113)+vec2(.3,.59)).r;
	vec2 edge=max(size_m*.5-abs(local),vec2(0.));
	float above=local.y+size_m.y*.5;
	float below=size_m.y-above;
	float aa=clamp(max(fwidth(plane.x),fwidth(plane.y))*.5,.001,.08);
	float detail=1.-smoothstep(8.,35.,-VERTEX.z);
	float side=1.-abs(face.y);
	float grime=(1.-smoothstep(.015,.25+.19*stain,above))*side;
	float streak=smoothstep(.44,.78,runoff+dust*.4)*(1.-smoothstep(.1,.82+stain,below))*side;
	float wear=1.-smoothstep(.002,.024+aa,min(edge.x,edge.y));
	float exposure=.98+.61*dust+.18*(stain-.5)+.12*(runoff-.5);
	exposure-=.21*streak+grime*(.25+.24*saturation);
	vec3 base=COLOR.rgb*exposure;
	base=mix(base,vec3(.65,.63,.56),.45*wear*detail*smoothstep(.24,.57,stain+dust));
	float cavity=0.;
	if(detail>0. && side>.5){
		// Match two rows of form ties to each 1.4 m x 1.12 m casting.
		vec2 repeat_count=max(vec2(1.),round(size_m/vec2(1.4,1.12)));
		vec2 span=size_m/repeat_count;
		vec2 xy=(local+size_m*.5)/span;
		vec2 joint=(.5-abs(fract(xy)-.5))*span;
		float seam=1.-smoothstep(.004-aa,.009+aa,min(joint.x,joint.y));
		vec2 tie=joint-vec2(.16,.125);
		float pin=length(tie);
		float hole=1.-smoothstep(.012-aa,.018+aa,pin);
		float rim=1.-smoothstep(.024-aa,.029+aa,pin);
		float tail=1.-smoothstep(.0,.022+aa,abs(tie.x));
		tail*=1.-smoothstep(.0,.10,.5*abs(tie.y));
		cavity=(.18*seam+.38*hole+.17*rim+.105*tail*runoff)*detail*(1.-smoothstep(.016,.05,aa));
		base*=1.-cavity;
	}
	ALBEDO=base;
	NORMAL_MAP=texture(micro,uv).rgb;
	NORMAL_MAP_DEPTH=.81*detail;
	ROUGHNESS=.86-(.12*streak+.18*grime)*saturation;
	SPECULAR=.39;
	// Baked fixture spill fades along the wall. No OmniLight or extra pass.
	vec3 glow=vec3(0.);
	if (feature>.5){
		float across=feature<1.5 ? abs(abs(local.x)-3.04) : abs(local.x+.65);
		float down=(feature<1.5 ? 3.84 : 2.18)-above;
		float width=feature<1.5 ? .56 : .16;
		vec2 d=vec2(max(0.,across-width),max(0.,down)*.58+max(0.,-down)*2.3);
		float falloff=1./(1.+18.*dot(d,d));
		glow=vec3(.65,.36,.16)*falloff*(.42+.45*saturation)*(.85+.71*dust);
	}
	EMISSION=glow;
}
