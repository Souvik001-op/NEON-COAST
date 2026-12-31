shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 disc;
uniform vec3 sky_color : source_color;
uniform vec3 upper : source_color;
uniform float daylight;
uniform float rain;
uniform float night;
uniform bool simple;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Keep the beach at sea level and drop three metres into the shipping channel.
	// Lift a narrow shelf just above the wet-sand strip. The sea farther
	// offshore stays at the original waterline for the boats.
	VERTEX.y += .165*smoothstep(-78.,-58.,world.x)-3.115*smoothstep(-45.,-17.,world.x);
	world.y = VERTEX.y+MODEL_MATRIX[3].y;
}
void fragment(){
	vec2 p = world.xz;
	vec3 view = normalize(world-CAMERA_POSITION_WORLD);
	float d = max(0.,-52.-p.x);
	float wave = sin(.19*p.y+TIME)*.64+sin(.63*p.y-TIME*.71)*.26;
	vec2 n = texture(field,p*vec2(.008,.002)+vec2(TIME*.003,.0009*TIME)).rg-.5;
	vec2 m = texture(field,p.yx*vec2(.022,.008)-vec2(TIME*.005,0.)+n*.004).gr-.5;
	vec2 ripple = .75*n+.58*m;
	if (!simple) ripple += (texture(field,p*.045+TIME*.004).rg-.5)*.34;
	float tide = -52.-p.x+1.13*sin(TIME*.84)+wave+n.x*.67;
	bool coast = p.x < -40. && ((p.y>=-325. && p.y<190.) || (p.y>302. && p.y<=393.));
	if(coast && tide<0.){discard;}
	float shallow = (1.-smoothstep(2.,34.,d+3.*wave))*step(p.x,-40.);
	vec3 normal = normalize(vec3(ripple.x*(.27+.15*rain),1.,ripple.y*(.24+.19*rain)));
	vec3 reflected = reflect(view,normal);
	float facing = pow(1.-clamp(-dot(view,normal),0.,1.),4.);
	vec3 body = mix(vec3(.035,.29,.39),vec3(.18,.76,.68),shallow);
	vec3 haze = mix(sky_color,upper,smoothstep(.0,.62,reflected.y));
	vec3 sea = mix(body*(.28+.72*daylight)*(1.-rain*.46),haze,.11+.51*facing);
	float spec = max(0.,dot(reflected,mix(disc,-disc,step(.5,night))));
	float trail = .29*pow(spec,55.)+1.3*pow(spec,580.);
	sea += mix(vec3(1.,.66,.31),vec3(.42,.60,.93),night)*trail*(1.-rain*.94);
	sea += (.6*m.x+.4*n.y)*vec3(.094,.16,.16)*daylight;
	float foam = 1.-smoothstep(.03,.96,abs(tide-.19+m.x*.36));
	foam += (1.-smoothstep(.06,.58,abs(tide-5.1)))*smoothstep(-.28,.12,n.x);
	sea = mix(sea,vec3(.8,.95,.96)*(.35+.65*daylight),coast ? clamp(foam*(.82+m.x*.54),0.,1.) : 0.);
	ALBEDO = sea;
}
