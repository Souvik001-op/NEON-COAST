shader_type spatial;
render_mode specular_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 disc;
uniform vec3 sky_tint : source_color;
uniform float sunset;
uniform float rain;
uniform float night;
uniform bool simple;
varying vec3 world;
varying vec2 lane;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 width=MODEL_MATRIX[0].xz;
	vec2 depth=MODEL_MATRIX[2].xz;
	vec2 local=world.xz-MODEL_MATRIX[3].xz;
	bool across=length(width)>length(depth);
	vec2 right=normalize(across?depth:width);
	lane=vec2(dot(local,right),dot(world.xz,vec2(-right.y,right.x)));
}
void fragment(){
	vec2 noise=texture(field,world.xz*.061).rg-.5;
	vec2 mottling=texture(field,world.xz*.0012).gr-.5;
	float wear=abs(abs(mod(lane.x,4.)-2.)-.77);
	float track=(1.-smoothstep(.04,.58,wear))*(1.-smoothstep(24.,62.,length(VERTEX)));
	float seams=1.-smoothstep(.0,.075,abs(mod(lane.x+.09,4.)-.09));
	float g=1.+.225*noise.x+.115*mottling.y-.083*track-.12*seams;
	if(!simple){
		float patch=texture(field,world.xz*.004).r;
		g+=.09*(smoothstep(.69,.74,patch)-.32);
		g-=.19*(1.-smoothstep(.005,.048,abs(mod(lane.y+.09*mottling.y,19.)-.1)));
	}
	vec3 view=normalize(world-CAMERA_POSITION_WORLD);
	float grazing=pow(1.-clamp(-view.y,0.,1.),3.);
	float sparkle=pow(max(0.,dot(normalize(view.xz),normalize(disc.xz))),22.);
	float pool=smoothstep(-.31,.21,mottling.x+noise.y*.27)*rain;
	float gloss=(.036+.37*rain+.19*pool)*grazing;
	vec3 asphalt=vec3(.288,.304,.338)*(1.-rain*.38);
	ALBEDO=asphalt*g;
	EMISSION=sky_tint*gloss+vec3(1.,.61,.255)*sparkle*sunset*(1.-.87*rain)*(.42+noise.x*.23)*grazing;
	if (rain>.001){
		// Broken ribbons of reflected window light stretch down wet streets.
		float smear=texture(field,vec2(lane.x*.007,lane.y*.00022)+.002*noise).r;
		vec3 neon=mix(vec3(.13,.59,.89),vec3(1.,.39,.24),smoothstep(.35,.69,mottling.y));
		EMISSION+=neon*pow(smear,3.)*rain*(.086+night*.54)*(.7+.3*grazing);
	}
	ROUGHNESS=.97-rain*.55;
}
