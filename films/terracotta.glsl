uniform highp sampler2D geology,evergreen,deciduous;
uniform float divider;
bool revised(){return true;}
float siteHash(vec2 p){vec3 q=fract(p.xyx*vec3(.109,.113,.105));q+=dot(q,q.yzx+34.3);return fract((q.x+q.y)*q.z);}
vec3 grains(vec2 p,float footprint){
 float lod=clamp(log2(max(.8,1024.*footprint)),0.,9.);
 vec3 a=textureLod(geology,p,lod).rgb;
 vec3 b=textureLod(geology,mat2(1.71,-1.32,1.32,1.71)*p+.24,lod+1.1).rgb;
 return mix(a,b,.31);
}
vec3 weatherRock(inout vec3 N,vec3 P,float freq,float px,float relief){
 vec3 k=N*N;k*=k;k/=max(.001,dot(k,vec3(1.)));
 vec3 a=textureLod(geology,P.zy*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 b=textureLod(geology,P.xz*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 c=textureLod(geology,P.xy*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 m=k.x*a+k.y*b+k.z*c;
 vec3 g=vec3(a.r-a.b,b.r-b.b,c.r-c.b);
 N=normalize(N+relief*(g-N*dot(N,g)));
 return m;
}
vec4 stand(highp sampler2D tex,vec2 coord,float index,float px){
 if(min(coord.x,coord.y)<.004||max(coord.x,coord.y)>.996)return vec4(0.);
 vec2 uv=(vec2(mod(index,4.),1.-floor(index*.25))+coord)*vec2(.25,.5);
 vec4 tree=textureLod(tex,uv,clamp(log2(max(1.,px*940.)),0.,5.));
 tree.rgb/=max(.01,tree.a);
 tree.a=smoothstep(.21,.59,tree.a);
 return tree;
}

uniform highp sampler3D airVolume;
uniform float hazeGain;
// A continuous periodic density field in world units with horizontal advection.
float airPocket(vec3 p,float height,float scale){
 vec3 q=(p-vec3(0.,height,0.))/scale;
 q*=vec3(.094,.27,.094);
 q+=vec3(-.0031,.00015,.0011)*iTime+vec3(.31,.49,.11)+iSeed*.029;
 float a=textureLod(airVolume,q,0.).r;
 float b=textureLod(airVolume,vec3(q.z,q.x,q.y)*2.43+vec3(.16,a*.28,.13),0.).r;
 return smoothstep(.17,.84,.72*a+.28*b);
}
// Integrate aerial perspective from the eye towards the nearest occluder.
// cfg = base height, scale height, extinction, length of the clear near field.
vec3 scatterAir(vec3 rgb,vec3 eyePos,vec3 viewRay,float D,vec3 lightDir,vec3 ambientAir,vec3 sunAir,vec4 cfg){
 if(hazeGain<=0.||D<=cfg.w)return rgb;
 float H=cfg.y;
 float len=min(D-cfg.w,95.*H);
 float stepLen=len/10.;
 float cosine=clamp(dot(normalize(viewRay),normalize(lightDir)),-1.,1.);
 float phase=.112/pow(max(.076,1.49-1.4*cosine),1.5);
 float T=1.;
 vec3 scatter=vec3(0.);
 for(int k=0;k<10;k++){
  float along=cfg.w+(float(k)+.5)*stepLen;
  vec3 P=eyePos+viewRay*along;
  float variation=airPocket(P,cfg.x,H);
  float base=(P.y-cfg.x)/H;
  float level=exp(-max(.0,base+.76*(.5-variation)));
  float density=.13+level*(.17+1.63*variation*variation);
  float attenuation=exp(-cfg.z*stepLen*hazeGain*density);
  float light=.58+.42*smoothstep(.1,.86,variation+.24*base);
  vec3 source=ambientAir*(.74+.26*light)+sunAir*phase*light;
  scatter+=T*(1.-attenuation)*source;
  T*=attenuation;
 }
 return T*rgb+scatter;
}

float H(vec2 p){return siteHash(p+floor(iSeed)*.131);}
float noiseT(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(H(i),H(i+vec2(1,0)),f.x),mix(H(i+vec2(0,1)),H(i+1.),f.x),f.y);
}
struct Hit{float t;vec3 n;vec2 ctr;vec2 w;float top;float typ;float key;};
void house(vec3 o,vec3 d,vec2 c,vec2 w,float h,float bottom,float typ,float key,inout Hit hit){
 vec3 a=(vec3(c.x-w.x,bottom,c.y-w.y)-o)*d,b=(vec3(c.x+w.x,h,c.y+w.y)-o)*d;
 vec3 l=min(a,b),r=max(a,b);
 float t=max(l.x,max(l.y,l.z));
 if(t>.002&&t<hit.t&&t<min(r.x,min(r.y,r.z))){
  hit=Hit(t,-sign(d)*step(vec3(t),l),c,w,h,typ,key);
 }
}
Hit traceT(vec3 o,vec3 ray,bool shadow){
 vec3 inv=1./ray;
 vec2 cell=floor(o.xz/14.),s=sign(ray.xz),dist=((cell+max(s,0.))*14.-o.xz)*inv.xz;
 Hit hit=Hit(850.,vec3(0,1,0),vec2(0),vec2(0),0.,0.,0.);
 float t=0.;
 for(int i=0;i<82;i++){
  if(t>=hit.t||t>800.||o.y+t*ray.y>133.||(shadow&&i>20))break;
  vec2 ctr=(cell+.5)*14.;
  float k=H(cell),j=H(cell+43.),m=H(cell-96.);
  float ridge=abs(ctr.x-.31*ctr.y-19.*sin(ctr.y*.026));
  float base=clamp(ctr.y*.108,0.,64.)+smoothstep(15.,180.,ridge)*(27.+21.*sin(ctr.y*.029))*smoothstep(0.,147.,length(ctr));
  float h=floor((base+10.+k*17.+j*j*9.)/3.1)*3.1;
  if(length(ctr)<46.)h=min(h,14.+.38*length(ctr));
  if(ridge<10.&&ctr.y>72.)h-=12.;
  vec2 w=vec2(3.6+1.98*m,3.7+1.8*j);
  vec2 c=ctr+(6.6-w)*(vec2(H(cell+11.),H(cell-5.))*2.-1.);
  if(min(o.y+t*ray.y,o.y+min(dist.x,dist.y)*ray.y)<h+4.){
   house(o,inv,c,w,h,-20.,1.,k,hit);
   vec2 side=sign(c-ctr);
   house(o,inv,ctr-side*vec2(3.7,2.3),vec2(2.98,3.83),h-3.1*ceil(4.*m),-20.,1.,j,hit);
   if(j>.19)house(o,inv,c+(w-2.)*side,vec2(1.72,1.83),h+2.91,h-.04,1.,m,hit);
   for(int f=-1;f<=1;f+=2){
    house(o,inv,c+vec2(float(f)*(w.x-.135),0),vec2(.16,w.y),h+.76,h-.19,2.,k,hit);
    house(o,inv,c+vec2(0,float(f)*(w.y-.135)),vec2(w.x,.16),h+.76,h-.19,2.,k,hit);
   }
   if(m>.45)house(o,inv,c-side*(w-.23),vec2(.27),h+1.54,h-.2,2.,k,hit);
  }
  vec2 axis=dist.x<dist.y?vec2(1,0):vec2(0,1);
  t=min(dist.x,dist.y);dist+=abs(inv.xz)*axis*14.;cell+=axis*s;
 }
 return hit;
}
float band(float d,float px){return 1.-smoothstep(-px,px,d);}
vec3 ancient(vec3 p,Hit hit,vec3 sun,float px){
 vec3 n=hit.n;
 float k=hit.key;
 vec2 q=p.xz-hit.ctr;
 float x=dot(q,abs(n.zx)),y=hit.top-p.y;
 float w=dot(hit.w,abs(n.zx));
 vec2 wall=n.y>.5?p.xz:vec2(x,y);
 vec3 g=grains(wall*.116+k,px*.116);
 vec3 grit=grains(wall*.57,px*.57);
 vec3 clay=mix(vec3(.37,.129,.067),vec3(.72,.401,.218),k);
 float occ=1.,lime=0.,dark=0.,light=0.;
 if(n.y<.5){
  float a=x+.044*(g.x-.5),b=y+.055*(grit.x-.5);
  float row=floor(b/3.1),v=mod(b,3.1);
  float seam=fract(b*6.1);
  float brick=H(vec2(floor(a*2.2+floor(b*6.1)*.5),floor(b*6.1)));
  clay*=.86+.25*brick-.18*band(seam-.094,px*6.);
  float width=2.*w/max(1.,floor(w*1.17));
  float u=mod(a+w,width)-.5*width;
  float rng=H(vec2(floor((a+w)/width)+k*214.,row));
  float widthW=mix(.34,.54,k);
  float arch=length(vec2(u,max(1.22-v,0.)))-widthW;
  float d=max(arch,v-2.43);
  float zig=abs(fract(a*1.54)-.5)*.45;
  float decor=min(abs(v-.24+zig)-.039,abs(v-.38)-.042);
  lime=band(decor,px)*.89;
  if(hit.typ<1.5){
   if(rng>.084){
    lime=max(lime,band(d-.098,px));
    float grille=min(abs(fract(u*5.)-.5),abs(fract(v*4.)-.5));
    if(v<1.37)grille=min(abs(fract((u+v)*4.)-.5),abs(fract((u-v)*4.)-.5));
    dark=band(d,px)*mix(.996,.69,band(grille-.065,px*4.)*(1.-smoothstep(.014,.13,px)));
    if(v<1.37)dark*=.83;
    light=step(.978,rng)*dark;
    occ*=1.-.44*band(max(abs(u)-widthW-.12,abs(v-2.54)-.07),px);
   }
   lime=max(lime,.72*band(abs(abs(a)-w+.22)-.056,px));
  }else lime=max(lime,band(b-.14,px));
  occ*=1.-.41*band(abs(v-.465)-.048,px);
  occ*=mix(.35,1.,smoothstep(0.,19.,p.y));
 }else{
  float edge=min(hit.w.x-abs(q.x),hit.w.y-abs(q.y));
  if(hit.typ<1.5)occ*=.57+.43*smoothstep(.13,1.3,edge);
  else lime=.76;
 }
 clay=mix(clay,vec3(.92,.79,.59),lime*.94);
 clay*=mix(1.,.036,dark)*(.43+.75*g.r+.54*grit.r);
 float vis=0.;
 if(dot(n,sun)>0.)vis=step(840.,traceT(p+n*.022,sun,true).t);
 float ao=.5+.5*smoothstep(-18.,1.,p.y-hit.top);
 vec3 ambient=vec3(.25,.292,.376)*(.62+.45*n.y)*ao+vec3(.092,.048,.025);
 vec3 normal=normalize(n+.32*vec3(grit.r-grit.b,g.r-g.b,grit.g-grit.r));
 return occ*clay*(ambient+vec3(3.43,2.01,.83)*vis*max(0.,dot(normal,sun)))+light*vec3(1.,.4,.09);
}
vec3 horizon(vec3 r,float glow){
 float x=atan(r.x,r.z);
 vec3 sky=mix(vec3(1.82,1.31,.84),vec3(.365,.59,.78),smoothstep(.03,.38,r.y));
 sky+=glow*vec3(1.5,.7,.21);
 for(int i=0;i<4;i++){
  float f=float(i),u=x*5.+15.*f;
  float h=.098-.035*f+.108*noiseT(vec2(u,3.))+.043*noiseT(vec2(u*4.,6.))+.012*noiseT(vec2(u*31.,8.))+.005*H(vec2(floor(u*142.),8.));
  if(r.y<h){
   float rib=noiseT(vec2(u*25.+r.y*8.,r.y*24.));
   vec3 crag=grains(vec2(x*5.,r.y*10.),.0025);
   sky=mix(vec3(1.29,.82,.51),vec3(.31,.178,.15),.19+f*.195)+(.05+.044*f)*(rib+crag.r-.83)*vec3(1.,.67,.46)+glow*vec3(.85,.43,.19);
  }
 }
 return sky;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 o,f;
 if(shotIndex==0){o=vec3(-5.+8.*uShot,32.+6.*uShot,1.);f=vec3(.41-.12*uShot,-.12,1);}
 else if(shotIndex==1){o=vec3(6.,37.-4.*uShot,4.+8.*uShot);f=vec3(-.48+.23*uShot,-.23+.09*uShot,1);}
 else if(shotIndex==2){o=vec3(9.-11.*uShot,39.+4.*uShot,11.);f=vec3(-.25+.51*uShot,.014+.091*uShot,1);}
 else {o=vec3(-2.+13.*uShot,44.+17.*uShot,7.-11.*uShot);f=vec3(.41+.14*uShot,.026-.26*uShot,1);}
 f=normalize(f);vec3 right=normalize(cross(vec3(0,1,0),f));
 
 vec3 r=normalize(f*1.49+right*uv.x+cross(f,right)*uv.y);
 vec3 sun=normalize(vec3(-.845,.341,.421));
 float glow=pow(max(dot(r,sun),0.),3.);
 Hit hit=traceT(o,r,false);
 vec3 col=horizon(r,glow);
 if(hit.t<840.){
  vec3 p=o+r*hit.t;
  col=ancient(p,hit,sun,hit.t/(1.49*iResolution.y));
  float mist=1.-exp(-pow(hit.t*.00366,1.39));
  col=mix(col,vec3(.719,.419,.268)+glow*vec3(.83,.4,.17),mist);
 col=scatterAir(col,o,r,hit.t,sun,vec3(.374,.294,.255),vec3(.534,.247,.074),vec4(11.,17.,.0042,15.));
 }
 col*=1.02-.105*dot(uv,uv);
 // A flock rises from the roof and clears the eastern ridge.
 if(filmTime>10.&&filmTime<26.){
  for(int j=0;j<16;j++){
   float k=float(j),age=filmTime-14.-1.8*sin(43.*k);
   vec3 bird=vec3(-16.+4.*age,34.+2.2*age+4.*sin(k*7.),58.+7.*cos(k)+age*.7);
   float z=(bird.z-o.z)/r.z;
   vec2 q=o.xy+z*r.xy-bird.xy;
   float wing=abs(q.x)*1.83;
   float edge=abs(q.y-wing*(.61*sin(15.*age)+.59-.48*wing));
   if(z<hit.t)col*=1.-.84*(1.-smoothstep(.012,.092,edge+.052*wing))*(1.-smoothstep(.88,1.,wing));
  }
 }
 col=clamp((col*(2.51*col+.03))/(col*(2.43*col+.59)+.14),0.,1.);
 col=pow(col,vec3(.4545));
 color=vec4(col+.021*(siteHash(fragCoord)-.5),1.);
}


