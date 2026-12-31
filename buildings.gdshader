shader_type spatial;
render_mode unshaded;
uniform float night;
uniform vec3 horizon : source_color;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float blend=clamp(.25+pos.y*.009,.25,.7);
	vec3 glass=mix(vec3(.15,.24,.36),horizon,blend*.63);
	float blind=step(.95,fract(pos.y*3.1))*.13;
	vec3 bulb=COLOR.rgb*(.93-blind);
	ALBEDO=mix(glass,bulb,night);
}
