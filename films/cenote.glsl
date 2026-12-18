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



float cn(vec2 p){

 vec2 a=floor(p),b=fract(p);b=b*b*(3.-2.*b);

 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y);

}

const vec2 mouth=vec2(-6.,6.);

vec2 tilt;

float chamber(vec3 p){

 vec2 q=p.xz+vec2(iSeed*.21,0.);

 float w=cn(q*.21);

 float h=p.y+.98*w+.55*sin(p.x*.35+p.z*.18);

 float ledge=cn(vec2(h*1.3,q.x*.11+q.y*.12));

 float a=26.-length(vec3(p.x*1.07,p.z*.84,(p.y+1.)*1.87));

 a-=3.6*cn(q*.125)+1.9*w+1.25*ledge;

 a-=1.2*pow(cn(q*.85),3.);

 float b=8.9-length((p.xz-mouth)*vec2(.85,1.1))-1.9*w-ledge;

 float d=max(max(a,b),p.y-16.+1.65*cn(q*.38));

 d-=.52*cn(p.xy*vec2(1.2,3.1)+p.zy*vec2(.65,.41))+.19*cn(q*4.+p.y*6.);

 

 float ledges=cn(q*.36+floor(h*1.21)*.073);

 float rubble=2.7*ledges+1.72*cn(q*.74)+.46*cn(q*2.6);

 d=min(d,p.y+4.64-.49*max(0.,length(p.xz*vec2(1.,.64))-11.)-rubble);

 float column=length((p.xz-vec2(-8.8,-9.5))*vec2(1.,.78))-1.18;

 column=min(column,length((p.xz-vec2(10.,-4.4))*vec2(.83,1.))-.92);

 column=min(column,length(p.xz-vec2(8.,9.))-.64);

 column-=.029*(p.y-4.)*(p.y-4.)+.53*ledge+.62*w+.58*cn(q*2.4+.08*p.y);

 d=min(d,column);

 return d;

}

float ctrace(vec3 o,vec3 r,float endT){

 float t=.03;

 for(int i=0;i<112;i++){

  vec3 p=o+t*r;

  if(p.y>17.||t>endT)return endT;

  float d=chamber(p);

  if(d<.008+t*.0006)return t;

  t+=max(.024,.54*d);

 }

 return endT;

}

float beam(vec2 q){

 float radius=length(q*vec2(.94,1.12));

 float m=cn(q*.62)+.65*cn(q*1.86)+.34*cn(q*6.5);

 return (.33+1.12*smoothstep(5.,14.,filmTime)-.62*smoothstep(22.,30.,filmTime))*(1.-smoothstep(4.,7.3,radius+m*2.1))*mix(.28,1.,smoothstep(.52,1.05,m));

}

