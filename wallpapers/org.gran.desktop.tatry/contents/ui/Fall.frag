#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 motion;
    vec4 drift;
    vec4 viewCrop;
};
vec3 random3(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.xxy+v.yzz)*v.zyx);
}
// Wind translates the grid itself so a particle never jumps between cells.
float flakes(vec2 p,vec2 offset,float density,float size){
    vec2 g=(p-offset)*density;
    vec3 r=random3(floor(g));
    vec2 d=fract(g)-(.16+.68*r.xy);
    return step(.59,r.z)*(1.-smoothstep(.007,size*(.58+.58*r.x),length(d)))*(.4+.56*r.y);
}
float drops(vec2 p,float offset,float scale){
    vec2 g=vec2(p.x+.16*p.y,p.y-offset)*vec2(54.,12.)*scale;
    vec3 r=random3(floor(g));
    vec2 d=fract(g)-vec2(.1+.8*r.x,.27+.46*r.y);
    return step(.54,r.z)*(1.-smoothstep(.0,.072,abs(d.x)))*(1.-smoothstep(.0,.13+.13*r.z,abs(d.y)));
}
void main(){
    vec2 p=qt_TexCoord0*vec2(motion.x,1.);
    float a;
    if(motion.y==2.){
        a=.24*drops(p,motion.z,1.42)+.45*drops(p,motion.w,1.);
        // Small rings spread and dissolve on the open part of the lake.
        vec2 uv=viewCrop.xy+qt_TexCoord0*viewCrop.zw;
        if(uv.y>.785 && uv.x>.42 && uv.x<.78){
            vec2 tile=uv*vec2(44.,26.);
            vec3 seed=random3(floor(tile));
            float life=fract(motion.z*4.8+seed.x);
            vec2 delta=(fract(tile)-.34-.32*seed.yz)*vec2(1.,2.3);
            float ring=1.-smoothstep(.0,.049,abs(length(delta)-.29*life));
            a+=.21*ring*(1.-life)*step(.68,seed.y)*smoothstep(.785,.87,uv.y)
               *smoothstep(.42,.46,uv.x)*(1.-smoothstep(.73,.78,uv.x));
        }
    }else{
        a=.54*flakes(p,drift.xy,38.,.064)+.89*flakes(p,drift.zw,23.,.075);
    }
    fragColor=vec4(.91,.97,1.,1.)*(min(1.,a)*qt_Opacity);
}
