shader_type spatial;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D road_rough : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 accent : source_color;
uniform float snow;
uniform int planet;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz*.245;
 float s=COLOR.r;
 float wet=1.-COLOR.b;
 float macro=texture(dirt,uv*.107).r;
 vec2 grain_uv = uv + vec2(.021,-.04)*macro;
 vec3 soil=texture(dirt,grain_uv).rgb;
 vec3 road=texture(stone,uv*.81).rgb;
 float k=smoothstep(.04,.94,s+road.g*.29-soil.r*.22+macro*.13);
 vec3 base=mix(soil*tint,road,k);
 float gloss=mix(texture(rough,grain_uv).r,texture(road_rough,uv*.81).r,k);
 vec3 glow=vec3(0.);
 float frost=0.;
 if(planet==0){
   base*=vec3(1.,.51,.34)*(.84+.16*sin(.7*p.x+.47*p.z+6.*macro));
 }else if(planet==1){
   float moss=(1.-k)*smoothstep(.10,.51,macro+soil.g*.26);
   base=mix(base,base*vec3(.39,1.43,.44),moss*.87);
 }else if(planet==2 || planet==7){
   base=mix(base,vec3(dot(base,vec3(.31,.55,.14))),planet==7?.96:.63);
   if(planet==2){base*=vec3(1.13,.97,.86);}
 }else if(planet==3){
   base*=vec3(1.28,.86,.54);
 }else if(planet==4){
   base*=mix(vec3(.82,.59,.37),vec3(.29,.34,.36),wet);
 }else if(planet==5 || planet==8 || planet==9){
   float line = abs(sin(dot(p.xz,vec2(.12,.059))+macro*.47+soil.r*.11));
   float rift=1.-smoothstep(.0,.08,line);
   vec3 ice=planet==9 ? vec3(.79,.65,.59) : vec3(.53,.73,.92);
   base*=mix(ice,vec3(.41,.21,.15),rift*(planet==5?.84:.31));
   frost=.35+.33*rift;
 }else if(planet==6){
   float fault=1.-smoothstep(.001,.043,abs(macro+.29*soil.r-.245));
   glow=vec3(1.,.135,.018)*fault*(1.-k)*(.98+.23*sin(TIME*1.6+p.z*.55));
   base*=vec3(1.4,1.06,.43);
 }
 float variation=.71+.39*macro;
 ALBEDO=base*variation*COLOR.a*(1.-.41*COLOR.g)*(1.-.27*wet);
 ROUGHNESS=clamp(gloss+.07-.31*frost-.19*wet,.31,1.);
 EMISSION=glow;
 NORMAL_MAP=mix(texture(relief,grain_uv).rgb,texture(rock_relief,uv*.81).rgb,k);
 NORMAL_MAP_DEPTH=planet==5?.54:.91;
}
