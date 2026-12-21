shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D ripples:filter_linear_mipmap,repeat_enable;
void fragment(){
 vec3 r=texture(ripples,vec2(UV.x*1.6,UV.y*.9-TIME*.26)).rgb;
 ALBEDO=mix(vec3(.29,.60,.75),vec3(.91,.98,1.),r.g);
 ALPHA=.68*smoothstep(.0,.16,min(UV.x,1.-UV.x))*smoothstep(.0,.14,UV.y);
}
