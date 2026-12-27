shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 top : source_color; uniform vec3 hor : source_color; uniform vec3 sunc : source_color;
uniform vec3 sund; uniform vec3 moond; uniform float stars; uniform float cloud = .4; uniform float wt; uniform float flash;
varying vec3 dir;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ dir = VERTEX; }
void fragment(){
	vec3 d = normalize(dir);
	float y = max(d.y,0.);
	vec3 col = mix(hor, top, pow(y,.55));
	float s = max(dot(d,normalize(sund)),0.);
	col += sunc*(pow(s,8.)*.22 + pow(s,90.)*.35);
	col = mix(col, sunc*1.3+.2, smoothstep(.9975,.9982,s));
	float m = max(dot(d,normalize(moond)),0.);
	col = mix(col, vec3(.85,.9,1.), smoothstep(.9982,.9986,m)*stars);
	vec2 sp = d.xz/(abs(d.y)+.25)*42.;
	float st = step(.985,h(floor(sp)))*(1.-smoothstep(.0,.32,length(fract(sp)-.5)));
	col += st*stars*(1.-cloud)*smoothstep(.02,.2,d.y);
	vec2 cp = d.xz/(y+.34)*2.1+vec2(wt*.012,wt*.006);
	float n = vn(cp)*.6+vn(cp*2.3+7.)*.28+vn(cp*5.1)*.12;
	float cl = smoothstep(.72-cloud*.62,.82-cloud*.5,n)*smoothstep(.02,.22,d.y);
	float day = clamp(dot(hor, vec3(.4)), 0., 1.);
	vec3 cc = mix(hor*(1.-cloud*.3), vec3(1.), .85*day*(1.-smoothstep(.45,.95,cloud)));
	cc += sunc*pow(s,6.)*.25;
	col = mix(col, cc, cl*.85);
	ALBEDO = col + flash*vec3(.5,.55,.7);
}
