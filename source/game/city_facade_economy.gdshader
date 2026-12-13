shader_type spatial;
// Bay coordinates, height shading and building identity are calculated at
// the corners of the box. Keep the skyline's pattern of occupied windows;
// one cell hash replaces the weather, blinds and trim of the full shader.
varying vec2 bay;
varying vec2 edge;
varying vec2 seed;
varying float shade;
void vertex(){
	float wide=abs(NORMAL.x)>.5 ? length(MODEL_MATRIX[2].xyz) : length(MODEL_MATRIX[0].xyz);
	float h=length(MODEL_MATRIX[1].xyz);
	float x=abs(NORMAL.x)>.5 ? VERTEX.z : VERTEX.x;
	float across=(x+.5)*wide;
	float down=(.5-VERTEX.y)*h;
	float panes=floor(wide/(abs(COLOR.a-.5)<.1 ? 2.0 : 3.02)+.5);
	bay=vec2((across-.45)*panes/(wide-.90),(down-1.22)/3.36);
	edge=vec2(x,VERTEX.y);
	seed=fract(MODEL_MATRIX[3].xz*.412)*71.0+NORMAL.xz;
	shade=.52+.48*(VERTEX.y+.5);
}
void fragment(){
	vec2 cell=floor(bay)+seed;
	vec3 h=fract(cell.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	float light=fract((h.x+h.y)*h.z);
	vec2 a=abs(fract(bay)-.5);
	vec2 aa=clamp(fwidth(bay)*.5,vec2(.002),vec2(.39));
	vec2 frame=vec2(.42,.30);
	vec2 aperture=1.-smoothstep(frame-aa,frame+aa,a);
	float window=aperture.x*aperture.y*step(0.,bay.y)*step(max(abs(edge.x),abs(edge.y)),.485);
	vec3 glaze=vec3(.12,.20,.255)*(.8+.65*light);
	ALBEDO=mix(COLOR.rgb,glaze,window)*shade;
	EMISSION=vec3(.57,.354,.17)*step(.81,light)*window*shade;
	ROUGHNESS=.65;
}
