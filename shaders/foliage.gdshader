shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float wt; uniform vec2 wind; uniform float bend = 1.0;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz;
	float k = VERTEX.y*VERTEX.y*.012*bend;
	float g = sin(wt*1.7+o.x*.21+o.z*.17)*.5+sin(wt*3.9+o.x)*.2;
	vec3 w = vec3(wind.x,0.,wind.y)*(1.+g*.6)+vec3(.35,0.,.2)*g;
	VERTEX += (inverse(mat3(MODEL_MATRIX))*w)*k;
}
void fragment(){
	// screen-door fade so trees never block the view of the player
	float near = smoothstep(4.7, 5.9, length(VERTEX));
	vec2 p = mod(floor(FRAGCOORD.xy), 4.);
	float th = fract(p.x*.5 + p.y*.25 + floor(p.x*.5)*.125 + floor(p.y*.5)*.3125) + .03;
	if (near < th) discard;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 1.;
}
