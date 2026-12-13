shader_type spatial;
// Full profile only. Static box hardware shares the existing finish buffer;
// the moving guidance, the cylinder batches and iGPU retain the plain shader.
uniform vec3 finishes[16];
uniform sampler2D grain_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float saturation = .51;

varying flat vec3 finish;
varying flat float kind;
varying flat vec2 span;
varying flat float top;
varying vec2 local;
varying vec2 plane;

void vertex(){
	int slot=int(COLOR.a*15.+.5);
	finish=finishes[slot];
	kind=float(slot);
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 box=VERTEX*dim;
	top=abs(NORMAL.y);
	// On horizontal strips lay the long direction along U.
	bool side=abs(NORMAL.x)>.5;
	bool turned=dim.z>dim.x;
	span=top>.5 ? (turned ? dim.zx : dim.xz) : (side ? dim.zy : dim.xy);
	local=top>.5 ? (turned ? box.zx : box.xz) : (side ? box.zy : box.xy);
	plane=top>.5 ? at.xz : (side ? at.zy : at.xy);
}

void fragment(){
	vec3 base=COLOR.rgb;
	float rough=finish.x;
	float metal=finish.y;
	vec2 pix=fwidth(local);
	float aa=clamp(.5*max(pix.x,pix.y),.001,.07);
	float detail=(1.-smoothstep(11.,31.,-VERTEX.z))*(1.-smoothstep(.018,.059,aa));
	// All emissive paint, reflectors and glass retain their original response.
	if(detail>.001 && (kind<1.5 || kind>11.5) && max(span.x,span.y)>.2){
		vec2 edge=span*.5-abs(local);
		float above=local.y+span.y*.5;
		float below=span.y-above;
		float border=min(edge.x,edge.y);
		float bevel=1.-smoothstep(.001,.013+aa,border);
		// Explicit LOD avoids gradients in the non-uniform near branch.
		float mip=clamp(log2(max(1.,aa*970.)),0.,6.);
		float grain=textureLod(grain_map,plane*.72,mip).g-.43;
		vec2 field=top>.5 ? plane*.17 : plane*vec2(.49,.041);
		float stain=textureLod(rain_map,field,max(0.,mip-3.)).r;
		float run=smoothstep(.47,.73,stain+.33*grain);
		float chipped=smoothstep(.32,.64,stain+grain*1.3);
		float grime=(1.-smoothstep(.0,.11+.09*stain,above))*(1.-top);
		float drip=(1.-smoothstep(.0,.29+.51*run,below))*(1.-top)*run;
		vec3 finish_col=base*(.97+.44*grain+.08*stain-.14*grime-.15*drip);
		float wear=bevel*(.14+.36*chipped);
		float wet=saturation*(.4+.54*stain)*top;
		float grooves=0.;
		float glint=0.;
		if(kind<13.5 && kind>12.5){
			// Pale precast parapets: segmented coping plates, dark capillary
			// tide line, edge oxidation and old bedding mortar in the joints.
			float cuts=max(1.,round(span.x/1.42));
			float joint=abs(fract((local.x/span.x+.5)*cuts+.5)-.5)*span.x/cuts;
			float bedding=1.-smoothstep(.004-aa,.011+aa,joint);
			float seep=(1.-smoothstep(.006,.05+aa,joint))*run;
			grooves=.36*bedding+.18*seep;
			if(top<.5 && span.y>.2){
				float crust=1.-smoothstep(.0,.048+.11*stain,above);
				float under=1.-smoothstep(.0,.05,below);
				finish_col*=.83+grain*.49-.17*crust-.19*under-.1*drip;
				finish_col=mix(finish_col,vec3(.38,.25,.17),.42*chipped*grime);
				wear*=.64;
			} else {
				float fold=1.-smoothstep(.002,.009+aa,abs(edge.y-.026));
				grooves+=.16*fold;
				glint=.08*bevel;
			}
		} else if(kind>13.5 && kind<14.5){
			if(top<.5 && span.y>.74 && span.x>.54){
				// Folded steel access hatch and captive bolts on every unit.
				float seal=1.-smoothstep(.003-aa,.007+aa,abs(border-.052));
				float stud=length(edge-vec2(.087));
				float bolt=1.-smoothstep(.009-aa,.014+aa,stud);
				float hole=1.-smoothstep(.018-aa,.023+aa,stud);
				grooves=.39*seal+.53*hole;
				glint=.34*bolt;
				if(span.x>1.28){
					vec2 louv=abs(local/span)-vec2(.372,.30);
					float intake=1.-smoothstep(-.006,.005+aa,max(louv.x,louv.y));
					float slat=abs(fract(above*18.)-.5);
					float slots=(1.-smoothstep(.15-aa*18.,.21+aa*18.,slat));
					grooves+=intake*(.14+.49*slots)*(1.-smoothstep(.011,.027,aa));
				}
			} else if(top>.5 && span.x>2.){
				// Galvanized anti-slip deck. Suppress the pattern before aliasing.
				vec2 mm=vec2(local.x+local.y,local.x-local.y)*15.;
				vec2 d=abs(fract(mm)-.5);
				float tread=1.-smoothstep(.10,.16+aa*21.,max(d.x,d.y*.4));
				glint=.096*tread*(1.-smoothstep(.006,.018,aa));
			}
		} else if(kind>11.5){
			// Scraped powder coat on service frames and shipping containers.
			float loss=(.41*grime+.27*drip+.31*bevel)*smoothstep(.39,.77,stain-1.1*grain);
			finish_col=mix(finish_col,vec3(.48,.29,.16),loss);
			if(span.x>2. && span.y>1.3 && top<.5){
				float phase=abs(fract((local.x/span.x)*10.87)-.5);
				grooves=.21*(1.-smoothstep(.116,.24,phase));
				glint=.049*(1.-smoothstep(.003,.063,abs(phase-.245)));
			}
		}
		// Silk-screened ID plates on container sides and compressor casings.
		// A bordered pictogram and variable-thickness bars read at a glance;
		// no false in-world letters or additional sign labels.
		if (top<.5 && kind<.5 && base.r>.72 && span.x>.34 && span.x<.77 &&
			span.y>.20 && span.y<.36 && span.x>1.55*span.y) {
			vec2 q=local/span;
			float frame=1.-smoothstep(.009-aa,.015+aa,abs(border-.026));
			float inner=abs(q.y+.05);
			float box=(1.-smoothstep(.252,.264,inner))*smoothstep(-.086,-.063,q.x)*(1.-smoothstep(.355,.376,q.x));
			float bars=abs(fract(q.x*16.)-.5);
			float barcode=1.-smoothstep(.13,.25+aa*15.,bars);
			float header=1.-smoothstep(.021,.057,abs(q.y-.26));
			float seal=1.-smoothstep(.009,.045,abs(abs(q.x+.254)*2.+abs(q.y)-.245));
			float ink=min(1.,frame+box*barcode+header+seal);
			grooves+=ink*.84*(1.-smoothstep(.009,.024,aa));
		}
		finish_col*=1.-grooves;
		finish_col=mix(finish_col,vec3(.69,.68,.60),wear)+vec3(glint);
		base=mix(base,finish_col,detail);
		rough=clamp(rough+detail*(.21*grain+.15*grime-.26*wet-.13*wear),.16,.95);
		metal=mix(metal,.46,wear*detail);
	}
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=COLOR.rgb*finish.z;
}
