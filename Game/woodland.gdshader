shader_type spatial;
render_mode cull_disabled,unshaded,depth_prepass_alpha;
uniform sampler2D tree:filter_linear_mipmap;
uniform vec3 leaf;
uniform float lighting;

varying float variant;
varying float fade;
varying float fog;
uniform float limit;
uniform vec3 haze;
void vertex(){
 vec3 center=MODEL_MATRIX[3].xyz;
 variant=fract(dot(center.xz,vec2(.3357,.723)));
 vec3 up=vec3(0.,1.,0.);
 vec3 right=normalize(cross(up,normalize(CAMERA_POSITION_WORLD-center))+vec3(.00001,0.,0.));
 vec3 offset=right*VERTEX.x*length(MODEL_MATRIX[0].xyz)+up*VERTEX.y*length(MODEL_MATRIX[1].xyz);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(center+offset,1.);
 float distance_to_tree=length(CAMERA_POSITION_WORLD-center);
 fade=1.-smoothstep(limit*.65,limit,distance_to_tree);
 fog=1.-exp(-distance_to_tree*(.000078+distance_to_tree*.000000012));
}
void fragment(){
 vec4 sprite=texture(tree,vec2(UV.x*.5+.5*step(.5,variant),UV.y));
 vec3 crown=leaf*(.38+1.1*sprite.r)*(.66+.5*variant);
 ALBEDO=mix(crown*lighting,haze,fog);
 ALPHA=sprite.a*fade;
 ALPHA_SCISSOR_THRESHOLD=.32;
}
