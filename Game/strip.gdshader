shader_type spatial;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap_anisotropic;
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
 float grass=texture(grit,xy*.002).b;
 float center=line(x,.42)*line(mod(z+14.,34.)-17.,9.6);
 float edge=line(x-26.,.28);
 float strip=line(x-30.,.085)+line(x-30.4,.085);
 float labels=line(x-15.,3.3)*line(mod(z-82.,360.)-180.,15.);
 float pairs=line(x-16.,6.)*line(mod(z+2.,180.)-90.,9.)*line(mod(x+1.5,4.)-2.,1.);
 float threshold=line(min(z,2160.-z)-15.,14.)*line(x-13.,11.)*line(mod(x,2.75)-1.375,.8);
 float rubber=(line(x-2.,1.1)+line(x-3.9,.4))*(.64+texture(grit,vec2(x*.076,z*.00037)).g*.35);
 float road=clamp(center+edge+labels+pairs+threshold,0.,1.);
 vec3 base=vec3(.116,.126,.141)*(.59+grit1*.44+grit2*.29-.37*rubber);
 base=mix(base,vec3(.79,.79,.745),road*(.78+.22*grit1));
 base=mix(base,vec3(.97,.57,.05),min(strip,1.));
 float shoulder=smoothstep(33.,33.2,x);
 float runway_road=1.-smoothstep(11.,11.2,abs(x-89.));
 float crossroad=line(mod(z,340.)-170.,9.)*step(x,98.);
 vec3 ground=mix(vec3(.142,.206,.096),vec3(.32,.37,.145),grass)*(.81+.28*grit1);
 ground=mix(ground,vec3(.21,.224,.24),max(runway_road,crossroad));
 ground=mix(ground,vec3(.89,.49,.06),max(line(x-89.,.18),crossroad*line(mod(z,340.)-170.,.19)));
 base=mix(base,ground,shoulder);
 vec2 q=xy-plane_pos.xz;
 float blob=max(exp(-dot(q/vec2(4.,9.),q/vec2(4.,9.))),exp(-dot(q/vec2(7.,3.),q/vec2(7.,3.))));
 ALBEDO=base*(1.-.59*blob*clamp(1.-(plane_pos.y-2.)*.08,0.,1.))*(1.-.25*wet);
 ROUGHNESS=mix(.79,.26,wet)+.04*grit1;
 METALLIC=.042;
}
