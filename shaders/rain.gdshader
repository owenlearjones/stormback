shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float wt; uniform float amount; uniform vec2 wind; uniform vec3 cam;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 vel = vec3(wind.x*7., -26., wind.y*7.);
	vec3 p = o + vel*wt;
	p = mod(p-cam+vec3(16.,10.,16.), vec3(32.,20.,32.))-vec3(16.,10.,16.)+cam;
	vec3 along = normalize(vel);
	vec3 side = normalize(cross(along, cam-p+vec3(.001)));
	vec3 w = p + along*VERTEX.y*.75 + side*VERTEX.x*.014;
	if (fract(o.x*7.3+o.z*3.1) > amount) w = vec3(0.,-900.,0.);
	VERTEX = (inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
}
void fragment(){ ALBEDO=vec3(.72,.82,.92); ALPHA=.34; }
