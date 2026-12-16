shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap;
uniform vec3 haze;
uniform float snowline=1080.;
uniform float light=1.;
uniform vec3 sun;
uniform float wet=0.;
uniform float parade=0.;
uniform float aurora=0.;
uniform vec3 parade_sun=vec3(0.,.13,-1.);
varying vec3 p;
varying float altitude;
varying vec3 norm;
void vertex(){
 altitude=VERTEX.y;
 VERTEX.y=max(0.,VERTEX.y);
 norm=NORMAL;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 uv=p.xz;
 vec3 eye=CAMERA_POSITION_WORLD-p;
 float d=length(eye);
 vec3 v=normalize(eye);
 vec3 col;
 float n=texture(grit,uv/22400.).r*.47+texture(grit,uv/7200.).g*.31+texture(grit,uv/1500.).b*.22;
 if(altitude<.5){
  vec2 st=vec2(uv.x+uv.y*.4,uv.y*3.2)/16300.;
  vec3 a=texture(grit,st+TIME*.00074).rgb;
  vec3 b=texture(grit,st*3.9-TIME*.00124).bgr;
  vec3 wave=normalize(vec3((a.x+b.z-1.)*.28,1.,(a.y+b.x-1.)*.31));
  float glint=pow(max(0.,dot(reflect(-v,wave),normalize(sun))),74.);
  float shallow=smoothstep(-350.,-12.,altitude+21.*n);
  col=mix(vec3(.013,.149,.255),vec3(.06,.625,.62),shallow*shallow);
  col+=vec3(.28,.38,.42)*pow(1.-max(v.y,0.),3.);
  col+=.048*(a.b+b.g-1.)+glint*.84;
  col=mix(col,vec3(.84,.98,1.),.82*smoothstep(-18.,0.,altitude+a.r*8.));
 }else{
  float stone=smoothstep(.41,.83,1.-normalize(norm).y+n*.33+altitude*.00016);
  vec3 green=mix(vec3(.034,.176,.12),vec3(.37,.52,.24),n);
  col=mix(green,vec3(.50,.48,.45),stone);
  col=mix(vec3(.88,.79,.58),col,smoothstep(7.,47.,altitude+n*18.));
  col=mix(col,vec3(.98,.99,1.),smoothstep(snowline-80.,snowline+60.,altitude+n*160.));
  col*=(.50+max(dot(normalize(norm),normalize(sun)),0.)*.78)*(.65+n*.72);
 }
 float fog=1.-exp(-d*d*.000000008-d*(.000032+wet*.00012));
 vec3 out_col=mix(max(vec3(0.),col)*light,haze,fog);
 if(parade>.0){
  vec3 evening=mix(col*vec3(.83,.58,.51),vec3(.91,.58,.39),fog);
  if(altitude<.5){
   float glimmer=pow(max(dot(normalize(-v.xz),normalize(parade_sun.xz)),0.),62.);
   evening+=glimmer*vec3(1.,.54,.17)*(.28+n*.96);
  }
  out_col=mix(out_col,evening,parade);
 }
 if(altitude<.5)out_col+=vec3(.01,.19,.16)*aurora*n;
 ALBEDO=out_col;
}
