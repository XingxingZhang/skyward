shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D bank:filter_linear_mipmap;
uniform vec3 upper;
uniform vec3 lower;
varying float range_fade;
void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 float dist=length(CAMERA_POSITION_WORLD-origin);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-origin);
 vec3 across=normalize(cross(vec3(0.,1.,0.),eye));
 vec3 vertical=cross(eye,across);
 float width=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(across*width,0.),vec4(vertical*length(MODEL_MATRIX[1].xyz),0.),vec4(eye,0.),vec4(origin,1.));
 range_fade=smoothstep(.08,.48,dist/width)*(1.-smoothstep(6500.,14400.,dist));
}
void fragment(){
 vec4 mist=texture(bank,UV);
 ALBEDO=mix(lower,upper,smoothstep(.24,.92,mist.r));
 ALPHA=mist.a*.78*range_fade;
}
