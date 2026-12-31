shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 mid_sky : source_color;
uniform vec3 disc;
uniform float night;
uniform float sunset;
uniform float rain;
uniform float drift;
uniform sampler2D field : repeat_enable,filter_linear;
uniform bool simple;

float clouds(vec2 p) {
	vec2 a = texture(field, p).rg;
	float b = texture(field,p*2.35+0.73).r;
	float c = simple ? .5 : texture(field,p*6.8).g;
	return .52*a.r+.26*b+.14*c+.08*a.g;
}

void sky(){
	vec3 ray = EYEDIR;
	float y = max(ray.y,0.);
	float sun = length(ray-disc);
	float moon = length(ray+disc);
	vec3 base = mix(horizon,mid_sky,smoothstep(0.,.23,y));
	base = mix(base,zenith,smoothstep(.06,.68,y));
	float aureole = exp(-sun*4.3);
	float glow = exp(-sun*14.);
	float clear = 1.-rain*.91;
	base += vec3(1.,.57,.19)*clear*(aureole*(.13+sunset*.49)+.42*glow);
	float disk = (1.-smoothstep(.057,.060,sun))*smoothstep(-.012,.009,ray.y);
	base = mix(base, mix(vec3(1.,.64,.25),vec3(1.,.995,.78),smoothstep(.015,.145,y)), disk*clear);
	// Sparse stars, a cool moon and a slightly brighter halo near the horizon.
	vec2 grid = ray.xz/(1.+y)*138.;
	float id = texture(field,(floor(grid)+.5)/256.).g;
	float star = (1.-smoothstep(.02,.15,length(fract(grid)-.5)))*step(.961,id);
	base += night*clear*(vec3(.73,.86,1.)*star*smoothstep(.045,.28,y)
		+vec3(.57,.77,1.)*(.29*exp(-moon*9.)+.9*(1.-smoothstep(.031,.033,moon))));
	// Project a pair of sheared cloud banks over the whole dome.
	vec2 uv = ray.xz/(y+.028)*vec2(.007,.023);
	uv += vec2(drift,drift*.22);
	uv.y += .0012*sin(uv.x*132.);
	float density = clouds(uv);
	float cover = smoothstep(.49-.24*rain,.73-.18*rain,density);
	vec3 tint = mix(mix(vec3(.93,.972,1.),vec3(1.,.74,.57),sunset),vec3(.23,.26,.42),night);
	vec3 cloud = mix(tint,mix(zenith,mid_sky,.56),smoothstep(.55,.81,density)*.88);
	cloud = mix(cloud,mix(vec3(.3,.35,.43),vec3(.09,.12,.2),night),rain*.7);
	float edge = smoothstep(.40,.56,density)*(1.-smoothstep(.56,.72,density));
	cloud += vec3(1.,.55,.27)*aureole*edge*.52*clear;
	base = mix(base,cloud,cover*smoothstep(.015,.092,y)*(.68+rain*.24));
	COLOR = base;
}
