shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, blend_mix, depth_draw_never;
varying vec4 paint;
void vertex(){
	paint = COLOR;
}
void fragment(){
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
