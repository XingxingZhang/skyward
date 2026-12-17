shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform bool flat_nozzle = false;
uniform bool plume = false;
uniform float offset = 0.0;

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float t = TIME * 17.0 + offset;
    if (plume) {
        float x = UV.y;
        float turbulence = sin(35.0 * x - t) * sin(11.0 * x + t * .7);
        float d = abs(p.x + .045 * turbulence * x) / max(.025, .48 - .42 * x);
        float core = exp(-d*d*3.6) * (1.0-smoothstep(.01,.69,x));
        float fade = exp(-d*d*1.4) * (1.0-smoothstep(.0,1.,x));
        vec3 tint = mix(vec3(.98,.24,.045),vec3(.35,.46,.96),smoothstep(.04,.72,x));
        ALBEDO = mix(tint,vec3(1.,.67,.18),core);
        ALPHA = (.42 * fade + .47 * core) * (.91+.09*turbulence);
    } else {
        float d = flat_nozzle ? max(abs(p.x), abs(p.y)-.16*(1.-abs(p.x))) : length(p);
        float ripple = .08*sin(p.x*23.+t) * cos(p.y*11.-t*1.4);
        float hot = 1.0-smoothstep(.06,.89,d+ripple);
        ALBEDO = mix(vec3(.98,.135,.024),vec3(1.,.88,.39),hot);
        ALPHA = (1.0-smoothstep(.77,.998,d))*(.91+ripple);
    }
}