vec3 cavern(vec3 o,vec3 r,float t){

 vec3 p=o+t*r;

 vec3 c=vec3(5.,7.,8.);

 vec2 q=o.xz+r.xz*((16.-o.y)/max(r.y,.001))-mouth;

 if(t<79.){

  vec2 e=vec2(.037,0.);

  vec3 n=normalize(vec3(chamber(p+e.xyy)-chamber(p-e.xyy),chamber(p+e.yxy)-chamber(p-e.yxy),chamber(p+e.yyx)-chamber(p-e.yyx)));

  float ao=clamp(.12+.55*chamber(p+n*.75)+.17*chamber(p+n*2.5),.07,1.);

  vec3 mat=weatherRock(n,p,.21,t/iResolution.y,1.65);

  vec3 fine=weatherRock(n,p,.87,t/iResolution.y,.84);

  float moss=smoothstep(.43,.89,cn(p.xz*.44+p.y*.23)+n.y*.27+fine.r*.36-.19);

  vec3 toLight=vec3(mouth.x,15.,mouth.y)-p;

  float lit=max(0.,dot(n,normalize(toLight)));

  float rim=exp(-.24*abs(length(p.xz-mouth)-8.)-.31*abs(p.y-15.));

  vec3 base=mix(vec3(.58,.48,.37),vec3(.115,.23,.048),moss);

  base*=pow(max(.03,mat.r*fine.g*4.),1.7);

  vec3 light=vec3(.033,.044,.051)+vec3(.026,.23,.165)*exp(-.68*abs(p.y))*cn(p.xz*.42+p.y)+vec3(.43,.54,.57)*lit*326./(55.+dot(toLight,toLight));

  light+=vec3(.028,.26,.212)*exp(-p.y*.36)*(.64-.36*n.y);

  light+=vec3(2.,2.35,1.5)*rim*(.03+lit*lit);

  light+=vec3(3.,2.6,1.6)*beam(p.xz+tilt*(p.y-16.)-mouth)*max(0.,dot(n,normalize(vec3(-tilt.x,1.,-tilt.y))));

  c=base*light*ao*smoothstep(-.3,.66,p.y);

 }

 if(r.y>0.&&p.y>14.){

  for(int j=0;j<14;j++){

   float f=float(j),a=f*2.4;

   vec2 u=(q-vec2(cos(a),sin(a))*9.5)/(7.+4.*siteHash(vec2(f,5.)))+.5;

   vec4 leaf=stand(deciduous,u,mod(f,8.),.004);

   c=mix(c,vec3(.39,.69,.13)*(.3+leaf.g*2.),leaf.a);

  }

 }

 for(int i=0;i<9;i++){

  float k=float(i),z=-1.8+k*1.95;

  float s=(z-o.z)/max(r.z,.001);

  if(s<0.||s>t)continue;

  vec3 v=o+s*r;

  float x=v.x+.16*sin(v.y*.84+k)+.041*sin(v.y*2.46+k)+.012*sin(v.y*13.);

  float id=floor(x*2.);

  float h=siteHash(vec2(id,k+13.));

  float root=abs(length((vec2(id*.5,z)-mouth)*vec2(.87,1.13))-7.9);

  if(root>1.35||v.y>15.6||v.y<12.-11.8*h*h)continue;

  float dx=abs(fract(x*2.)-.15-.71*h)*.5;

  float veg=cn(vec2(v.x*12.,v.y*9.));

  float width=.012+.018*h+max(0.,veg-.43)*.34*smoothstep(4.,13.,v.y+3.*sin(id));

  float alpha=1.-smoothstep(width,width+s/iResolution.y,dx);

  c=mix(c,vec3(.11,.18,.025)*(.16+veg*veg*1.3)*(.42+.58*smoothstep(7.,15.,v.y)),alpha);

 }

 float ds=min(t,54.)/38.;

 float rays=0.;

 for(int j=0;j<38;j++){

  vec3 v=o+r*ds*(float(j)+siteHash(gl_FragCoord.xy));

  rays+=beam(v.xz+tilt*(v.y-16.)-mouth)*ds*(.019+.029*smoothstep(0.,15.,v.y));

 }

 vec3 lowMist=vec3(.046,.117,.124)*(.69+beam(o.xz+r.xz*t-tilt*16.-mouth));

  vec3 caveAir=mix(c,vec3(.067,.117,.133),1.-exp(-t*.011));

  caveAir=scatterAir(caveAir,o,r,t,vec3(-.53,1.,.17),lowMist,vec3(.47,.35,.18),vec4(.23,1.22,.031,4.));

  return caveAir+vec3(1.,.996,.82)*rays;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 // Descend to the water and follow the moving pool of light up to its source.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 o=shotIndex==0?vec3(.5,3.4-1.8*beat,-22.+5.*beat):
 shotIndex==1?vec3(-5.+4.*beat,1.15,-15.+6.*beat):
 shotIndex==2?vec3(6.+3.*beat,2.+2.*beat,-9.+3.*beat):
 vec3(3.-6.*beat,2.+1.5*beat,-12.-9.*beat);
 vec3 aim=shotIndex==1?vec3(-1.,1.,4.):shotIndex==2?vec3(-4.,6.+5.*beat,5.):vec3(-1.,6.7,4.);
 vec3 look=normalize(aim-o),side=normalize(cross(vec3(0,1,0),look));
 vec3 r=normalize(look*1.04+side*uv.x+cross(look,side)*uv.y);
 tilt=vec2(.24+.43*smoothstep(3.,24.,filmTime),-.17);
 float w=r.y<0.?-o.y/r.y:1000.;

 float t=ctrace(o,r,min(80.,w));

 vec3 c;

 if(t==w){

  vec3 p=o+w*r;

  float varSea;

  vec3 n=seaNormal(p.xz*1.5,w*1.5/iResolution.y,varSea);

  n=normalize(mix(vec3(0.,1.,0.),n,.19));

  vec3 ref=reflect(r,n);ref.y=abs(ref.y);

  vec3 env=cavern(p,ref,ctrace(p,ref,80.));

  float sun=beam(p.xz-tilt*16.-mouth);

  float glow=exp(-.018*dot(p.xz-tilt*16.-mouth,p.xz-tilt*16.-mouth));

  vec3 water=vec3(.009,.37,.315)*(.058+glow*1.2+sun*1.6)*smoothstep(.0,4.,chamber(p));

  c=mix(water,env,.044+.91*pow(1.-clamp(-dot(n,r),0.,1.),5.));

 }else c=cavern(o,r,t);

 c*=1.45/(1.+.24*dot(uv,uv));

 c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);

 color=vec4(pow(clamp(c,0.,1.),vec3(.4545))+.011*(siteHash(fragCoord)-.5),1.);

}

