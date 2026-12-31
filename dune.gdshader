shader_type spatial;
render_mode specular_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
varying vec2 shore;
void vertex(){
	shore=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 n=texture(field,shore*.0022).rg-.5;
	float sand=texture(field,shore*.084).r-.5;
	float wet=1.-smoothstep(-53.,-43.,shore.x+.95*n.x);
	float ridge=sin(shore.x*8.+n.x*12.+.33*shore.y);
	vec3 tint=mix(vec3(.91,.754,.54),vec3(.59,.444,.34),wet);
	ALBEDO=tint*(1.+.16*sand+.075*n.y+.021*ridge);
	ROUGHNESS=.9;
}
