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



float ph(vec2 p){return siteHash(p+fract(iSeed*.001)*47.);}

float pn(vec2 p){

 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);

 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),f.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),f.x),f.y);

}

float pf(vec2 p){

 float a=0.,w=.5;

 for(int i=0;i<6;i++){a+=w*pn(p);p=mat2(1.69,1.21,-1.21,1.69)*p+37.;w*=.51;}

 return a;

}

float slopeH(vec2 p){

 return 1.-.227*p.y-.127*p.x+6.8*sin(.049*p.x+.024*p.y)+3.5*sin(.078*p.y-.036*p.x)

 +7.*(pn(p*.043+19.)-.5)+1.3*(pn(.11*p)-.5)+.24*(pn(.29*p)-.5);

}

const float stepH=1.72;

float bench(float h){

 float f=fract(h/stepH);

 return stepH*(floor(h/stepH)+smoothstep(.815,1.,f))+.17*smoothstep(.935,1.,f)+.17*(1.-smoothstep(0.,.064,f));

}

vec2 rotateFarm(vec2 q){return mat2(.928,.372,-.372,.928)*q;}

vec4 fieldH(vec2 p){

 float h=slopeH(p),b=bench(h);

 if(length(p-vec2(-43,103))<18.){

  vec2 j=rotateFarm(p)/5.6,id=floor(j);

  float k=ph(id),l=ph(id+88.);

  vec2 q=5.6*(fract(j)-.5)+.83*(vec2(k,l)-.5);

  vec2 rootP=p-mat2(.928,-.372,.372,.928)*q;

  if(k<.54&&length(rootP-vec2(-43,103))<13.&&max(abs(q.x)-2.16,abs(q.y)-1.54)<0.){

   float root=bench(slopeH(rootP));

   float roof=root+2.48+l*.44-.62*max(abs(q.y),abs(q.x)-.62);

   if(roof>b)return vec4(roof,2.,root,k);

  }

 }

 return vec4(b,0.,h,0.);

}

// Trace successive groves rooted on the actual terrace planes.

vec4 grove(vec3 origin,vec3 dir,float endT,int rows){

 float start=floor((origin.z+endT*dir.z)/1.87);

 vec4 result=vec4(0.);

 for(int j=0;j<rows;j++){

  float row=start-float(j);

  float z=(row+.16+.67*ph(vec2(row,33.)))*1.87;

  float dep=(z-origin.z)/dir.z;

  if(dep<0.)break;

  if(dep>endT)continue;

  vec3 a=origin+dir*dep;

  float sh=ph(vec2(row,28.));

  vec2 key=vec2(floor(a.x/4.7+sh),row);

  float r=ph(key+91.);

  float x=(key.x-sh+.41+.18*r)*4.7;

  vec2 p=vec2(x,z);

  float f=pn(.047*p+7.)+.39*pn(.14*p)+.17*pn(.31*p);

  float village=length(p-vec2(-43,103));

  float prob=.011+.87*smoothstep(.925,1.18,f)+.36*(1.-smoothstep(9.,19.,village));

  if(ph(key)>prob)continue;

  float h=fieldH(p).x;

  if(village<18.&&h>bench(slopeH(p))+.1)continue;

  float ht=1.8+2.55*ph(key+51.);

  float y=(a.y-h+.17)/ht;

  if(y<=0.||y>=1.)continue;

  float u=(a.x-x)/(.88*ht);

  vec4 leaf=stand(deciduous,vec2(.5+u,y),floor(r*8.),max(1.,dep)*1.7/(ht*iResolution.x));

  if(leaf.a<.01)continue;

  float rim=clamp(.18+u+.75*y,0.,1.);

  vec3 lit=vec3(.018,.048,.039)+leaf.rgb*vec3(.42,.54,.47)*(.46+rim);

  lit+=vec3(.33,.24,.045)*rim*rim*(.18+1.42*leaf.g);

  lit*=.74+.44*ph(key+18.);

  float fog=1.-exp(-.00185*dep-.000003*dep*dep);

  lit=mix(lit,vec3(.57,.73,.75)+vec3(.28,.125,.024)*smoothstep(-.3,.6,dir.x),fog);

 lit=scatterAir(lit,origin,dir,dep,vec3(.85,.55,.83),vec3(.58,.72,.726),vec3(.56,.35,.16),vec4(4.,24.,.0036,32.));

  result=mix(result,vec4(lit,1.),leaf.a);

 }

 return result;

}

