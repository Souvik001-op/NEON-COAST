shader_type spatial;
render_mode unshaded, cull_disabled,depth_draw_never, fog_disabled;
uniform float rain;
uniform float night;
varying float fade;
void vertex(){
	vec3 offset=MODEL_MATRIX[3].xyz;
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 pos=mod(offset-eye+TIME*vec3(1.8,-18.0,.6),vec3(23.,13.,23.))-vec3(11.5,4.,11.5);
	fade = smoothstep(1.,2.,length(pos))*(1.-smoothstep(8.,11.,length(pos)))*step(.04,eye.y+pos.y);
	vec3 ribbon=INV_VIEW_MATRIX[0].xyz*VERTEX.x+vec3(-.10,1.,-.034)*VERTEX.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(eye+pos+ribbon,1.);
}
void fragment(){
	ALBEDO=mix(vec3(.79,.9,.94),vec3(.64,.77,.98),night);
	ALPHA=.49*rain*fade*(1.-UV.y);
}
