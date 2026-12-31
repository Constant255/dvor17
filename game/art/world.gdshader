shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D grit:repeat_enable,filter_linear_mipmap;
uniform sampler2D atlas:repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D ground:repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D mirrored:repeat_disable,filter_linear;
uniform vec4 shot;
uniform bool handgun = false;
uniform bool wet = true;
uniform float blink=0.0;
uniform bool character=false;
varying vec3 pos;
varying vec3 tint;
varying flat int mode;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 mode=int(round(UV2.x));
 float light=max(0.,dot(n,normalize(vec3(-.48,.86,-.38))));
 vec3 illum=vec3(.66,.69,.795)+n.y*vec3(.133,.126,.12)+light*vec3(.30,.265,.219);
 illum+=pow(max(0.,dot(n,normalize(vec3(.71,.21,-.62)))),3.)*vec3(.183,.115,.087);
 illum*=clamp(pos.y*.6+.55,.54,1.);
 if(character){
   illum=vec3(.72,.75,.85)+max(0.,dot(n,normalize(vec3(-.61,.66,.43))))*vec3(.5,.42,.33)+max(0.,dot(n,normalize(vec3(.7,.3,-.53))))*vec3(.56,.25,.09);
   illum*=clamp(pos.y*.49+.56,.56,1.);
 }
 if(handgun){
   n=mat3(VIEW_MATRIX)*n;
   illum=vec3(.63,.69,.8)+max(0.,dot(n,vec3(-.56,.67,.53)))*vec3(.64,.55,.46)+max(0.,dot(n,vec3(.62,.28,-.68)))*vec3(.6,.27,.1);
 }
 vec3 delta=pos-shot.xyz;
 float f=max(0.,1.-dot(delta,delta)*.04)*shot.w;
 illum+=vec3(1.6,.75,.25)*f*f;
 tint=COLOR.rgb*((mode==0||mode==1||mode==2||mode==8)?illum:vec3(1.));
}
void fragment(){
 vec3 c=tint;
 float dist=length(pos-CAMERA_POSITION_WORLD);
 if(mode==1){
    vec2 t=vec2(pos.x+pos.z,pos.y)*.038;
    float rain=texture(grit,t*vec2(4.,.45)).g;
    float old=texture(grit,t).g;
    float grain=texture(grit,t*3.).r;
    c*=.67+old*.30+rain*.20+grain*.16;
 }else if(mode==2||mode==4){
   vec4 p=texture(atlas,UV);if(p.a<.3)discard;c*=p.rgb;
 }else if(mode==3){
   vec2 t=pos.xz*.075;
   vec4 tile=texture(ground,pos.xz/64.+.5);
   vec3 stone=texture(grit,t).rgb;
   float pools=stone.b*.68+texture(grit,t*.41).b*.32;
   c=tile.rgb*(.68+stone.r*.28+stone.g*.29);
   if(wet && !(min(abs(pos.x),abs(pos.z))>6.95&&max(abs(pos.x),abs(pos.z))<15.1) && max(abs(pos.x),abs(pos.z))<22.){
    float p=smoothstep(.525,.575,pools);
    vec2 delta=(texture(grit,t*vec2(.55,4.)).rg-.5)*vec2(.01,.075)*(1.-.8*p);
    vec3 refl=texture(mirrored,clamp(vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+delta,.001,.999)).rgb;
    c=mix(c,refl*vec3(.79,.88,.98),(.14+p*.53)*.89*clamp(dist*.28,.25,1.));
   }
   vec3 d=vec3(pos.x,0.,pos.z)-shot.xyz;
   c+=vec3(.7,.315,.065)*max(0.,1.-dot(d,d)*.04)*shot.w;
 }else if(mode==10){
   vec3 scuff=texture(grit,pos.xz*.049).rgb;
   float grain=texture(grit,pos.xz*vec2(.43,.023)).g;
   float lit=pow(max(0.,sin(pos.z*1.147+pos.x*.38)),1.4);
   float sun=lit*smoothstep(-10.,-2.,-pos.x)*smoothstep(-9.,-5.,pos.x);
   c*=.51+.184*scuff.r+.32*scuff.g+.19*grain;
   c=mix(c,c*vec3(.49,.56,.63),smoothstep(.51,.70,scuff.b));
   c+=vec3(.31,.217,.121)*sun;
   c+=vec3(.7,.315,.065)*max(0.,1.-dot(pos-shot.xyz,pos-shot.xyz)*.04)*shot.w;
 }else if(mode==8){c*=.82+.18*texture(grit,pos.xy*.2).r;}
 if(!handgun){
   float f=1.-exp(-.010*dist-.00019*dist*dist);
   vec3 haze=mix(vec3(.365,.401,.5),vec3(.68,.594,.625),smoothstep(.0,28.,pos.y));
   if(mode==4||mode==9||character)f*=.51;
   c=mix(c,haze,f);
 }
 ALBEDO=mix(c,vec3(1.,.89,.65),blink);
}
