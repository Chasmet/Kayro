shader_type spatial;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
void fragment() {
	vec2 uv = vec2(UV.x*2.7,UV.y*25.0);
	vec3 flow = texture(bump,uv + vec2(.015,.082)*TIME).rgb;
	vec3 ripple = texture(bump,uv*vec2(1.83,1.52) + vec2(-.024,.046)*TIME).rgb;
	float current = 1.0-smoothstep(.04,.44,abs(UV.x-.5));
	float glint = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	float foam = smoothstep(.58,.79,flow.r*ripple.g+0.12*(1.0-current));
	ALBEDO = mix(tint*vec3(1.12,1.18,1.14),tint*.45,current)+vec3(.21,.32,.38)*glint+foam*.36;
	NORMAL_MAP = mix(flow,ripple,.51);
	NORMAL_MAP_DEPTH = .26;
	ROUGHNESS = .23+.18*foam;
	SPECULAR = .38;
}
