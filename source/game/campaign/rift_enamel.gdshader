shader_type spatial;
// Horizontal paint chips and vertical oxide blooms. The edge distance is taken
// in metres along the face so long girders never acquire stretched scratches.
uniform vec4 paint : source_color;
uniform int climate;
uniform bool bare;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying vec3 position_in_panel;
varying vec3 full;
varying vec3 omit;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	full=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	position_in_panel = VERTEX;
	omit=abs(NORMAL);
	n=normalize((MODEL_MATRIX*vec4(NORMAL/full,0.)).xyz);
}
void fragment() {
	vec3 meter = (.5-abs(position_in_panel))*full + omit*1.5;
	float margin = min(meter.x,min(meter.y,meter.z));
	vec2 st = (abs(n.x)>abs(n.z)) ? p.zy : p.xy;
	st=mix(st,p.xz,step(.76,abs(n.y)));
	float grain1=texture(grain,st*.36).g;
	float weather=texture(grain,st*vec2(.26,.057)).g;
	float spot=grain1*.32+weather*.68;
	float rust=smoothstep(.365,.545,spot);
	float wide=clamp(fwidth(margin),.001,.15);
	float rim=(1.-smoothstep(.006,.015+wide,margin))*clamp(.028/wide,0.,1.);
	float chip=rim*smoothstep(.115,.42,weather+.26*grain1);
	vec3 hue=paint.rgb*(.78+.61*grain1);
	float wetness=.0;
	if(climate==2){
		float frost=smoothstep(.329,.56,spot+.16*max(0.,n.y)-.05);
		hue=mix(hue,vec3(.62,.71,.78),frost*.31+chip*.38);
	} else {
		vec3 stain= climate==0 ? vec3(.16,.071,.035) : vec3(.166,.053,.023);
		hue=mix(hue,stain,rust*(bare?.34:.65));
		hue=mix(hue,vec3(.47,.50,.53),chip*.62);
		if(climate==0){
			wetness=.21+.08*weather;
			float ring=.26+.74*max(.0,1.-abs(n.y-.55)*1.63);
			float grazing=1.-clamp(dot(VIEW,NORMAL),0.,1.);
			float pool=.42+.58*smoothstep(-.93,.88,cos(p.z*.93)+sin(p.x*.41));
			EMISSION=vec3(.52,.82,1.)*(.102*ring*pool+.099*grazing+.11*rim);
		}
	}
	ALBEDO=hue;
	ROUGHNESS=clamp((bare?.43:.62)+rust*.18-wetness-chip*.16,.19,.84);
	METALLIC=clamp((bare?.52:.25)+chip*.28-rust*.17,.0,.71);
}
