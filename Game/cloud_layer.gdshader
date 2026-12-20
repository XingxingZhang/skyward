shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// Local cloud volumes are integrated only over the visible atmospheric slab.
// The transparent quad sits behind the flight HUD and never writes depth.
uniform sampler2D noise_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_tex:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 lit;
uniform vec3 shadow_tint;
uniform vec3 sun;
uniform float seconds;
uniform float storm;
const int samples=12;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
float density(vec3 p){
 vec2 coord=(p.xz-vec2(seconds*12.,0.))/15360.;
 vec3 cell=textureLod(noise_map,coord,0.).rgb;
 float shape=cell.r+.23*(cell.g-.5)+.14*storm;
 float h=(p.y-1880.)/920.;
 float edge=abs(h-.45)*1.04;
 vec3 n=textureLod(noise_map,p.xz/2870.+vec2(h*.11,h*.19)-seconds*.004,1.).rgb;
 return smoothstep(.57,.95,shape+.21*n.g+.12*n.b-edge*.64)*smoothstep(0.,.15,h)*(1.-smoothstep(.61,1.,h));
}
void fragment(){
 float depth=textureLod(depth_tex,SCREEN_UV,0.).r;
 vec3 ndc=vec3(SCREEN_UV,depth)*2.-1.;
 vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.);
 vec3 ray=normalize((INV_VIEW_MATRIX*vec4(view.xyz,0.)).xyz);
 float distance_to_surface=length(view.xyz)/max(.000001,view.w);
 float y=CAMERA_POSITION_WORLD.y;
 float slope=abs(ray.y)>.001?ray.y:.001;
 float a=(1880.-y)/slope;
 float b=(2800.-y)/slope;
 float start=max(0.,min(a,b));
 float end=min(min(10500.,distance_to_surface),max(a,b));
 vec3 sum=vec3(0.);
 float trans=1.;
 if(end>start){
  float step_len=min(620.,(end-start)/float(samples));
  float jitter=.45+.10*fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
  for(int i=0;i<samples;i++){
   if(trans<.04)break;
   float at=start+(float(i)+jitter)*step_len;
   vec3 sample_pos=CAMERA_POSITION_WORLD+ray*at;
   float mass=density(sample_pos);
   if(mass>.012){
    float h=smoothstep(1850.,2680.,sample_pos.y);
    float rim=pow(max(0.,dot(ray,normalize(sun))),8.);
    float scatter=clamp(.64*h+(1.-mass)*.38+rim*.38,0.,1.);
    float absorb=(1.-exp(-mass*step_len*.004))*(1.-smoothstep(6200.,10500.,at));
    sum+=trans*absorb*mix(shadow_tint,lit,scatter);
    trans*=1.-absorb;
   }
  }
 }
 ALBEDO=sum/max(.0001,1.-trans);
 ALPHA=(1.-trans)*.86;
}
