shader_type spatial;
// The same rock texture as the scattered boulders. No extra image to load.
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool lightweight = false;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 accent : source_color;
uniform float snow;
uniform int planet;
varying vec3 p;
varying vec3 slope_normal;
void vertex(){
 p=VERTEX;
 slope_normal=NORMAL;
}
void fragment(){
 vec2 uv=p.xz*.245;
 float s=COLOR.r;
 // Interpolated height works even where the river cuts across a coarse triangle.
 float wet=0.;
 if(planet==1 || planet==4 || planet==5){
   wet=(1.-smoothstep(-.64,.63,p.y))*(.82+.18*(1.-COLOR.b))*smoothstep(6.,12.,p.z);
 }
 float grade=1.-abs(normalize(slope_normal).y);
 float steep=smoothstep(.12,.50,grade);
 vec3 patches=texture(dirt,uv*.107).rgb;
 float macro=patches.r;
 // Weathered boundaries, loose pebbles and a compacted centre follow the path mask.
 vec2 grain_uv=uv+vec2(.073,-.09)*macro;
 vec2 path_uv=uv*.81+vec2(-.023,.031)*patches.g;
 vec3 soil=texture(dirt,grain_uv).rgb;
 vec3 road=texture(stone,path_uv).rgb;
 float edge=s*(1.-s)*4.;
 float relief_mask=road.g*.64-soil.r*.56+patches.g*.33-.12;
 float k=smoothstep(.13,.79,s+edge*relief_mask);
 float border=edge*(1.-smoothstep(.0,.37,abs(k-.51)));
 vec3 base=mix(soil*tint,road*(.88+.20*s),k)*(1.-.23*border);
 float gloss=mix(texture(rough,grain_uv).r,texture(road_rough,path_uv).r,k);
 if(!lightweight){
   // The flank of a ridge needs vertical UVs or its rock strata stretch uphill.
   vec2 axis=abs(slope_normal.xz);
   float blend=axis.x/max(axis.x+axis.y,.001);
   vec2 strata=vec2(.166,.235);
   vec3 west=texture(cliff,p.zy*strata).rgb;
   vec3 north=texture(cliff,p.xy*strata).rgb;
   vec3 rock=mix(north,west,smoothstep(.21,.79,blend));
   float exposed=steep*(1.-k*.69);
   base=mix(base,rock*tint*(.93+.26*patches.g),exposed*.9);
   // Reduced tiling at distance, with close-up grain retained on the walking surface.
   vec3 breakup=texture(dirt,vec2(uv.x-uv.y,uv.x+uv.y)*.243).rgb;
   base*=.91+.26*breakup.g;
   gloss=mix(gloss,.89,exposed);
 }
 vec3 glow=vec3(0.);
 float frost=0.;
 if(planet==0){
   base*=vec3(1.,.51,.34)*(.84+.16*sin(.7*p.x+.47*p.z+6.*macro));
 }else if(planet==1){
   float moss=(1.-k)*(1.-steep)*smoothstep(.08,.47,macro+soil.g*.32+wet*.28);
   base=mix(base,base*vec3(.39,1.43,.44),moss*.87);
 }else if(planet==2 || planet==7){
   base=mix(base,vec3(dot(base,vec3(.31,.55,.14))),planet==7?.96:.63);
   if(planet==2){base*=vec3(1.13,.97,.86);}
 }else if(planet==3){
   base*=vec3(1.28,.86,.54);
 }else if(planet==4){
   base*=mix(vec3(.82,.59,.37),vec3(.29,.34,.36),wet);
 }else if(planet==5 || planet==8 || planet==9){
   float line = abs(sin(dot(p.xz,vec2(.12,.059))+macro*.73+soil.r*.11+grade*.6));
   float rift=1.-smoothstep(.0,.08,line);
   vec3 ice=planet==9 ? vec3(.79,.65,.59) : vec3(.53,.73,.92);
   base*=mix(ice,vec3(.41,.21,.15),rift*(planet==5?.84:.31));
   frost=.35+.33*rift;
 }else if(planet==6){
   float fault=1.-smoothstep(.001,.043,abs(macro+.29*soil.r-.245));
   glow=vec3(1.,.135,.018)*fault*(1.-k)*(.98+.23*sin(TIME*1.6+p.z*.55));
   base*=vec3(1.4,1.06,.43);
 }
 // Damp mineral line and pale frost at the edges of the ice.
 float shore=wet*(1.-wet)*4.;
 base=mix(base,base*vec3(.72,.79,.78),shore*.64);
 base+=snow*vec3(.15,.23,.26)*shore;
 float variation=.77+.37*macro;
 ALBEDO=base*variation*COLOR.a*(1.-.41*COLOR.g)*(1.-.27*wet);
 ROUGHNESS=clamp(gloss+.07-.31*frost-.19*wet,.31,1.);
 EMISSION=glow;
 NORMAL_MAP=mix(texture(relief,grain_uv).rgb,texture(rock_relief,path_uv).rgb,k);
 NORMAL_MAP_DEPTH=(planet==5?.54:.92)*(1.-.63*steep)*(1.-.35*wet);
}
