shader_type spatial;
render_mode unshaded, cull_disabled,depth_draw_never, fog_disabled;
void fragment(){
	vec2 uv = abs(UV*2.-1.);
	float d = dot(uv*uv,uv*uv);
	ALBEDO = vec3(.025,.022,.065);
	ALPHA = (1.-smoothstep(.04,.97,d))*.55;
}
