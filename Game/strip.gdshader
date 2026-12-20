shader_type spatial;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pavement:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D turf:repeat_enable,filter_linear_mipmap_anisotropic;
uniform float winter=0.;
uniform float wet=0.;
uniform vec3 plane_pos;
varying vec2 xy;
void vertex(){xy=VERTEX.xz;}
float line(float x,float halfwidth){
 float f=max(.008,fwidth(x)*.64);
 return 1.-smoothstep(halfwidth-f,halfwidth+f,abs(x));
}
void fragment(){
 float x=abs(xy.x);
 float z=xy.y+1080.;
 float grit1=texture(grit,xy*.094).g;
 float grit2=texture(grit,xy*.004).r;
 vec4 asphalt=texture(pavement,xy/21.);
 vec4 aggregate=texture(pavement,xy/89.+.16);
 float grass=texture(turf,xy/38.).b;
 float join=max(line(mod(x+3.,6.)-3.,.028),line(mod(z,7.5)-3.75,.022));
 join*=1.-smoothstep(.01,.058,fwidth(x)+fwidth(z));
 float center=line(x,.42)*line(mod(z+14.,34.)-17.,9.6);
 float edge=line(x-26.,.28);
 float strip=line(x-30.,.085)+line(x-30.4,.085);
 float labels=line(x-15.,3.3)*line(mod(z-82.,360.)-180.,15.);
 float pairs=line(x-16.,6.)*line(mod(z+2.,180.)-90.,9.)*line(mod(x+1.5,4.)-2.,1.);
 float threshold=line(min(z,2160.-z)-15.,14.)*line(x-13.,11.)*line(mod(x,2.75)-1.375,.8);
 float track=texture(grit,vec2(x*.048,z*.00021)).g;
 float marks=texture(pavement,vec2(x*.063,z*.004)).b;
 float rubber=(line(x-2.,1.35)+line(x-3.9,.7))*(.43+.46*track+.42*marks);
 rubber+=line(x-5.6,4.3)*max(0.,track-.2)*aggregate.b;
 float road=clamp(center+edge+labels+pairs+threshold,0.,1.);
 float grain=.25+.86*asphalt.b+.47*aggregate.b+.11*grit2;
 vec3 base=vec3(.154,.163,.177)*grain*clamp(1.-.54*rubber,.19,1.);
 road*=.76+.24*smoothstep(.035,.23,asphalt.b);
 base=mix(base,vec3(.79,.79,.745),road*(.78+.22*grit1));
 base=mix(base,vec3(.97,.57,.05),min(strip,1.));
 float shoulder=smoothstep(33.,33.2,x);
 float runway_road=1.-smoothstep(11.,11.2,abs(x-89.));
 float crossroad=line(mod(z,340.)-170.,9.)*step(x,98.);
 vec3 ground=mix(vec3(.034,.12,.048),vec3(.31,.38,.116),grass)*(.79+.25*grit1);
 ground=mix(ground,vec3(.62,.73,.8),winter*smoothstep(.24,.56,grass+.06*grit2));
 ground=mix(ground,vec3(.21,.224,.24),max(runway_road,crossroad));
 ground=mix(ground,vec3(.89,.49,.06),max(line(x-89.,.18),crossroad*line(mod(z,340.)-170.,.19)));
 base=mix(base*(1.-join*.7),ground,shoulder);
 vec2 q=xy-plane_pos.xz;
 float blob=max(exp(-dot(q/vec2(4.,9.),q/vec2(4.,9.))),exp(-dot(q/vec2(7.,3.),q/vec2(7.,3.))));
 ALBEDO=base*(1.-.59*blob*clamp(1.-(plane_pos.y-2.)*.08,0.,1.))*(1.-.25*wet);
 float pond=wet*(1.-shoulder)*smoothstep(.19,.81,aggregate.b*.83+.34*grit2);
 NORMAL_MAP=vec3(mix(asphalt.rg,vec2(.5),pond),1.);
 NORMAL_MAP_DEPTH=.58;
 ROUGHNESS=mix(.56+asphalt.a*.35,.11,wet*(.43+.57*pond));
 METALLIC=.03+pond*.34;
 EMISSION=vec3(.055,.082,.115)*pond*pow(1.-clamp(VIEW.z,.0,1.),.5);
}
