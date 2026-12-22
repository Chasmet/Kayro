shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 planet : source_color;
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform int world_index = 0;
uniform vec4 body_params = vec4(.114,.112,.103,-.24);
uniform float stars = .18;
uniform float clouds = .61;
uniform bool lightweight = false;

// Dot products keep the disc circular off axis. No time uniform to invalidate
// the sky radiance map each frame on mobile.
float star_field(vec3 d) {
	vec3 grid = d*123.;
	vec3 cell = floor(grid);
	vec3 seed = fract(cell*vec3(.1031,.1030,.0973));
	seed += dot(seed,seed.yzx+33.33);
	float k = fract((seed.x+seed.y)*seed.z);
	vec3 p = fract(grid)-.5;
	return smoothstep(.91,1.,k)*(1.-smoothstep(.002,.027,dot(p,p)));
}

float circle(vec3 d, vec3 axis, float radius) {
	float r = length(d-normalize(axis));
	return 1.-smoothstep(radius-.0015,radius+.0015,r);
}

float halo(float r, float centre, float width) {
	return 1.-smoothstep(width*.33,width,abs(r-centre));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = mix(haze,zenith,smoothstep(-.075,.44,d.y));
	vec2 uv = d.xz/max(.055,d.y+.085);
	float noise = texture(cloud_map,uv*.136).r;
	float detail = lightweight ? noise : texture(cloud_map,uv*.51).r;
	float air = smoothstep(-.02,.12,d.y);

	if(stars>.0) {
		col += air*stars*star_field(d)*vec3(1.,.98,1.22);
	}
	if(world_index==5) {
		// Curtains of polar light spanning both sides of the fjord.
		float wave = d.y-.19-.078*sin(d.x*7.+d.z*3.)-.041*sin(13.*d.x);
		float strands = .73+.27*sin(185.*d.x+6.*detail);
		col += mix(vec3(.12,.95,.72),vec3(.33,.22,.96),smoothstep(.0,.16,wave))
			*strands*smoothstep(-.016,.01,wave)*(1.-smoothstep(.01,.20,wave));
	}
	if(world_index==7 || world_index==9) {
		float lane = abs(d.y+.57*d.x+.21*d.z+.09*(detail-.5));
		col += (.09+.54*noise)*(1.-smoothstep(.0,.24,lane))
			*(world_index==7 ? vec3(.54,.42,1.) : vec3(.42,.27,.68));
	}
	if(world_index==2) {
		col += vec3(1.,.51,.18)*circle(d,vec3(-.03,.095,-1.),.029);
		col += vec3(1.,.87,.53)*circle(d,vec3(-.146,.146,-1.),.052);
	} else if(world_index==1 || world_index==4) {
		col += vec3(.92,.98,.89)*circle(d,vec3(.137,.103,-1.),.026)*(world_index==1 ? .78 : .0);
		float sun = max(0.,dot(d,normalize(vec3(-.35,.48,-1.))));
		col += vec3(.69,.64,.41)*pow(sun,42.);
	} else if(world_index==3 || world_index==8) {
		// A strip of illuminated orbital traffic above the city and the fortress.
		float band = d.y+.22*d.x+.115*d.z;
		float points = smoothstep(.75,.99,cos(d.x*105.));
		col += planet*(.35+points)*halo(band,.0,.0036);
		col += planet*.17*halo(band,.0,.014);
	}
	vec3 axis = normalize(vec3(body_params.xy,-1.));
	vec3 east = normalize(vec3(-axis.z,0.,axis.x));
	vec3 north = cross(east,axis);
	vec2 pos = vec2(dot(d,east),dot(d,north))/body_params.z;
	float r = length(pos);
	if(dot(d,axis)>.0) {
		if(world_index==9) {
			float crown = halo(r,1.,.067)+.68*halo(r,1.34,.039)+.32*halo(r,2.,.026);
			col += planet*(2.*crown+.45*exp(-r*.8));
			col += vec3(1.,.96,.79)*(1.-smoothstep(.12,.57,r));
		} else if(world_index==6) {
			float fire = halo(r,1.,.13);
			col = mix(vec3(.061,.026,.057),col,smoothstep(.98,1.02,r));
			col += planet*(1.9*fire+.44*halo(r,1.,.71)*(1.+detail));
		} else {
			bool rings = world_index==0 || world_index==3 || world_index==7;
			float tilt = body_params.w;
			float side = pos.y+tilt*pos.x;
			float orbit = length(vec2(pos.x-tilt*pos.y,side*3.84));
			if(r<1.04) {
				float z = sqrt(max(.0,1.-r*r));
				float lit = max(.0,dot(vec3(pos,z),normalize(vec3(-.75,.48,.29))));
				float bands = .69+.44*texture(cloud_map,vec2(pos.x*.17,side*.77)).r;
				vec3 globe = haze*.17+planet*(.18+lit*bands);
				globe += planet*.47*halo(r,1.,.12);
				col = mix(col,globe,1.-smoothstep(.97,1.02,r));
			}
			if(rings && (r>1. || side<.0)) {
				float belt = smoothstep(1.23,1.28,orbit)*(1.-smoothstep(2.07,2.13,orbit));
				float grooves = .58+.18*cos(orbit*47.)+.14*cos(orbit*17.);
				col = mix(col,mix(planet,vec3(1.),.61),belt*grooves*(1.-halo(orbit,1.73,.048)));
			}
			col += planet*.18*halo(r,1.,.24);
		}
	}
	float cover = smoothstep(.41,.72,noise+.21*(detail-.35))*air*clouds;
	vec3 vapour = mix(haze,vec3(1.),.68)*(.59+.55*detail);
	if(world_index==6 || world_index==8) vapour = mix(zenith,haze,.29*detail);
	if(world_index==3 || world_index==7) vapour = mix(zenith,planet,.36*noise);
	COLOR = mix(col,vapour,cover);
}
