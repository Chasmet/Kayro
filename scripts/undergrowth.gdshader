shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap;
uniform float wind = 0.0;
uniform vec4 bent_zones[8];
varying vec3 tint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float phase = TIME * 1.63 + dot(base.xz, vec2(0.61, 0.39));
	float gust = sin(phase) + 0.42 * sin(phase * 2.43);
	VERTEX.xz += vec2(1.0,0.42) * (gust * (1. + .45*sin(TIME*.071)) * wind * UV.y * UV.y);
	if(wind>0.0){
		float flattened=0.;
		for(int i=0;i<8;i++){
			vec4 zone=bent_zones[i];
			if(zone.w>0.0){flattened=max(flattened,1.-smoothstep(.20,zone.w,length(base.xz-zone.xz)));}
		}
		VERTEX.y*=1.-.78*flattened;
		VERTEX.xz+=vec2(.10,.24)*flattened*UV.y;
	}
	tint = COLOR.rgb * (0.96 + 0.12 * sin(base.x * 2.85 + base.z));
}
void fragment() {
	vec3 grain = texture(fibres,UV * vec2(0.38,0.81)).rgb;
	float vein = 1.0 - smoothstep(0.0, 0.075, abs(UV.x - 0.5));
	ALBEDO = tint * (0.72 + grain * 0.74 + vein * 0.12);
	ROUGHNESS = 0.81;
}
