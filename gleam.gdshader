shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float night;
uniform float rain;
uniform bool billboard;
void vertex(){
	if (billboard){
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
	}
}
void fragment(){
	float radius = length(UV*2.-1.);
	float glow = pow(max(0.,1.-radius),billboard ? 3.5 : 1.9);
	ALBEDO = vec3(1.0,.72,.43);
	ALPHA = glow*night*(billboard ? .78 : .25+.18*rain);
}
