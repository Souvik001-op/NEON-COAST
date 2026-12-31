shader_type spatial;
render_mode unshaded,cull_back;
uniform vec3 light_dir;
uniform vec3 ambient;
uniform vec3 key;
varying vec3 tint;
void vertex(){
	vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
	float sun=max(0.,dot(n,light_dir));
	tint=COLOR.rgb*(ambient*(.85+.11*n.y+.05*n.x)+key*sun);
}
void fragment(){
	ALBEDO=tint;
}