vec3 farPaddy(vec3 ray){

 vec2 uv=ray.xy/ray.z;

 float glow=exp(-4.*length(uv-vec2(.41,.045)));

 vec3 c=mix(vec3(.72,.82,.82),vec3(1.17,.90,.64),glow);

 for(int i=0;i<4;i++){

  float u=uv.x*(3.+float(i)*.85)+14.*float(i);

  float y=.024-.04*float(i)+.115*abs(uv.x)-.096+.24*(pf(vec2(u,11.))-.44);

  float a=y-uv.y;

  vec3 rock=mix(vec3(.14,.31,.34),vec3(.49,.63,.63),.72-.19*float(i)+.35*pf(uv*32.));

  rock+=vec3(.38,.22,.12)*glow;

  c=mix(c,rock,smoothstep(-.001,.002,a));

  float mist=pf(vec2(uv.x*7.,uv.y*20.+float(i)*12.2)+iTime*.009);

  c=mix(c,vec3(.78,.84,.81)+glow*vec3(.33,.15,.04),smoothstep(.056,.184,-uv.y-.035*float(i)+.18*(mist-.5)));

 }

 float n=pf(uv*vec2(8.,32.)+iTime*.011);

 return mix(c,mix(vec3(.45,.62,.66),vec3(.99,.95,.81),n)+glow*vec3(.29,.12,.03),smoothstep(.124,.249,-uv.y+.15*(n-.5)));

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.x;

 // Find the hamlet, then follow a break in the clouds across the flooded terraces.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(-10.+19.*beat,48.-10.*beat,-8.+10.*beat):
 shotIndex==1?vec3(-19.-19.*beat,18.-6.*beat,28.+10.*beat):
 shotIndex==2?vec3(-12.+16.*beat,19.,22.+14.*beat):
 vec3(13.-31.*beat,33.+24.*beat,13.-19.*beat);
 vec3 aim=shotIndex==1?vec3(-43.,-13.,103.):shotIndex==2?vec3(12.,-9.,69.):vec3(-2.,-6.,103.);
 vec3 look=normalize(aim-ro),side=normalize(cross(vec3(0,1,0),look));
 vec3 ray=normalize(look*.56+side*uv.x+cross(look,side)*uv.y);
 vec3 sun=normalize(vec3(.85,.55,.83));

 vec3 c=farPaddy(ray);

 float t=13.,last=t;

 vec4 s=vec4(0.);

 vec3 pos=ro;

 for(int i=0;i<190;i++){

  pos=ro+t*ray;

  if(t>510.)break;

  s=fieldH(pos.xz);

  float gap=pos.y-s.x;

  if(gap<.006)break;

  last=t;t+=max(.085,max(.63*(gap-8.),min(.59*gap,.86+t*.002)));

 }

 if(t<510. && pos.y-s.x<.01){

  for(int i=0;i<7;i++){

   float m=.5*(t+last);

   if(fieldH(ro.xz+ray.xz*m).x>ro.y+ray.y*m-.006)t=m;else last=m;

  }

  pos=ro+ray*t;s=fieldH(pos.xz);

  float px=t*1.79/iResolution.x,e=max(.068,.52*px);

  vec2 p=pos.xz,o=vec2(e,0);

  vec3 N=normalize(vec3(fieldH(p-o).x-fieldH(p+o).x,2.*e,fieldH(p-o.yx).x-fieldH(p+o.yx).x));

  float shadow=1.;

  for(int i=0;i<11;i++){

   float d=.36*pow(1.5,float(i));

   vec3 a=pos+sun*d;

   shadow=min(shadow,smoothstep(-.05,.085,(a.y-fieldH(a.xz).x+.045)/d));

  }

  float tex=grains(p*.17,px*.17).r;

  float fine=pn(p*4.7);

  float clouds=smoothstep(.24,.73,pn(p*.016+.02*iTime));

  float breakSun=smoothstep(-15.,16.,filmTime*7.-99.-p.x-.19*p.y+23.*(clouds-.5));
 float light=shadow*max(0.,dot(N,sun))*(.24+.38*clouds+.61*breakSun);

  vec3 base=vec3(.32,.46,.16);

  float water=0.;

  if(s.y==2.){

   vec2 j=rotateFarm(p)/5.6;

   vec2 q=5.6*(fract(j)-.5)+.83*(vec2(s.w,ph(floor(j)+88.))-.5);

   float elev=pos.y-s.z;

   float eave=s.x-pos.y;

   float wall=step(.11,eave);

   float win=step(.48,fract((q.x+q.y)*1.4))*step(.48,elev)*step(elev,1.21);

   vec3 plaster=mix(vec3(.67,.44,.25),vec3(.89,.79,.61),ph(floor(j)+57.));

   plaster*=mix(.24,.95,smoothstep(.1,.45,eave))*(1.-.92*win)*(.65+.49*tex);

   vec3 tile=mix(vec3(.18,.20,.21),vec3(.53,.24,.115),step(.33,s.w))*(.72+.52*tex+.13*sin(q.x*41.));

   tile+=.14*(1.-smoothstep(.02,.09,abs(q.y)));

   base=mix(tile,plaster,wall);

  }else{

   float f=fract(s.z/stepH);

   float id=floor(s.z/stepH);

   float crop=ph(vec2(id,floor((p.x-.6*p.y+pn(.06*p)*6.)/45.)));

   float grass=pn(p*.45)*.51+tex*.75+.28*fine;

   base=mix(vec3(.14,.39,.20),vec3(.68,.72,.19),crop*crop)*(.52+.74*grass);

   float edge=smoothstep(.055,.11,f)*(1.-smoothstep(.75,.825,f));

   vec3 bank=mix(vec3(.235,.158,.085),vec3(.32,.47,.135),smoothstep(.12,.78,N.y+.38*(grass-.8)));

   base=mix(bank*(.43+grass*.68),base,edge)*(.68+.48*pf(p*1.17)+.16*fine);

   water=edge*(1.-smoothstep(.32,.4,crop));

   base*=.78+.22*smoothstep(.0,.23,min(f,1.-f));

  }

  vec3 land=base*(vec3(.38,.54,.64)+light*vec3(1.15,.94,.55));

  if(water>0.){

   float variance;

   vec3 wn=normalize(mix(vec3(0,1,0),seaNormal(p*1.9,px*1.9,variance),.17));

   vec3 ref=reflect(ray,wn);

   float sparkle=exp(-32.*pow(abs(ref.x-.39),2.)-12.*pow(abs(ref.y-.22),2.));

   vec3 w=mix(vec3(.083,.31,.32),vec3(.67,.83,.84),pow(1.-ref.y,1.6));

   w+=vec3(1.,.66,.32)*sparkle*(.86+.4*fine);

   w*=(.57+.43*shadow)*(.59+.57*breakSun);

   land=mix(land,w,water);

  }

  if(t<300.)land*=1.-.58*grove(pos,sun,8.,4).a;

  if(t<390.){

   vec4 trees=grove(ro,ray,t,29);

   float haze=1.-exp(-.00185*t-.000003*t*t);

   land=mix(land,vec3(.57,.73,.75)+vec3(.28,.125,.024)*smoothstep(-.3,.6,ray.x),haze);

 land=scatterAir(land,ro,ray,t,vec3(.85,.55,.83),vec3(.58,.72,.726),vec3(.56,.35,.16),vec4(4.,24.,.0036,32.));

   land=land*(1.-trees.a)+trees.rgb;

  }

  float fog=1.-exp(-.00185*t-.000003*t*t);

  if(t>=390.)land=mix(land,vec3(.57,.73,.75)+vec3(.28,.125,.024)*smoothstep(-.3,.6,ray.x),fog);

  c=mix(land,c,smoothstep(195.,440.,t+58.*(pf(p*.027)-.5)));

 }

 c=pow(max(c,vec3(0.)),vec3(.96,1.,1.01))*(1.06-.39*dot(uv,uv));

 color=vec4(c+.009*(siteHash(fragCoord)-.5),1.);

}



