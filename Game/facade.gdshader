shader_type spatial;
uniform float night;
varying vec3 pos;
varying vec3 n;
varying float kind;
float hash(vec2 v){return fract(52.982*fract(dot(v,vec2(.06711,.00584))));}
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 kind=hash(MODEL_MATRIX[3].xz);
}
void fragment(){
 vec2 uv=vec2(pos.x+pos.z,pos.y)/vec2(3.7,4.25);
 vec2 f=fract(uv);
 vec2 width=max(fwidth(uv)*.55,vec2(.01));
 vec2 window=smoothstep(vec2(.075,.145)-width,vec2(.075,.145)+width,min(f,1.-f));
 float pane=window.x*window.y*(1.-abs(n.y));
 float far=smoothstep(.39,2.7,width.x+width.y);
 float on=smoothstep(.49,.79,hash(floor(uv)+kind*10.));
 vec3 glass=mix(vec3(.025,.071,.122),vec3(.17,.31,.39),kind);
 vec3 wall=mix(vec3(.35,.38,.4),vec3(.73,.69,.57),kind);
 if(kind>.62)wall*=.33;
 vec3 paint=mix(wall,glass,mix(pane,.6,far));
 ALBEDO=paint;
 METALLIC=.31*pane;
 ROUGHNESS=.61-.37*pane;
 EMISSION=mix(vec3(1.,.59,.25),vec3(.53,.81,1.),step(.73,kind))*mix(on*pane,.085,far)*night*1.34;
}
