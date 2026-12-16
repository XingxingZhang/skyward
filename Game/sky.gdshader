shader_type sky;
uniform sampler2D pano:source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 tint=vec3(1.);
uniform float offset=0.;
uniform float motion=0.;
uniform vec3 sun=vec3(0.7,0.09,0.7);
uniform vec3 glow=vec3(1.0,0.4,0.1);
uniform float night=0.;
uniform float parade=0.;
uniform float aurora=0.;
uniform vec3 parade_sun=vec3(.24,.15,-1.);
float hash(vec2 p){
 return fract(sin(dot(p,vec2(137.1,83.97)))*42678.26);
}
void sky(){
 vec3 d=EYEDIR;
 vec2 uv=vec2(atan(d.z,d.x)/6.283185+.5+offset,acos(clamp(d.y,-1.,1.))/3.14159);
 vec3 col=texture(pano,uv+vec2(motion,0.)).rgb;
 float spot=max(dot(d,normalize(sun)),0.);
 col=col*tint+glow*(pow(spot,54.)*.29+pow(spot,900.)*.53+pow(spot,42000.)*3.);
 vec2 cell=uv*vec2(1800.,900.);
 float star=smoothstep(.996,.9999,hash(floor(cell)))*smoothstep(.45,.0,length(fract(cell)-.5));
 col+=night*vec3(star)*smoothstep(.015,.28,d.y);
 if(parade>.0){
  float arc=clamp(d.y*1.54,.0,1.);
  float halo=max(dot(d,parade_sun),.0);
  vec3 sunset=mix(vec3(1.,.55,.24),vec3(.24,.37,.61),pow(arc,.68));
  sunset+=pow(halo,9.)*vec3(.49,.22,.075)+pow(halo,720.)*vec3(.76,.46,.12);
  sunset+=smoothstep(.99979,.99991,halo)*vec3(3.3,2.5,1.9);
  sunset*=.71+.37*col;
  col=mix(col,sunset,parade);
 }
 if(aurora>.0){
  float a=uv.x*6.283185;
  float curtain=.185+.052*sin(a*6.0)+.032*sin(14.*a)+.015*sin(39.*a);
  float ray=.65+.2*sin(156.*a)+.12*sin(97.*a)+.06*cos(311.*a);
  float f=d.y-curtain;
  vec3 hue=mix(vec3(.04,.85,.61),vec3(.41,.18,.94),smoothstep(-.02,.23,f));
  col+=hue*aurora*ray*smoothstep(-.07,.01,f)*exp(-max(f,0.)*6.);
  col+=vec3(.03,.18,.27)*exp(-abs(f+.05)*15.)*aurora;
 }
 COLOR=col;
}
