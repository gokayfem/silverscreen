export const waterSource=`
uniform highp sampler2D disp0,disp1,disp2,slope0,slope1,slope2,slope3;
vec3 offsetSea(vec2 p,float footprint){
 vec3 lod=max(vec3(0.),log2(256.*footprint/vec3(600.,85.,12.)));
 return textureLod(disp0,p/600.,lod.x).xyz+textureLod(disp1,p/85.,lod.y).xyz+textureLod(disp2,p/12.,lod.z).xyz;
}
vec3 seaNormal(vec2 p,float footprint,out float variance){
 vec4 lv=max(vec4(0.),log2(256.*footprint/vec4(600.,85.,12.,2.1)));
 vec4 a=textureLod(slope0,p/600.,lv.x),b=textureLod(slope1,p/85.,lv.y);
 vec4 c=textureLod(slope2,p/12.,lv.z),d=textureLod(slope3,p/2.1,lv.w);
 vec2 slope=a.xy+b.xy+c.xy+d.xy;
 vec2 variance2=(a.zw-a.xy*a.xy)+(b.zw-b.xy*b.xy)+(c.zw-c.xy*c.xy)+(d.zw-d.xy*d.xy);
 variance=max(.0,variance2.x+variance2.y);
 return normalize(vec3(-slope.x,1.,-slope.y));
}`
