shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 mountain : source_color;
uniform vec3 sunlight : source_color;
uniform vec3 sun_dir = vec3(.54,.42,-.73);
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D bedrock : repeat_enable, filter_linear_mipmap;
uniform sampler2D crags : repeat_enable, filter_linear;
uniform int world_index = 0;
uniform float clouds = .61;
uniform bool lightweight = false;

// Only the Sun is rendered as a disc. Cloudless worlds retain dark daytime skies.
uniform vec3 weather = vec3(0.,0.,1.);
void sky() {
	vec3 d = EYEDIR;
	float falloff = world_index==9 ? .13 : .57;
	vec3 col = mix(haze,zenith,smoothstep(.0,falloff,d.y));
	float facing_sun = max(0.,dot(d,sun_dir));
	float disc = length(d-sun_dir);
	float radius = world_index==2 ? .012 : (world_index==1 ? .005 : .003);
	if (clouds>.0) {
		vec2 uv = d.xz/max(.08,d.y+.086) + weather.x*vec2(1.,.32);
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
	// Profiles wrap at the back of the camera. All azimuth frequencies are integral.
	if (d.y < .319) {
		float az = atan(d.x,-d.z+.0000001)/6.2831853;
		vec3 levels = texture(crags,vec2(az,.5)).rgb / vec3(3.,4.,7.);
		float h = d.y;
		float top = max(levels.x,max(levels.y,levels.z));
		if (h < top+.002) {
			// Project strata along the slope. A second coordinate system follows
			// the gullies diagonally across each buttress, including below y=0.
			vec2 sweep = vec2(az*12.+h*1.73,h*3.71-az*3.);
			float drape = texture(cloud_map,sweep).r-.5;
			float skew = h*.133+.012*drape;
			float fold = texture(crags,vec2(az+skew,.5)).a-.5;
			vec2 uv = vec2(az*18.-h*2.7+fold*.21,h*4.12+drape*.19);
			float grain = dot(texture(bedrock,uv).rgb,vec3(.29,.57,.14))-.47;
			float cleft = lightweight ? drape : texture(cloud_map,vec2(az*31.+h*5.2,h*9.4+fold*.27)).r-.5;
			float relief = clamp(.88+.62*fold+.36*drape+.41*cleft+.61*grain,.45,1.19);
			float air = clouds>.0 ? .43 : .10;
			if(world_index==3 || world_index==4) air = .62;
			if(world_index==9) air = .31;
			float depth = 1.-smoothstep(-.018,.126,h);
			vec3 high = mountain*relief;
			vec3 mid = mountain*(.67-.32*fold+.28*cleft+.49*grain);
			vec3 low = mountain*(.46+.33*drape+.37*grain);
			if(world_index==0){
				float layers = sin(363.*h+3.1*drape+1.3*cleft);
				high *= .99+.093*layers;
				mid *= vec3(1.11,.94,.86)*(.98+.059*layers);
			}
			if(world_index==1){
				float snow = smoothstep(.104,.159,h+.091*drape+.074*cleft+.081*fold);
				high = mix(high,vec3(.87,.92,.99)*relief,snow);
				mid *= vec3(.73,.97,.90);
				low *= vec3(.55,.89,.64);
			}
			if(world_index==5 || world_index==9) {
				high += vec3(.13,.14,.16)*smoothstep(.012,.062,h+.041*cleft);
				mid *= vec3(.86,.95,1.05);
			}
			high = mix(high,haze,air+.16*depth);
			mid = mix(mid,haze,.66*air+.09*depth);
			low = mix(low,haze,.31*air+.04*depth);
			col = mix(col,high,1.-smoothstep(levels.x-.0015,levels.x+.0015,h));
			col = mix(col,mid,1.-smoothstep(levels.y-.0015,levels.y+.0015,h));
			col = mix(col,low,1.-smoothstep(levels.z-.0015,levels.z+.0015,h));
		}
	}
	COLOR = col * weather.z * (1. - .12 * weather.y);
}
