shader_type spatial;
uniform bool aquatic;
uniform sampler2D skin_map : source_color, filter_linear_mipmap;
uniform float surge;
void vertex(){
	if(aquatic){
		float tail = 1.-smoothstep(-4.,2.8,VERTEX.z);
		VERTEX.x += sin(TIME*3.8+VERTEX.z*1.1)*tail*tail*(.83+surge);
		VERTEX.y += cos(TIME*3.+VERTEX.z)*.07+surge*VERTEX.z*.09;
	}else{
		float wing = smoothstep(.16,.42,abs(VERTEX.x));
		VERTEX.y += wing*sin(TIME*4.6)*(.09+surge*.11);
		VERTEX.z += smoothstep(-.2,.56,VERTEX.y)*(.013*sin(TIME*3.)+surge*.11);
	}
}
void fragment(){
	vec4 tex = texture(skin_map, UV);
	if(!aquatic && tex.a < .24){discard;}
	ALBEDO = aquatic ? COLOR.rgb : tex.rgb;
	ROUGHNESS = aquatic ? .29 : .57;
	METALLIC = .17;
	EMISSION = ALBEDO*(.17+surge*.45);
}
