shader_type spatial;
// Nine photographed boards. Match the existing dark transverse joints even
// on the short pieces between gaps, rather than slicing boards at each bend.
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 st;
varying vec2 track;
varying vec3 u_axis;
varying vec3 v_axis;
varying float is_top;
void vertex() {
	vec3 ext = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	float count = max(1.,floor((ext.z-.01)/.56));
	st = vec2((VERTEX.z+.5)*count/9.,VERTEX.x*.91+.51);
	is_top = step(.91,NORMAL.y);
	if (is_top < .5) { st = (VERTEX*ext).xz/vec2(3.13,3.71)+VERTEX.y*ext.y*.24; }
	track = vec2(VERTEX.x, ext.x);
	u_axis = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz,0.)).xyz);
	v_axis = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz,0.)).xyz);
}
void fragment() {
	vec3 wood = texture(boards,st).rgb;
	vec2 slope = texture(relief,st).xy*2.-1.;
	float from_rail = abs(abs(track.x)-.265)*track.y;
	float grease = 1.-smoothstep(.058,.24,from_rail);
	float edge = smoothstep(.40,.50,abs(track.x));
	vec3 tint = mix(vec3(1.12,.99,.88),vec3(.52,.44,.40),grease*.88+edge*.37);
	ALBEDO = wood * tint + vec3(.024,.016,.008);
	NORMAL = normalize(NORMAL + (u_axis*slope.x - v_axis*slope.y)*.72*is_top);
	METALLIC = .02;
	ROUGHNESS = .81-.23*grease;
}
