shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene: hint_screen_texture,repeat_disable,filter_nearest;
void fragment(){
 vec2 screen=1./SCREEN_PIXEL_SIZE;
 float px=max(1.,floor(screen.y/405.+.5));
 vec2 cell=floor(SCREEN_UV*screen/px);
 vec3 c=textureLod(scene,(cell+.5)*px*SCREEN_PIXEL_SIZE,0.).rgb;
 float lum=dot(c,vec3(.27,.61,.12));
 float dust=fract(52.982*fract(dot(cell,vec2(.06711056,.00583715))));
 vec2 xy=UV*2.-1.;
 c=mix(vec3(lum),c,1.094);
 c=(c-vec3(.39,.4,.385))*1.12+vec3(.405,.412,.4);
 c*=1.-.34*smoothstep(.29,1.81,dot(xy,xy));
 c+=vec3(.006,.0,.017)*(1.-lum);
 float noise=mix(mod(cell.x+cell.y,2.),dust,.53)-.5;
 COLOR=vec4(floor(c*45.+.5+noise*1.29)/45.,1.);
}
