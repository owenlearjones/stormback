shader_type spatial;
// Lit by hand: browsers on Windows take over 10 s to compile a fully lit per-pixel shader.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform float wt; uniform float level; uniform float amp = 0.2;
uniform vec2 scroll; uniform vec2 tilt; uniform float storm;
uniform vec3 deep : source_color = vec3(0.03,0.22,0.33);
uniform vec3 shallow : source_color = vec3(0.16,0.66,0.66);
uniform float light = 1.0;
uniform vec3 sund = vec3(0.,1.,0.);
uniform vec3 sunc : source_color = vec3(1.);
uniform float sune = 1.0;
uniform vec3 amb : source_color = vec3(.6);
uniform float ambe = .5;
varying vec3 wp;
float waves(vec2 p){ p += scroll;
	return amp*(sin(p.x*.11+wt*.9)+.7*sin(p.y*.15-p.x*.05+wt*1.15)+.4*sin((p.x+p.y)*.31+wt*1.9)); }
void vertex(){
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y = level + waves(p) + dot(tilt,p);
	wp = vec3(p.x, VERTEX.y, p.y);
}
void fragment(){
	vec3 nn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (nn.z < 0.) nn = -nn;
	vec2 uv = wp.xz/256.0+.5;
	float g = texture(hmap, uv).r*8.0-6.0;
	float edge = max(abs(uv.x-.5),abs(uv.y-.5));
	g = mix(g, -6.0, smoothstep(.46,.5,edge));
	float d = wp.y - g;
	vec2 q = wp.xz+scroll;
	float wob = sin(q.x*1.3+wt*1.2)*sin(q.y*1.1-wt)*.5+.5*sin((q.x-q.y)*.6+wt*.7);
	float foam = 1.-smoothstep(.22,.34, d + wob*.13);
	float ring = (1.-smoothstep(.0,.06,abs(d-.95-.35*sin(wt*.8)+wob*.18)))*.45;
	float caps = smoothstep(.75,1.0,(wp.y-level)/max(amp,.01)/2.1)*(.15+storm*.6);
	vec3 col = mix(shallow, deep, smoothstep(.2,4.5,d));
	float fr = pow(1.-clamp(dot(nn,VIEW),0.,1.),4.);
	col = mix(col, vec3(.65,.82,.88)*mix(.3,1.,light), fr*.35);
	float f = clamp(foam+ring+caps,0.,1.);
	vec3 l = normalize((VIEW_MATRIX*vec4(sund,0.)).xyz);
	float spec = pow(max(dot(reflect(-l,nn),VIEW),0.),70.)*(1.-f);
	vec3 lit = amb*ambe + sunc*sune*max(dot(nn,l),0.);
	ALBEDO = mix(col, vec3(.93,.98,.97), f)*lit + sunc*sune*spec*.55;
	ALPHA = mix(mix(.55,.95,smoothstep(.0,3.,d)), .95, f);
}
