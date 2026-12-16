shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float phase = 0.;
uniform float heat = 1.;
void fragment() {
 float x = UV.y;
 float ripple = sin(x*26.-phase*36.)*.055 + sin(x*44.-phase*61.)*.036;
 float radial = abs(UV.x*2.-1.+ripple*x);
 float radius = mix(.35,.62,smoothstep(.0,.19,x)) * (1.-.86*x) * (1.+ripple);
 float d=radial/max(.02,radius);
 float glow=exp(-d*d*1.6);
 float hot=exp(-d*d*9.)*(1.-smoothstep(.15,.83,x));
 vec3 flame=mix(vec3(1.,.62,.11),vec3(1.,.16,.025),smoothstep(.06,.83,x));
 ALBEDO=mix(flame,vec3(1.,.99,.79),hot);
 ALPHA=heat*clamp(glow+hot,.0,1.)*(1.-smoothstep(.5,1.,x));
}
