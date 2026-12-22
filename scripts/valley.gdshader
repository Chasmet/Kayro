shader_type spatial;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float snow;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz*.245;
 float s=COLOR.r;
 vec3 grass=texture(dirt,uv).rgb;
 vec3 rock=texture(stone,uv*.7).rgb;
 float mixval=smoothstep(.15,.83,s+rock.g*.38-grass.r*.24);
 float stain=texture(dirt,uv*.11).r;
 vec3 base=mix(1.04*grass*tint,rock,mixval);
 float wet=1.0-COLOR.b;
 float frost=snow*smoothstep(.15,.6,stain+.46-s);
 float moss=(1.0-mixval)*smoothstep(.24,.57,stain+grass.g*.16);
 base=mix(base,base*vec3(.54,.91,.46),moss*.62);
 base=mix(base*(.71+stain*.79),vec3(.77,.85,.94),frost);
 ALBEDO=.74*base*(1.0-.45*COLOR.g)*(1.0-.31*wet);
 ROUGHNESS=clamp(texture(rough,uv).r+.13-.19*s-.30*wet,.28,1.);
 NORMAL_MAP=mix(texture(relief,uv).rgb,texture(rock_relief,uv*.7).rgb,mixval);
 NORMAL_MAP_DEPTH=.73-.2*frost;
}
