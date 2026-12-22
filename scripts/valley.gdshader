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
 vec3 soil=texture(dirt,uv).rgb;
 vec3 road=texture(stone,uv*.72).rgb;
 float k=smoothstep(.15,.83,s+road.g*.29-soil.r*.22);
 float stain=texture(dirt,uv*.135).r;
 vec3 base=mix(soil*tint,road,k);
 float wet=1.0-COLOR.b;
 float gloss=mix(texture(rough,uv).r,texture(road_rough,uv*.72).r,k);
 vec3 light=vec3(0.);
 float metal=0.;
 if(planet==0 || planet==3 || planet==8){
   vec2 panel=abs(fract(p.xz*vec2(.35,.25))-.5);
   float seam=1.-smoothstep(.0,.015,min(panel.x,panel.y));
   float tape=smoothstep(.11,.33,s)*(1.-smoothstep(.51,.68,s));
   float stripe=step(.24,fract(p.z*.24));
   base*=1.-seam*.38;
   metal=planet==0?.41*k:.35*(1.-k);
   if(planet==3){light=accent*tape*stripe*1.35+vec3(.11,.57,.97)*seam*(1.-k)*.67;gloss*=.44;}
   else{base=mix(base,vec3(.95,.60,.13),tape*stripe*.64);}
 }else if(planet==1){
   float moss=(1.-k)*smoothstep(.15,.49,stain+soil.g*.28);
   base=mix(base,base*vec3(.47,1.26,.42),moss*.71);
 }else if(planet==2){
   base*=1.08+.063*sin(p.x*11.+sin(p.z*2.)*1.8+stain*3.)*(1.-k);
 }else if(planet==4){
   base=mix(base,vec3(.31,.67,.67)*base,wet);
 }else if(planet==5){
   base=mix(base,vec3(.64,.83,1.),snow*smoothstep(.25,.68,stain+.31-s*.32));
   gloss*=.59;
 }else if(planet==6){
   float fault=1.-smoothstep(.002,.036,abs(stain+.29*soil.r-.245));
   light=vec3(1.,.135,.018)*fault*(1.-k)*(.98+.23*sin(TIME*1.6+p.z*.55));
 }else if(planet==7){
   light=vec3(.42,.17,.89)*smoothstep(.53,.73,stain)*.6;
 }else{
   float gold=smoothstep(.30,.46,s)*(1.-smoothstep(.66,.77,s));
   light=vec3(.88,.52,.11)*gold;
   metal=.34*gold;
 }
 // Diffuse falloff for bright pavement, pale ice and polished marble.
 float exposure = (planet==2 || planet==9) ? .57 : ((planet==0 || planet==4 || planet==5) ? .68 : .91);
 float patina = smoothstep(.05,.58,stain*1.1+soil.g*.17);
 float mineral = mix(.76,1.08,patina);
 ALBEDO=base*exposure*mineral*COLOR.a*(1.-.41*COLOR.g)*(1.-.27*wet);
 ROUGHNESS=clamp(gloss+.08-.12*s-.19*wet,.24,1.);
 EMISSION=light;
 METALLIC=metal;
 NORMAL_MAP=mix(texture(relief,uv).rgb,texture(rock_relief,uv*.72).rgb,k);
 NORMAL_MAP_DEPTH=planet==5?.46:.78;
}
