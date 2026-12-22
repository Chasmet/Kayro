shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 vec3 col=mix(haze,zenith,smoothstep(-.06,.64,d.y));
 // A narrow scattering lobe and a second distant moon on the western horizon.
 float glow=max(0.,dot(d,normalize(vec3(.64,.55,-.56))));
 col+=vec3(.24,.18,.12)*pow(glow,12.)+vec3(.71,.63,.39)*pow(glow,180.);
 float moon=length(d-normalize(vec3(-.44,.32,-1.)));
 col=mix(col,haze*.72+vec3(.22,.16,.13),.71*(1.-smoothstep(.039,.042,moon)));
 vec3 axis=normalize(vec3(.13,.21,-1.));
 float r=length(d-axis);
 float orbit=length(vec2((d.x-axis.x),((d.y-axis.y)+.24*(d.x-axis.x))*4.));
 if(d.z<0. && orbit<.28 && orbit>.163) col+=vec3(.57,.48,.35)*(.44+.24*sin(orbit*550.));
 if(r<.131){
   vec3 norm=normalize(d-axis+vec3(0.,0.,sqrt(max(.0,.131*.131-r*r))));
   float sun=max(0.,dot(norm,normalize(vec3(-.72,.5,.25))));
   float bands=.85+.14*texture(cloud_map,vec2(d.x*3.,d.y*9.)).r;
   col=mix(col,haze*.38+vec3(.67,.58,.52)*bands*sun,.88);
 }
 col+=vec3(.17,.3,.43)*exp(-abs(r-.131)*120.);
 vec2 uv=d.xz/max(.03,d.y+.085);
 float n=texture(cloud_map,uv*.16).r;
 float clouds=smoothstep(.42,.73,n+.14*texture(cloud_map,uv*.58).r);
 COLOR=mix(col,vec3(.88,.9,.95)*(.52+.55*n),clouds*smoothstep(.0,.13,d.y)*.71);
}
