shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
void fragment(){
 ALBEDO=vec3(.041,.029,.062);
 ALPHA=.78*max(0.,1.-length(UV*2.-1.));
}
