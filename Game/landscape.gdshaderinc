uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D baked : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D coasts : repeat_enable, filter_linear_mipmap;
uniform vec3 haze;
uniform vec3 sun;
uniform float arctic;
uniform bool winter_pass=false;
uniform float wet;
uniform float parade;
uniform float aurora;
uniform float light;
uniform float twilight;
uniform float dark;
uniform float seconds;
uniform int detail;
uniform vec3 parade_sun=vec3(-.27,.115,-1.);
varying vec3 p;
vec2 atlas(vec2 pos){
 return pos/30720.0+vec2(.5+.5/1536.);
}
float cover(vec2 pos){
 vec2 uv=(pos+seconds*vec2(-12.,-1.5))/15360.;
 vec3 cloud=texture(weather_map,uv).rgb;
 return mix(1.,.63-.14*wet,smoothstep(.49,.81,cloud.x+.23*(cloud.y-.5)));
}
float visibility_fog(float dist,float altitude){
 float valley=exp(-max(altitude,0.)*.0019);
 float mist=dist*(.000036+.000019*arctic+.00017*wet+.000028*valley);
 return 1.-exp(-mist-dist*dist*.000000009);
}
vec3 aerial(vec3 c,vec3 eye,float d){
 float fog=visibility_fog(d,p.y);
 float towards=max(0.,dot(normalize(sun),-eye))*(1.-smoothstep(8900.,17000.,d));
 vec3 air=haze+vec3(.30,.19,.098)*pow(towards,7.)*(.42+twilight*.64)*(1.-dark)*(1.-wet);
 air=mix(air,vec3(.94,.515,.265),parade*.86);
 return mix(c,air,fog);
}
