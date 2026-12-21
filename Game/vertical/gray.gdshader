shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture,filter_linear,repeat_disable;
uniform float stress;
void fragment(){
 vec3 src=textureLod(scene,SCREEN_UV,0.).rgb;
 vec2 p=(SCREEN_UV-.5)*vec2(1.16,1.);
 float edge=smoothstep(.045,.68-.23*stress,length(p));
 float gray=dot(src,vec3(.24,.64,.12));
 vec3 faded=mix(src,vec3(gray*.93,gray*.97,gray),stress*(.64+.33*edge));
 COLOR=vec4(faded*(1.-stress*(.38+.8*edge)),1.);
}
