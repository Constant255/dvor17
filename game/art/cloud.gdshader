shader_type sky;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 float y=max(0.,d.y);
 vec2 x=d.xz/(y+.08)*.054+vec2(TIME*.00075,0.);
 float clouds=texture(grit,x).g*.75+texture(grit,x*2.7).g*.25;
 float light=pow(max(0.,dot(d,normalize(vec3(-.54,.16,-.9)))),3.);
 vec3 base=mix(vec3(.73,.60,.59)+light*vec3(.32,.15,.036),vec3(.19,.235,.343),smoothstep(0.,.88,y));
 base+=vec3(.95,.86,.83)*(clouds-.54)*.36;
 base-=vec3(.17,.155,.12)*smoothstep(.48,.71,clouds)*smoothstep(.04,.47,y);
 COLOR=base;
}
