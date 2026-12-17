shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D turbulence:repeat_enable,filter_linear_mipmap;
uniform float seconds;
uniform float variant;
varying vec4 params;

void vertex(){
 params=COLOR;
 vec3 center=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 float radius=UV2.x;
 center.xy+=(UV-.5)*radius;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
}

void fragment(){
 vec2 v=UV*2.-1.;
 float seed=params.b+variant;
 float t=seconds-params.r*.23;
 if(t<0.)discard;
 float phase=t*(.8+.5*params.b);
 vec2 st=v*.235+vec2(seed,seed*.37);
 st.y+=phase*.27;
 vec3 n=texture(turbulence,st*.8+vec2(.0,phase*.075)).rgb;
 vec3 grain=texture(turbulence,st*2.55+n.rg*.19-vec2(.025,phase*.15)).rgb;
 vec3 details=texture(turbulence,st*6.7+grain.rg*.27).rgb;
 float f=n.r*.47+grain.g*.32+details.b*.21;
 float radius=length(v+(.5-n.rg)*.35);
 float density=1.-smoothstep(.38,.88,radius+.52*(.51-f));
 float edge=1.-smoothstep(.79,1.,length(v));
 float temp=1.21-1.42*t-.53*radius+.89*(f-.50)+params.g*.19;

 float shade=clamp(.52-.26*v.y-.16*v.x+.77*(f-.5)+.27*(details.b-.5),0.,1.);
 vec3 smoke=mix(vec3(.042,.036,.041),vec3(.39,.385,.38),shade*shade);
 smoke+=vec3(.065,.032,.009)*(1.-smoothstep(.1,.85,t));
 vec3 fire=mix(vec3(.32,.046,.007),vec3(1.,.25,.015),smoothstep(.10,.48,temp));
 fire=mix(fire,vec3(1.,.81,.22),smoothstep(.46,.81,temp));
 fire=mix(fire,vec3(1.,.98,.87),smoothstep(.8,1.13,temp));
 vec3 col=mix(smoke,fire,smoothstep(.03,.36,temp));
 float a=density*edge*smoothstep(.0,.045,t)*(1.-smoothstep(1.+params.b*.4,2.62,t));
 ALBEDO=col;
 ALPHA=a*.98;
}
