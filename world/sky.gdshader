shader_type sky;
uniform vec3 upper : source_color;
uniform vec3 lower : source_color;
uniform int area;
float hash(vec2 v) {
    return fract(sin(dot(v,vec2(71.53,23.87)))*2345.63);
}
void sky(){
    float k=clamp(EYEDIR.y*4.75,0.,1.);
    vec3 sky_tone=mix(lower,upper,sqrt(k));
    if (area>=2) {
        vec2 uv=EYEDIR.xy;
        vec2 grid=uv*39.;
        vec2 jitter=vec2(hash(floor(grid)+4.1),hash(floor(grid)-2.7));
        vec2 star=abs(fract(grid)-(.22+jitter*.56));
        float light=hash(floor(grid));
        float glow=0.0;
        if (light>.67) {
            glow=1.-smoothstep(.002,.065*jitter.x+.025,length(star));
            glow+=max(0.,1.-length(star)*6.)*.26;
        }
        if(area==3){
            float aurora=0.09+sin(uv.x*17.)*.036+.036*cos(uv.x*9.);
            float band=exp(-abs(uv.y-aurora)*24.);
            sky_tone+=vec3(.12,.33,.22)*band*(.78+.22*sin(uv.x*420.));
        }
        vec2 m=uv-vec2(.217,.116);
        float moon=1.-smoothstep(.031,.032,length(m));
        if(area==3) moon*=smoothstep(.03,.031,length(m-vec2(.014,.011)));
        sky_tone=mix(sky_tone,vec3(1.,.98,.83),moon);
        sky_tone+=vec3(.12,.09,.06)*exp(-length(m)*19.)+vec3(glow*(1.-moon));
    }
    COLOR=sky_tone;
}
