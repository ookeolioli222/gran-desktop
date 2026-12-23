#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 bodies;
    vec4 luminosity;
    vec4 liveData;
    vec4 crop;
    vec4 meteo;
};
layout(binding=1) uniform sampler2D landscape;
layout(binding=2) uniform sampler2D ridge;
float sat(float v){return clamp(v,0.,1.);}
float sq(float v){return v*v;}
float bell(float x){return exp(-x*x);}
float disk(float d,float r){return 1.-smoothstep(r-liveData.w,r+liveData.w,d);}
float hash(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float vaporNoise(vec2 p){
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void main() {
    vec2 uv=crop.xy+qt_TexCoord0*crop.zw;
    vec3 src=texture(landscape,uv).rgb;
    float y=uv.y, x=uv.x;
    vec2 unit=vec2(1938./811.,1.);
    vec2 s=(uv-bodies.xy)*unit, m=(uv-bodies.zw)*unit;
    float ds=length(s), dm=length(m);
    float day=luminosity.x, gold=luminosity.y, twilight=luminosity.z;
    float evening=luminosity.w, sun=liveData.x, moon=liveData.y;
    float t=meteo.x>.5 ? meteo.z*.27 : liveData.z;
    vec2 edge=texture(ridge,vec2(x,.5)).rg;
    float rim=dot(edge,vec2(1020.,255./64.))/811.;
    float sky=1.-smoothstep(rim-.0013,rim+.0013,y);
    // Zachowaj prześwity nieba między gałązkami na brzegach kadru.
    float forest=1.-smoothstep(.289,.324,x)+smoothstep(.929,.97,x);
    float treeMask=smoothstep(.115,.30,src.b)*(1.-smoothstep(rim-.023,rim+.055,y));
    sky=mix(sky,treeMask,forest);
    float bright=dot(src,vec3(.27,.58,.15));
    float warm=smoothstep(.12,.58,src.r-.4*src.g);
    vec3 amber=mix(vec3(1.,.61,.28),vec3(1.,.43,.17),evening);
    float horizon=smoothstep(.04,.51,y);
    float west=bell(s.x*2.7);
    // Barwa atmosfery i światło rozproszone w pobliżu słońca.
    vec3 night=src*vec3(.76,.83,.97);
    night.r*=1.-.5*warm;
    vec3 air=mix(night,src,twilight);
    vec3 morning=mix(vec3(.19,.40,.71),vec3(.80,.89,.98),horizon);
    morning+=(src.b-.38)*.17+warm*vec3(.17,.14,.12);
    morning*=.64+.36*smoothstep(.04,.36,x);
    air=mix(air,morning,day);
    vec3 low=mix(vec3(.20,.255,.52),vec3(1.,.59,.36),smoothstep(.06,.46,y));
    low+=warm*vec3(.25,.05,.065)+(src.r-.23)*.23;
    low+=vec3(.32,.23,.09)*west*smoothstep(.04,.38,y);
    air=mix(air,low,gold*(.42+.5*west));
    air+=mix(vec3(.46,.218,.088),vec3(.48,.44,.43),day)*sun*
         (.55*bell(ds*3.9)+.48*bell(ds*9.5)+.52*bell(ds*18.));
    air+=vec3(.65,.285,.063)*gold*bell(ds*5.2);
    // Łagodne przejście świateł, aby na złotym niebie zachować brzeg tarczy.
    vec3 clipped=min(air,vec3(.86,.64,.48));
    vec3 shoulder=vec3(.14,.28,.24);
    air=mix(air,clipped+shoulder*(1.-exp(-(air-clipped)/shoulder)),gold);
    air=mix(air,vec3(1.,.996,.962),disk(ds,.034)*sun);
    // Sierp z lekko widoczną, zacienioną częścią tarczy i błękitną poświatą.
    float moonDisk=disk(dm,.046);
    float crescent=moonDisk*(1.-disk(length(m+vec2(.014,.010)),.051));
    air+=vec3(.27,.37,.69)*moon*(.28*bell(dm*7.)+.22*bell(dm*17.));
    air=mix(air,vec3(.10,.15,.32),moonDisk*moon*.41);
    air=mix(air,vec3(1.,.94,.83),crescent*moon);
    vec2 st=m-vec2(.115,-.049);
    float star=.65*bell(length(st)*490.)+.29*(bell(st.x*1350.)*bell(st.y*101.)+bell(st.y*1350.)*bell(st.x*101.));
    air+=moon*star*vec3(.78,.89,1.);
    // Zmiana ekspozycji skał i lasu przy zachowaniu ciemnego miejsca na widżety.
    float clear=smoothstep(.035,.28,bright);
    float snow=smoothstep(.31,.77,bright);
    float lit=day*(.39+.61*smoothstep(.12,.39,x));
    vec3 land=src*mix(vec3(.78,.84,.96),vec3(1.),twilight);
    vec3 daylight=vec3(.55,.53,.74)*sqrt(src.gbg)+src*vec3(.47,.52,.57);
    daylight+=snow*vec3(.24,.17,.1);
    daylight.rg+=vec2(.04,.035)*clear;
    daylight=mix(daylight,daylight*vec3(.91,.935,1.13),(1.-smoothstep(.39,.66,y))*.8);
    daylight.b+=.055*clear;
    land=mix(land,daylight,lit);
    land+=gold*(vec3(.75,.24,.0)*(.24+.44*west)*clear+snow*vec3(.38,.16,.03));
    land+=gold*vec3(.73,.31,.095)*bell(ds*6.)*smoothstep(.045,.15,bright)*.28;
    land+=moon*vec3(.09,.1,.15)*snow*bell(m.x*3.);
    vec3 outColor=mix(land,air,sky);
    if(y>.753) {
        float depth=sat((y-.757)*4.12);
        float lake=smoothstep(.756,.763,y)*smoothstep(.304,.420,x+depth*.03)*(1.-smoothstep(.802,.84,x-depth*.095));
        float illumination=day*.26+gold*.52*sun+moon*.37;
        float center=moon>0. ? bodies.z : bodies.x;
        float dx=(x-center)*unit.x;
        float wave=sin(y*1315.+.78*sin(t*3.)+x*12.)*.006+sin(y*362.+x*36.+t)*.004;
        float reflection=bell((dx+wave)/(.017+.050*depth));
        float fine=hash(vec2(floor(x*70.+sin(y*811.)*2.),floor(y*864.)));
        float glint=smoothstep(.32,.95,.46*wave*105.+.82*fine+.13*sin(y*884.+t*3.));
        vec3 hue=mix(mix(amber,vec3(.95,.97,1.),day),vec3(.81,.88,1.),moon>0. ? 1. : 0.);
        vec3 water=land+vec3(.18,.27,.39)*lit*(.64+.36*bright);
        water+=gold*vec3(.42,.14,.02)*(.20+.46*west)*(.75+.25*sin(y*531.));
        water+=hue*illumination*(.49*bell(dx*8.)+reflection*(.24+2.6*glint))*(1.-.62*depth);
        outColor=mix(land,water,lake);
    }
    // Two wind speeds give the cloud field depth.
    if(meteo.x>0.5){

        float mist=1.-smoothstep(.0,.32,abs(y-.55));
        float haze=meteo.x==3.?.24+.46*vaporNoise(vec2(x*8.+meteo.z*.024,y*38.+.25*sin(meteo.z*.13))):.14;
        vec3 vapour=mix(vec3(.135,.19,.3),vec3(.69,.78,.85),day);
        float cloud=sin(x*15.+y*4.)*.044+sin(y*35.+x*14.)*.026;
        outColor=mix(outColor,vapour,clamp(haze*mist+sky*(.33+cloud)+.055,0.,.75));
        if(sky>.001 && meteo.x!=3.){
            vec2 wind=vec2(uv.x*9.+meteo.z*.013,uv.y*13.);
            float v=.56*vaporNoise(wind)+.30*vaporNoise(wind*2.7+vec2(meteo.z*.012,0.))+.14*vaporNoise(wind*6.+vec2(0.,meteo.z*.006));
            float thick=smoothstep(.22,.77,v+.09*(meteo.x==2.?1.:0.));
            vec3 overcast=mix(vec3(.08,.14,.24),vec3(.44,.55,.68),day);
            vec3 cloudLit=mix(overcast,vapour*1.14,1.-thick);
            outColor=mix(outColor,cloudLit,sky*(.25+.71*thick));
        }
    }
    outColor+=(hash(floor(uv*vec2(3440.,1440.)))-.5)/300.;
    fragColor=vec4(clamp(outColor,0.,1.),1.)*qt_Opacity;
}
