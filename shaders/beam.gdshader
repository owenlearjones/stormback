shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.;
varying float t;
void vertex(){ t = clamp(.5 - VERTEX.y/60., 0., 1.); }
void fragment(){ ALBEDO = vec3(1.,.86,.55); ALPHA = power*.22*pow(1.-t,1.6)*pow(abs(dot(NORMAL,VIEW)),1.5); }
