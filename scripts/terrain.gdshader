shader_type spatial;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool detailed = false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 stone : source_color;
uniform vec3 vein : source_color;
uniform float metal;
uniform float frost;
uniform float lava;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec2 uv = abs(wn.y) > 0.6 ? wp.xz : (abs(wn.x)>0.6 ? wp.zy : wp.xy);
	float a = texture(grain,uv*.074).r;
	float b = texture(grain,uv*.38+a*.13).r;
	float detail = texture(grain,uv*1.9).r;
	vec2 panel = abs(fract(uv*vec2(.5,.33)+.5)-.5);
	float edge = min(panel.x,panel.y);
	float joints = smoothstep(.003,.014,edge);
	float strata = a*.57+b*.31+detail*.12;
	float crack = 1.-smoothstep(.0,.021,abs(strata-.49));
	float trim = smoothstep(.013,.016,edge)*(1.-smoothstep(.016,.022,edge));
	float h = strata - .08*crack + metal*(.12*joints+.04*trim);
	ALBEDO = mix(stone*(.43+strata*1.45),vein, .042*b+frost*.105*a) * mix(1.,.28+.72*joints,metal) + trim*metal*.13;
	if(detailed){
		vec3 surface=texture(paving,uv*.22).rgb;
		ALBEDO=mix(ALBEDO,surface*(.72+.48*strata),.78);
	}
	ROUGHNESS = clamp(.93-.38*metal-.49*frost-.25*b,.15,.96);
	METALLIC = .57*metal;
	EMISSION = vein*(lava*crack*(.7+.3*sin(TIME*1.6+wp.z))+.025*trim*metal);
	vec3 r1 = cross(dFdy(VERTEX),NORMAL);
	vec3 r2 = cross(NORMAL,dFdx(VERTEX));
	float det = dot(dFdx(VERTEX),r1);
	NORMAL = normalize(max(abs(det),.0000001)*NORMAL-.16*sign(det)*(dFdx(h)*r1+dFdy(h)*r2));
}
