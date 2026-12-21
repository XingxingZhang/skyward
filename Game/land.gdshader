shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
#include "res://landscape.gdshaderinc"
uniform sampler2D rock : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cliffs : repeat_enable,filter_linear_mipmap;
uniform sampler2D turf : repeat_enable,filter_linear_mipmap;


void vertex(){
 vec2 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 ivec2 ij=ivec2(mod(round(pos/20.)+768.,1536.));
 vec2 code=texelFetch(relief,ij,0).rg;
 float altitude=dot(round(code*255.),vec2(256.,1.))*.05-768.;
 VERTEX.y=altitude;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 to_eye=CAMERA_POSITION_WORLD-p;
 float d=max(1.,length(to_eye));
 vec3 eye=to_eye/d;
 vec2 uv=atlas(p.xz);
 vec4 l=texture(baked,uv);
 vec2 grad=texture(relief,uv).ba*2.-1.;
 vec3 N=normalize(vec3(grad.x,sqrt(max(.001,1.-dot(grad,grad))),grad.y));
 vec3 w=texture(weather_map,p.xz/2900.+vec2(.2,.15)).rgb;
 vec2 ground=p.xz+36.*(w.xy-.5);
 vec3 m=texture(weather_map,ground/675.).rgb;
 vec2 slope=vec2(ground.x+ground.y*.71,(ground.x-ground.y)*.27-p.y*1.4);
 vec4 stone=texture(rock,slope/364.);
 vec3 layer=texture(cliffs,slope/vec2(760.,412.)+.07*m.xy).rgb;
 vec3 grass=texture(turf,ground/316.).rgb;
 vec3 coast=texture(coasts,ground/263.).rgb;
 if(detail>0){
  vec2 plane=vec2(p.x*.82-p.z,-p.y*1.15+.11*p.z);
  vec4 detail_rock=texture(rock,plane/89.);
  stone=mix(stone,detail_rock,.39*(1.-smoothstep(700.,5800.,d)));
  grass=mix(grass,texture(turf,p.xz/67.).rgb,.46*(1.-smoothstep(150.,3200.,d)));
 }
 if(detail>=2 && d<1400.){
  float near=1.-smoothstep(230.,1350.,d);
  stone=mix(stone,texture(rock,slope/29.),near*.44);
  grass=mix(grass,texture(turf,p.xz/19.).rgb,near*.38);
  coast=mix(coast,texture(coasts,p.xz/18.).rgb,.57*near);
 }
 float wear=(stone.b-.5)*.17+(m.y-.5)*.29+(w.y-.5)*.21;
 float steep=1.-N.y;
 float cliff=smoothstep(.29,.69,steep+wear+.00007*p.y+arctic*.18);
 float beach=(1.-smoothstep(7.,35.,p.y+8.*(m.y-.5)))*(1.-smoothstep(.12,.44,steep));
 float line=430.+190.*(w.r-.5)+100.*(m.b-.5)+210.*wear+150.*N.x;
 float snow=arctic*smoothstep(line-78.,line+63.,p.y+coast.g*73.)*(1.-smoothstep(.33,.66,steep+wear*.7));
 if(winter_pass){
  snow=smoothstep(-.07,.045,p.y*.007+.055*m.g)*(1.-smoothstep(.13,.49,steep+wear));
  cliff=max(cliff,smoothstep(.10,.37,steep));
 }
 float ice=arctic*smoothstep(970.,1430.,p.y)*(1.-smoothstep(.38,.68,steep));
 float glacier=arctic*smoothstep(.54,.86,w.b+.18*m.x)*smoothstep(205.,680.,p.y)*(1.-smoothstep(.19,.58,steep));
 snow=max(max(ice,glacier),snow);
 snow=max(snow,arctic*smoothstep(610.,1100.,p.y)*.45);
 float canopy=clamp(.21+1.25*(w.x-.32)+.8*(grass.b-.5)+.28*(m.y-.5),0.,1.);
 float crown=texture(weather_map,p.xz/1650.).b;
 float grooves=texture(cliffs,vec2(p.x+p.z*.62,p.y*1.45)/vec2(193.,430.)).b;
 vec3 forest=mix(vec3(.012,.077,.058),vec3(.205,.355,.104),canopy);
 forest=mix(forest,mix(vec3(.018,.056,.058),vec3(.161,.245,.184),canopy),arctic);
 forest*=(.25+1.03*grass.b+.30*m.g)*(.63+.72*crown);
 vec3 crag=mix(vec3(.23,.205,.166),vec3(.134,.169,.198),arctic);
 crag*=max(.23,.14+.87*stone.b+.7*layer.b+.28*(m.y-.43));
 crag=mix(crag,crag*vec3(.65,.76,.81),.46*(1.-layer.b));
 vec3 shore=mix(vec3(.89,.75,.486),vec3(.21,.235,.243),arctic);
 shore*=.77+.5*coast.r;
 shore*=.48+.52*smoothstep(0.,5.,p.y+m.y);
 vec3 snowfield=mix(vec3(.35,.51,.67),vec3(.93,.965,.995),clamp(.22+.99*coast.g+.22*(m.y-.5),0.,1.));
 snowfield=mix(snowfield,vec3(.27,.63,.77)*(.55+coast.g*.67+.31*grooves),glacier*.85);
 vec3 albedo=mix(mix(mix(forest,crag,cliff),shore,beach),snowfield,snow);
 vec2 bump=mix(grass.rg,stone.rg,cliff)-.5;
 vec3 normal=normalize(N+vec3(bump.x,bump.y*.45,bump.y)*mix(1.2,.36,snow));
 float cast=mix(l.g,l.b,twilight);
 float diffuse=max(0.,dot(normal,normalize(sun)));
 float sunlit=diffuse*mix(.105,1.,cast)*cover(p.xz);
 vec3 fill=mix(vec3(.33,.434,.57),vec3(.32,.376,.49),twilight)*(.54+.46*normal.y);
 vec3 key=mix(vec3(1.10,1.025,.875),vec3(1.92,.94,.39),twilight);
 vec3 daylight=(fill+sunlit*key)*light;
 float ao=mix(.39,1.,l.r);
 float sheen=pow(max(dot(normal,normalize(eye+normalize(sun))),0.),19.)*(.032+wet*.23)*cast*(1.-stone.a*.67);
 float outcrop=clamp(.09+1.03*stone.b+.44*(layer.b-.5)+.46*m.r+.74*(grooves-.42),.23,1.48);
 if(winter_pass){
  daylight+=vec3(.18,.24,.31)*(.65+.35*normal.y);
  albedo=mix(albedo,vec3(.78,.85,.91)*(.74+coast.g*.37),.42*snow);
 }
 vec3 color=(albedo*daylight+sheen*light)*ao*mix(1.,outcrop,cliff*.7);
 color+=dark*vec3(.028,.05,.082)*(.42+.58*normal.y);
 color*=mix(vec3(1.),vec3(.56,.76,1.15),dark);
 color=mix(color,albedo*vec3(.95,.47,.22)*(.4+sunlit)*ao,parade*.83);
 color+=aurora*vec3(.018,.062,.073)*normal.y;
 ALBEDO=aerial(color,eye,d);
}
