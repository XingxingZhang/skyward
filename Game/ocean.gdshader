shader_type spatial;
render_mode unshaded,fog_disabled;
#include "res://landscape.gdshaderinc"
uniform sampler2D swell : repeat_enable, filter_linear_mipmap_anisotropic;

void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 delta=CAMERA_POSITION_WORLD-p;
 float d=max(.1,length(delta));
 vec3 v=delta/d;
 vec4 mask=texture(baked,atlas(p.xz));
 vec2 uv=mat2(vec2(.8,.6),vec2(-.6,.8))*p.xz;
 vec3 reef=texture(coasts,uv/485.+.1).rgb;
 vec3 basin=texture(weather_map,p.xz/2250.).rgb;
 float depth=365.*mask.a;
 float variation=(basin.g-.5)*88.+(reef.b-.5)*28.;
 float floor_depth=max(0.,depth+smoothstep(3.,82.,depth)*variation);
 float shoal=exp(-floor_depth*.0067);
 float beach=exp(-floor_depth*.026);
 float t=seconds;
 vec2 wind=vec2(.009,.014)*t*(1.+.9*wet);
 vec3 longwave=texture(swell,uv/586.+wind*.49).rgb;
 vec3 crosswave=texture(swell,uv.yx/161.-wind).rgb;
 vec2 slope=(longwave.xy-.5)*.26+(crosswave.yx-.5)*.215;
 if(detail>0){
  vec3 small=texture(swell,uv/41.+wind*1.54).rgb;
  slope+=(small.xy-.5)*.18;
 }
 if(detail>=2 && d<930.)slope+=(texture(swell,uv/9.6-wind*2.7).xy-.5)*.12*(1.-smoothstep(150.,930.,d));
 vec3 n=normalize(vec3(slope.x*(1.+wet),1.,slope.y*(1.+wet)));
 vec3 r=reflect(-v,n);
 float f=pow(1.-clamp(dot(n,v),.0,1.),4.);
 vec3 sky=mix(vec3(.14,.36,.64),haze,smoothstep(.05,.86,1.-r.y));
 vec3 deep=mix(vec3(.004,.094,.22),vec3(.009,.042,.081),arctic);
 vec3 lagoon=mix(vec3(.007,.50,.55),vec3(.034,.181,.202),arctic);
 vec3 pale=mix(vec3(.23,.83,.68),vec3(.149,.329,.336),arctic);
 vec3 c=mix(mix(deep,lagoon,shoal),pale,beach);
 c*=1.+(reef.b-.5)*(.66*shoal)+(basin.g-.5)*.29+(longwave.z-.5)*.11;
 vec3 key=normalize(mix(sun,parade_sun,parade));
 float alignment=max(0.,dot(key,r));
 float sunpath=pow(alignment,470.)*2.65+pow(alignment,48.)*.33;
 float caustic=smoothstep(.86,.95,crosswave.z*.57+longwave.z*.43);
 float breaker=sin(depth*.7-t*1.85+basin.g*5.+crosswave.z*3.);
 float foam=(.21+.79*smoothstep(.18,.93,breaker))*exp(-depth*.084);
 foam+=smoothstep(.79,.96,sin(depth*.49-2.1*t+longwave.z*5.))*.52*exp(-depth*.051);
 foam+=.61*exp(-depth*.41)+caustic*(.4+wet*.5);
 float lighting=mix(mask.g,mask.b,twilight)*cover(p.xz);
 c=mix(c,sky,clamp(.035+f*.59,0.,1.));
 c=mix(c,vec3(.8,.96,.94),clamp(foam,0.,1.));
 c*=mix(.55,1.,lighting)*light;
 c*=mix(vec3(1.),vec3(.68,.73,.92),arctic);
 c=mix(c,c*vec3(.55,.57,.68)+vec3(.59,.25,.08)*f,clamp(twilight*.71+parade,0.,1.));
 c+=mix(vec3(1.,.91,.73),vec3(1.,.54,.17),max(twilight,parade))*sunpath*lighting*light*(1.-wet);
 c+=aurora*vec3(.008,.205,.145)*(.17+f);
 c+=dark*vec3(.009,.022,.036);
 float quay=max(0.,1.-abs(p.z-3870.)*.0018)*exp(-abs(p.x+564.)*.005);
 c+=dark*(.43+.6*crosswave.z)*vec3(.93,.55,.29)*quay*.29;
 vec3 pixel=aerial(c,v,d);
 vec3 horizon=mix(haze,vec3(.94,.515,.265),parade*.86);
 ALBEDO=mix(pixel,horizon,smoothstep(13600.,21800.,d));
}
