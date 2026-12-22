shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 mountain : source_color;
uniform vec3 sunlight : source_color;
uniform vec3 sun_dir = vec3(.54,.42,-.73);
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D crags : repeat_enable, filter_linear;
uniform int world_index = 0;
uniform float clouds = .61;
uniform bool lightweight = false;

// Only the Sun is rendered as a disc. Cloudless worlds retain dark daytime skies.
// No TIME, screen reads or animated radiance maps.
void sky() {
	vec3 d = EYEDIR;
	float falloff = world_index==9 ? .13 : .57;
	vec3 col = mix(haze,zenith,smoothstep(.0,falloff,d.y));
	float facing_sun = max(0.,dot(d,sun_dir));
	float disc = length(d-sun_dir);
	float radius = world_index==2 ? .012 : (world_index==1 ? .005 : .003);
	if (clouds>.0) {
		vec2 uv = d.xz/max(.08,d.y+.086);
		float broad = texture(cloud_map,uv*.104).r;
		float detail = lightweight ? broad : texture(cloud_map,uv*.51).r;
		float cover = smoothstep(.44,.67,broad+.19*(detail-.45));
		float density = clouds*smoothstep(.03,.24,d.y)*cover;
		vec3 vapour = mix(haze,sunlight,.68)*(.59+.64*detail);
		if (world_index==3 || world_index==4) {
			float layer = texture(cloud_map,uv*vec2(.03,.12)).r;
			vapour = mix(zenith,haze,.65*layer+.37*broad);
			density = clouds*(.51+.44*cover);
		}
		col = mix(col,vapour,density);
		col += sunlight*(.27*pow(facing_sun,18.)+.31*pow(facing_sun,210.));
	} else {
		col += sunlight*.12*pow(facing_sun,680.);
	}
	if(world_index!=3 && world_index!=4){
		col += 1.7*sunlight*(1.-smoothstep(radius*.7,radius+.0016,disc));
	}
	if (d.y<.35) {
		float az = atan(d.x,-d.z+.0000001)/6.2831853;
		vec4 relief = texture(crags,vec2(az,.5));
		float edge = relief.r/2.7;
		float spur = relief.g/3.5;
		float h = max(.0,d.y);
		float grain = texture(cloud_map,vec2(az*18.+h*.65,h*4.6)).r;
		// Combine the valley illumination profile with layered bedrock,
		// breaking up the straight vertical bands near the skyline.
		float stratum = texture(cloud_map,vec2(az*12.,h*25.+grain*.61)).r;
		float exposure = mix(.72,1.03,relief.b)+.57*(stratum-.5);
		vec3 wall = mountain*(exposure+.23*(grain-.5));
		if(world_index==1){
			float cap = smoothstep(.137,.184,h+.075*(grain-.55)+.05*(relief.b-.5));
			wall = mix(wall,vec3(.86,.91,.98)*exposure,cap);
		}
		if(world_index==0 || world_index==8){
			wall *= .95+.065*sin(265.*h+5.*grain);
		}
		if(world_index==5 || world_index==9){
			wall += vec3(.17,.18,.19)*smoothstep(.074,.131,h+.03*grain);
		}
		float air = clouds>.0 ? .35 : (world_index==9 ? .16 : .07);
		wall = mix(wall,haze,air+.16*(1.-smoothstep(.0,.11,h)));
		vec3 ridge = mountain*(.53+.22*relief.a+.12*grain);
		if(world_index==1) ridge *= vec3(.69,.86,.75);
		ridge = mix(ridge,haze,.68*air);
		col = mix(col,wall,1.-smoothstep(edge-.0015,edge+.0015,h));
		col = mix(col,ridge,1.-smoothstep(spur-.0015,spur+.0015,h));
	}
	COLOR = col;
}
