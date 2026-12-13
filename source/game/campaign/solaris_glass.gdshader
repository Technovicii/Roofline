shader_type spatial;
// Braced mirror field. Front glass catches an angular panorama and its
// inverted dust horizon, backs carry rolled vertical reinforcement.
global uniform bool roofline_low_spec;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 panel;
varying vec3 face;
varying vec3 local_eye;
varying vec3 realnormal;
varying float phase;
void vertex(){
	panel=VERTEX.xy+.5;
	face=NORMAL;
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_eye=CAMERA_POSITION_WORLD-world;
	realnormal=normalize(MODEL_MATRIX[2].xyz);
	phase=fract(dot(MODEL_MATRIX[3].xyz,vec3(.2237,.431,.063)));
}
float seam(float x){
	float a=fwidth(x);
	return (1.-smoothstep(.0,.011+.78*a,abs(fract(x+.5)-.5)))*(1.-smoothstep(.24,.71,a));
}
void fragment(){
	vec2 margin=min(panel,1.-panel);
	float h=min(margin.x,margin.y*.75);
	float lip=1.-smoothstep(.008,.024,h);
	float frame=max(seam(panel.x*4.),seam(panel.y*3.));
	float back=1.-step(.85,face.z);
	float n=texture(grit,panel*vec2(1.9,1.4)+phase).g;
	vec3 eye=normalize(local_eye);
	vec3 reflected=reflect(-eye,realnormal);
	float ridge=.014*sin(reflected.x*48.)+.026*sin(reflected.z*18.);
	float horizon=1.-smoothstep(.0,.25,abs(reflected.y-ridge));
	vec3 blue=mix(vec3(.53,.679,.82),vec3(.098,.27,.438),smoothstep(.04,.64,reflected.y));
	vec3 gold=mix(vec3(.53,.28,.13),vec3(.91,.56,.34),horizon);
	vec3 sky=mix(gold,blue,smoothstep(-.017,.042,reflected.y-ridge));
	sky+=vec3(.45,.18,.091)*horizon;
	float disc=clamp(dot(reflected,normalize(vec3(-.393,.258,-.883))),0.,1.);
	float sun=pow(disc,87.)*.47;
	vec3 front=sky*(.90+.12*phase+.11*n);
	front+=vec3(1.,.66,.28)*sun;
	front*=1.-.44*frame;
	vec3 brace=mix(vec3(.151,.246,.336),vec3(.279,.389,.441),n);
	if(!roofline_low_spec){
		brace*=1.-seam(panel.x*8.)*.32;
		brace+=vec3(.178,.172,.156)*max(seam((panel.x+panel.y)*.5),seam((panel.x-panel.y)*.5));
	}
	vec3 color=mix(front,brace,back);
	ALBEDO=mix(color,vec3(.075,.107,.154),lip);
	ROUGHNESS=mix(.165,.54,max(back,lip));
	METALLIC=mix(.68,.38,back);
	EMISSION=mix(front*.39,vec3(.021,.036,.058),max(back,lip));
}
