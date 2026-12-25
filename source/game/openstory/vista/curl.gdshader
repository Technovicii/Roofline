shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform bool still;
uniform bool economy;
varying float dim;
varying float edge;
void vertex(){
	// The upper air fades physically before its volume ends. A broken
	// contour shows the resting level from above, even when the regular
	// rising arcs are out of frame. Never point to a single required exit.
	if(UV2.r>1.){
		float tall=max(1.,length(MODEL_MATRIX[1].xyz));
		float radius=length(MODEL_MATRIX[0].xyz);
		vec3 look=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
		float alt=look.y-tall;
		float near_top=smoothstep(-4.5,-.76,alt)*(1.-smoothstep(4.2,8.,alt));
		near_top*=1.-smoothstep(radius+2.,radius+7.,length(look.xz));
		float phase=(UV2.r*8.-8.45)*2.094395;
		float tick=still?.0:TIME;
		float theta=phase+.47+tick*.128+UV.x*1.53;
		float k=UV.x*(1.-UV.x)*4.;
		float r=.887+.062*k+.012*UV.y*k;
		float y=1.+(-.68+.112*sin(theta*3.-tick*.61)+.035*UV.y*k)/tall;
		VERTEX=vec3(sin(theta)*r,y,-cos(theta)*r);
		edge=.72;
		dim=.79*near_top*k;
	}else{
		float rise=INSTANCE_CUSTOM.r;
		float phase=UV2.r+INSTANCE_CUSTOM.g;
		float coil=TIME*rise;
		float h=fract(phase+(still?.0:coil));
		float angle=UV2.g+(still?.0:TIME*.47)+h*1.22;
		float a=angle+UV.x*(1.32+UV2.r*.3);
		float y=h+(UV.x-.5)*.064;
		float r=.77+.074*sin(a*1.1+h);
		VERTEX=vec3(sin(a)*r,y+UV.y*.0044,-cos(a)*r);
		float open=smoothstep(.0,.13,y)*(1.-smoothstep(.78,.98,y));
		float tip=smoothstep(.0,.25,UV.x)*(1.-smoothstep(.66,1.,UV.x));
		float range=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
		dim=open*tip*(1.-smoothstep(58.,104.,range));
		if(economy&&UV2.r>.61)dim=0.;
		edge=UV2.r;
	}
}
void fragment(){
	ALBEDO=mix(vec3(.64,.96,.90),vec3(1.,.89,.66),edge);
	ALPHA=.60*dim;
}
