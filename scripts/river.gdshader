shader_type spatial;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap;
uniform int zone;
uniform vec3 tint : source_color;
varying vec2 world_xz;

// Two nearest cells produce continuous fissures. Keep the high-frequency normal
// texture out of the molten mask so distant lava doesn't sparkle pixel by pixel.
vec2 plates(vec2 at) {
	vec2 cell = floor(at);
	vec2 local = fract(at);
	float first = 8.0;
	float second = 8.0;
	float shade = 0.0;
	for(int y=-1; y<=1; y++){
		for(int x=-1; x<=1; x++){
			vec2 off=vec2(float(x),float(y));
			vec3 h=fract(vec3((cell+off).xyx)*vec3(.1031,.1030,.0973));
			h+=dot(h,h.yzx+33.33);
			vec2 seed=fract((h.xx+h.yz)*h.zy);
			vec2 delta=off+.22+.56*seed-local;
			float d=dot(delta,delta);
			second=min(second,max(first,d));
			if(d<first){first=d; shade=seed.x;}
		}
	}
	return vec2(sqrt(second)-sqrt(first),shade);
}

vec2 distort(vec2 p,float t){
	return p+vec2(.24*sin(p.y*1.7+t)+.06*sin(p.x*5.+p.y*3.),
		.25*cos(1.6*p.x-t)+.058*cos(p.y*6.-p.x*4.));
}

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
		vec2 plate_info=plates(distort(world_xz*vec2(.78,.51),0.));
		float aa=clamp(fwidth(plate_info.x),.006,.095);
		float gap=1.-smoothstep(.0,.032+aa,plate_info.x);
		float rim=1.-smoothstep(.025,.15+aa,plate_info.x);
		float drift=.5+.24*sin(world_xz.y*1.3+world_xz.x)+.26*plate_info.y;
		vec3 blue=mix(vec3(.053,.21,.33),vec3(.39,.75,.91),drift);
		vec3 snow=mix(blue,vec3(.79,.92,.99),.39*rim+.17*bank+.16*glint);
		ALBEDO=mix(snow,vec3(.025,.097,.18),gap*.86);
		ROUGHNESS=.21+.38*rim;
		NORMAL_MAP_DEPTH=.1;
	}
	if(zone==6){
		vec2 p=world_xz*.36;
		vec2 plate_info=plates(distort(p+vec2(.025,.034)*clock,clock*.27));
		float aa=clamp(fwidth(plate_info.x),.006,.12);
		float flow_heat=.5+.25*sin(p.x*2.7+p.y*.8+clock*.61)+.25*cos(p.y*2.1-p.x+clock*.4);
		float width=.047+.12*flow_heat;
		float hot=1.-smoothstep(width*.18,width+aa,plate_info.x);
		float glow=1.-smoothstep(width*.4,.39+aa,plate_info.x);
		vec3 crust=mix(vec3(.021,.012,.014),vec3(.10,.047,.03),plate_info.y);
		ALBEDO=crust*(.69+.41*flow.g);
		EMISSION=vec3(.68,.042,.005)*glow*glow+vec3(1.,.34,.018)*hot*hot*(.8+flow_heat);
		ROUGHNESS=.89-.43*hot;
		NORMAL_MAP_DEPTH=.20;
	}
}
