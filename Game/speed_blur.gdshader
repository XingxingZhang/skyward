shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform float amount;
void fragment(){
 vec2 dir=SCREEN_UV-vec2(.5);
 float strength=smoothstep(.26,.68,length(dir))*amount;
 vec2 step_uv=dir*.0048*strength;
 vec3 rgb=texture(scene,SCREEN_UV).rgb*.34;
 for(int j=1;j<=4;j++)rgb+=texture(scene,SCREEN_UV-step_uv*float(j)).rgb*.165;
 COLOR=vec4(rgb,1.);
}
