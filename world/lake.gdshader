shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform sampler2D channel : filter_linear, repeat_disable;
uniform bool on_river;
uniform vec2 falls;
uniform vec3 leaf_tint : source_color;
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
uniform int duck_count;
uniform vec4 duck_wakes[3];
uniform vec3 jump_ring;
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
// Sample across the bend as well as straight across the river. This keeps
// the band of shallow water narrow even along the walls of a side channel.
float bank_range(float s, float offset){
    vec2 banks = texture(channel,vec2((s+offset)/464.,1./6.)).rg;
    float dx = max(0., min(pos.x-banks.x,banks.y-pos.x));
    return length(vec2(dx,offset));
}
void channel_coords(out float across, out float depth){
    float s = 28.-pos.y;
    vec4 bed = texture(channel,vec2(s/464.,1./6.));
    across = (pos.x-bed.z)*mix(1.,16./bed.w,.55);
    depth = min(pos.x-bed.x,bed.y-pos.x);
    for(int j=1;j<=2;j++){
        float ds = (j==1) ? 1. : 2.65;
        depth = min(depth,min(bank_range(s,ds),bank_range(s,-ds)));
        vec3 island = texelFetch(channel,ivec2(int(s*4.),j),0).rgb;
        if(island.z>0.){
            vec2 d = pos-island.xy;
            float dist = length(d*vec2(1.,1.38));
            depth = min(depth,dist-island.z);
            // Streamlines part at the upstream face and rejoin below it.
            across -= d.x * pow(island.z/max(island.z,dist),2.) * (1.-smoothstep(7.,11.,abs(d.y)));
        }
    }
}

// A few windblown leaves carried toward the sea. Their lateral coordinate
// follows the same streamlines as the surface glints.
float leaves(vec2 p, float t){
    vec2 cell = floor(p/3.6);
    float seed = hash(cell);
    vec2 leaf = mod(p,3.6)-.6-2.4*vec2(seed,hash(cell.yx+7.));
    float phase = t+seed*63.;
    leaf.x += .13*sin(phase);
    float angle = seed*6.28+.6*sin(phase*.74);
    vec2 axis = vec2(cos(angle),sin(angle));
    vec2 local = vec2(dot(leaf,axis),dot(leaf,vec2(-axis.y,axis.x)));
    float size = .09+.073*seed;
    float shape = length(vec2(local.x,local.y*1.8))+.21*abs(local.x);
    return (1.-smoothstep(size-.018,size+.012,shape))*smoothstep(.37,.55,seed);
}
void vertex(){
    pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment(){
    float t = TIME*0.48;
    float across = pos.x;
    float depth = 20.;
    bool river = on_river && pos.y<27. && pos.y>-435.;
    if(river) channel_coords(across,depth);
    float flow = river ? smoothstep(0.,6.,depth)*(1.-smoothstep(13.,26.,abs(across))) : 0.;
    vec2 uv = pos * vec2(1.3,5.0);
    if(river) uv = vec2(mix(pos.x,across,.22)*1.45,pos.y*4.6 - t*3.);
    float v = noise(uv*0.74+vec2(t*0.4,t));
    float n = noise(uv*1.24+vec2(-t*0.2,t*0.49)+v);
    vec2 q = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
    float wave = v*0.62+n*0.38;
    q += vec2(0.008,river ? 0.036 : 0.053)*(wave-0.5);
    vec3 refl = texture(reflection,q).rgb;
    float faraway = 1.0-smoothstep(0.19,0.87,SCREEN_UV.y);
    vec3 water = mix(deep,shore,clamp(faraway*0.98+0.13*noise(pos*0.47+t*0.1)+0.22*wave,0.,1.));
    float foam_line = 0.;
    if(river){
        float shallows = 1.-smoothstep(.1,5.4,depth+.48*(v-.5));
        float trail = noise(vec2(across*4.+.4*sin(pos.y*1.25+t)+.55*v,pos.y*.89-t*1.72));
        water = mix(water,deep,.28*flow);
        water = mix(water,shore*1.14,.77*shallows);
        water += shore*.085*flow*(trail-.36);
        float lip = depth+.21*(wave-.5)+.09*sin(t*2.4+pos.x);
        foam_line = (1.-smoothstep(.03,.135,abs(lip-.46)))*smoothstep(.26,.64,v)*.74;
        foam_line += smoothstep(.72,.95,trail)*smoothstep(.38,.73,n)*.29*flow;
        vec2 delta = pos-falls;
        float spread = length(vec2(max(0.,abs(delta.x)-4.),delta.y))+.54*v;
        float wash = 1.-smoothstep(.4,4.6,spread);
        foam_line += wash*(.37+.48*n+.25*sin(spread*6.-t*8.));
    }
    vec3 c = mix(water*light_tint,refl,0.25+faraway*0.27);
    vec2 d = pos-hull;
    d = mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)))*d;
    float h = length(d*vec2(0.46,1.22))+wave*0.08;
    c *= 0.64+0.36*smoothstep(0.84,1.31,h);
    float ripples = (1.-smoothstep(0.001,0.037,abs(h-1.11-0.023*sin(5.*t))))*smoothstep(0.4,0.66,n);
    if (cruising > 0.0) {
        for(int i=0;i<duck_count;i++){
            vec4 duck = duck_wakes[i];
            vec2 axis = vec2(sin(duck.z),cos(duck.z));
            vec2 local = (pos-duck.xy)/duck.w;
            float behind = dot(local,axis);
            float side = abs(dot(local,vec2(-axis.y,axis.x)));
            float edge = side-.32-.23*behind+.08*(v-.5);
            float trail = (1.-smoothstep(.018,.077,abs(edge)))*smoothstep(-.32,.26,behind);
            ripples += trail*(1.-smoothstep(.38,2.3,behind))*.84;
            c *= .72+.28*smoothstep(.31,.63,length(local));
        }
        if(jump_ring.z>0.){
            float splash_dist = distance(pos,jump_ring.xy)+.055*v;
            ripples += ring(splash_dist*.56,jump_ring.z)+.58*ring(splash_dist*.9,jump_ring.z);
        }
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
    if(river) fleck *= .48;
    c = mix(c,light_tint,clamp((ripples+fleck)*(1.-faraway*0.59)+foam_line,0.,1.));
    if(river && faraway < .88){
        float leaf = leaves(vec2(across,pos.y-t*1.55),t);
        float drift = flow*smoothstep(1.2,2.3,h)*(1.-smoothstep(.38,.88,faraway));
        c = mix(c,leaf_tint*light_tint,leaf*drift*.87);
    }
    ALBEDO = c;
}
