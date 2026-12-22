shader_type spatial;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap;
uniform int zone;
uniform vec3 tint : source_color;
varying vec2 world_xz;

void vertex(){
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment(){
	// Metre-based mapping keeps the same ripple size on the long seas and short rivers.
	bool lake=zone==4 || zone==6;
	float clock=zone==5 ? .0 : TIME;
	if(zone==6){clock*=.25;}
	vec2 uv=world_xz*(lake?.086:.167);
	vec3 flow=texture(bump,uv+vec2(.015,.082)*clock).rgb;
	vec2 cross_uv=vec2(.8*uv.x+.6*uv.y,.8*uv.y-.6*uv.x);
	vec3 ripple=texture(bump,cross_uv*vec2(1.83,1.52)+vec2(-.024,.046)*clock).rgb;
	vec2 small=ripple.rg-.5;
	vec2 waves=flow.rg-.5+vec2(.8*small.x-.6*small.y,.8*small.y+.6*small.x)*.70;
	float current=lake ? .58 : 1.-smoothstep(.025,.25,abs(UV.x-.5));
	float bank=1.-current;
	float swell=.5+.5*sin(dot(world_xz,vec2(.42,.71))+.92*clock+2.6*flow.r);
	float foam=smoothstep(.23,.52,length(waves)+bank*.17+swell*.08)*(.15+.65*bank);
	float glint=1.-clamp(dot(NORMAL,VIEW)+waves.x*.13,0.,1.);
	glint=glint*glint*glint;
	vec3 sky=zone==4 ? vec3(.50,.32,.14) : vec3(.21,.34,.42);
	ALBEDO=mix(tint*1.22,tint*.52,current)*(.88+.21*swell)+sky*glint;
	ALBEDO=mix(ALBEDO,zone==4 ? vec3(.50,.43,.28) : vec3(.73,.87,.91),foam);
	NORMAL_MAP=vec3(.5+waves*.59,1.);
	NORMAL_MAP_DEPTH=.36;
	ROUGHNESS=.18+.24*foam+.08*bank;
	SPECULAR=.44;
	if(zone==5){
		// The frozen channel on Europa has immobile fissures, not flowing foam.
		float fissure=1.-smoothstep(.0,.036,abs(sin(dot(world_xz,vec2(.32,.08))+flow.r*.42+ripple.g*.16)));
		ALBEDO=mix(tint*vec3(.54,.77,.91),vec3(.75,.87,.96),.31*bank+.32*fissure+.23*glint);
		ROUGHNESS=.32+.25*fissure;
		NORMAL_MAP_DEPTH=.12;
	}
	if(zone==6){
		// The caldera has a slowly cooling crust and brighter moving seams.
		float crust=abs(flow.g+.61*ripple.r+.15*swell-.88);
		float hot=1.-smoothstep(.012,.138,crust);
		EMISSION=mix(vec3(.48,.037,.005),vec3(1.,.34,.04),hot*hot)*hot*1.65;
		ALBEDO=tint*(.11+.17*flow.r);
		ROUGHNESS=.85-.4*hot;
	}
}
