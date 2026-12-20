shader_type spatial;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pavement:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 vec2 f=fract(p/5.);
 float edge=min(min(f.x,1.-f.x),min(f.y,1.-f.y));
 vec4 pebble=texture(pavement,p/12.);
 float n=pebble.b;
 float a=texture(grit,p*.002).r;
 float s=texture(grit,(floor(p/5.)+.5)*.012).r;
 float g=mix(smoothstep(.0001,.002+fwidth(edge),edge),1.,smoothstep(.012,.08,fwidth(edge)));
 ALBEDO=vec3(.112,.123,.146)*(.57+.55*n+.26*s+.16*a)*mix(.38,1.,g);
 ROUGHNESS=.49+.24*n;
 METALLIC=.14;
 NORMAL_MAP=vec3(pebble.rg,1.);
 NORMAL_MAP_DEPTH=.42;
}
