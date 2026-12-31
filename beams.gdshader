shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float power;
uniform float wet;
uniform bool rear;
void fragment(){
	float t=rear ? UV.y : 1.-UV.y;
	float x=abs(UV.x-.5)*2.;
	float centre=rear ? .38 : .12+.17*t;
	float width=rear ? .13+.18*t : .17+.46*t;
	float soft=1.-smoothstep(.01,width,abs(x-centre));
	float fade=smoothstep(0.,.084,t)*(1.-smoothstep(.065,1.,t));
	ALBEDO=rear ? vec3(1.,.066,.12) : vec3(1.,.84,.59);
	ALPHA=soft*fade*(rear ? (.058+.24*wet) : (.21+.1*wet))*power;
}
