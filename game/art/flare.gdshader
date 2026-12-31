shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,blend_add,depth_draw_never;
uniform vec3 tint=vec3(1.);
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 float s=clamp(1.-length(UV*2.-1.),0.,1.);
 ALBEDO=tint*(.47*s*s+pow(s,8.)*.85);
 ALPHA=1.;
}
