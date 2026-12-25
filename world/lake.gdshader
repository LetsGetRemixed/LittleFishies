shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform vec3 deep : source_color = vec3(0.06,0.57,0.64);
uniform vec3 shore : source_color = vec3(0.56,0.88,0.83);
uniform vec3 light_tint : source_color = vec3(1.);
uniform vec2 hull;
uniform vec2 bob;
uniform float yaw;
uniform float splash;
uniform float speed;
uniform vec3 port;
uniform vec3 starboard;
uniform vec2 shoal;
uniform float cruising;
varying vec2 pos;

float hash(vec2 p){
    vec3 p3 = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
    p3 += dot(p3,p3.yzx + 33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float ring(float r,float t){
    return (1.-smoothstep(0.013,0.035,abs(r-t)))*(1.-t);
}
void vertex(){
    pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment(){
    float t = TIME*0.48;
    vec2 uv = pos * vec2(1.3,5.0);
    float v = noise(uv*0.74+vec2(t*0.4,t));
    float n = noise(uv*1.24+vec2(-t*0.2,t*0.49)+v);
    vec2 q = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
    float wave = v*0.62+n*0.38;
    q += vec2(0.008,0.053)*(wave-0.5);
    vec3 refl = texture(reflection,q).rgb;
    float faraway = 1.0-smoothstep(0.19,0.87,SCREEN_UV.y);
    vec3 water = mix(deep,shore,clamp(faraway*0.98+0.13*noise(pos*0.47+t*0.1)+0.22*wave,0.,1.));
    vec3 c = mix(water*light_tint,refl,0.25+faraway*0.27);
    vec2 d = pos-hull;
    d = mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)))*d;
    float h = length(d*vec2(0.46,1.22))+wave*0.08;
    c *= 0.64+0.36*smoothstep(0.84,1.31,h);
    float ripples = (1.-smoothstep(0.001,0.037,abs(h-1.11-0.023*sin(5.*t))))*smoothstep(0.4,0.66,n);
    if (cruising > 0.0) {
        float aft = -d.x * sign(speed);
        float wake = abs(d.y) - .95 - .31*aft - .21*(v-.5);
        float foam = 1.-smoothstep(.03,.20,abs(wake));
        foam += .48*(1.-smoothstep(.02,.15,abs(wake+.47)));
        ripples += foam*smoothstep(-.6,.5,aft)*(1.-smoothstep(1.,7.,aft))*abs(speed)*(.35+n);
        ripples += ring(distance(pos,port.xy)*.85+.04*v,port.z);
        ripples += ring(distance(pos,starboard.xy)*.85+.04*v,starboard.z);
        float pool = distance(pos,shoal);
        float glint = smoothstep(.49,.67,n)*smoothstep(.46,.6,v);
        ripples += glint*(1.-smoothstep(.5,2.6,pool));
        float ring_a = ring(pool*.5,fract(t*.8)) + ring(pool*.5,fract(t*.8+.25));
        c = mix(c,vec3(1.,.91,.49),clamp((ring_a+glint*.25)*(1.-smoothstep(1.,2.,pool)),0.,1.));
    }
    float r = distance(pos,bob)+0.019*v;
    ripples += ring(r,fract(t*1.3))*0.86 + ring(r,fract(t*1.3+0.5))*0.6 + ring(r*0.54,1.-splash)*splash;
    float fleck = smoothstep(0.74,0.81,wave)*0.8+smoothstep(0.64,0.66,wave)*0.14;
    c = mix(c,light_tint,clamp((ripples+fleck)*(1.-faraway*0.59),0.,1.));
    ALBEDO = c;
}
