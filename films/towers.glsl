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



float tn(vec2 x){

 vec2 a=floor(x),b=fract(x);b=b*b*(3.-2.*b);

 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y);

}

float tf(vec2 x){

 float a=.52,f=0.;

 for(int i=0;i<7;i++){f+=a*tn(x);a*=.5;x=mat2(1.67,1.24,-1.24,1.67)*x+5.;}

 return f;

}

float land(vec2 p){

 return 6.*sin(.013*p.y+.006*p.x)+3.*sin(.027*p.x-.014*p.y)+9.*(tn(.011*p+iSeed)-.5)+47.*smoothstep(200.,1100.,length(p))*(tn(p*.004)-.31);

}

vec3 ray;

float px,occ;

void bar(vec3 a,vec3 b,float r){

 vec3 v=b-a,l=cross(ray,v);

 float u=clamp(-dot(cross(ray,a),l)/max(1e-9,dot(l,l)),0.,1.);

 vec3 p=a+v*u;

 float w=px*length(p),d=length(cross(ray,p));

 occ=max(occ,clamp(.54+(r-d)/w,0.,min(1.,1.85*r/w)));

}

float leg(float y){return 1.38+.169*max(0.,31.-y)-.031*max(0.,y-30.);}

void mast(vec3 b){

 for(int i=0;i<13;i++){

  float y=i<5?-1.5+6.5*float(i):31.+float(i-5)*3.;

  float h=i<5?6.5:3.;

  if(abs(ray.y*length(b.xz)/length(ray.xz)-b.y-y-h*.5)>h+leg(y)*1.7)continue;

  vec2 e=vec2(1,1);

  for(int k=0;k<4;k++){

   vec2 f=vec2(-e.y,e.x);

   vec3 A=b+vec3(e.x*leg(y),y,e.y*leg(y)),B=b+vec3(f.x*leg(y),y,f.y*leg(y));

   vec3 C=b+vec3(e.x*leg(y+h),y+h,e.y*leg(y+h)),D=b+vec3(f.x*leg(y+h),y+h,f.y*leg(y+h));

   bar(A,C,.132-.0014*y);bar(C,D,.072);bar(A,D,.057);bar(B,C,.057);

   if(i<5){bar((A+C)*.5,(B+D)*.5,.042);bar((A+C)*.5,(A+B)*.5,.043);bar((B+D)*.5,(A+B)*.5,.043);}

   if(i==0)bar(A,mix(A,C,.41),.45);

   e=f;

  }

 }

 for(int i=0;i<4;i++){

  float y=34.+6.*float(i),w=i==3?5.:i==1?11.:9.;

  for(int j=0;j<2;j++){

   float s=j==0?1.:-1.;

   vec3 tip=b+vec3(s*w,y,0);

   for(int k=0;k<2;k++){

    float z=k==0?-1.:1.;

    vec3 a=b+vec3(0,y,z*leg(y)),c=b+vec3(0,y+3.,z*leg(y+3.));

    bar(a,tip,.1);bar(c,tip,.089);

    for(int m=0;m<4;m++){

     float u=float(m)*.2;

     bar(mix(a,tip,u),mix(c,tip,u+.2),.05);

     bar(mix(c,tip,u+.2),mix(a,tip,u+.2),.044);

    }

   }

   if(i<3){

    bar(tip,tip-vec3(0,3,0),.126);

    for(int k=1;k<14;k++){

     vec3 p=tip-vec3(0,float(k)*.206,0);

     bar(p-vec3(.16,0,0),p+vec3(.16,0,0),.064);

    }

   }

  }

 }

}

float airnoise(vec3 p){

 vec3 a=floor(p),f=fract(p);

 f=f*f*(3.-2.*f);

 vec4 j=dot(a,vec3(1.,157.,113.))+vec4(0,1,157,158);

 vec4 u=fract(j*.1031),v=fract((j+113.)*.1031);

 u*=u+33.33;v*=v+33.33;

 vec4 n=mix(fract(u*(u+u)),fract(v*(v+v)),f.z);

 return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);

}

float bank(vec3 p,float t,bool fine){

 vec3 z=p*vec3(.97,1.91,1.25)+vec3(.019*t,1.,mod(iSeed,32.));

 float n=.56*airnoise(z)+.26*airnoise(z*2.16)+.135*airnoise(z*4.52);

 if(fine)n+=.073*airnoise(z*9.51)+.04*airnoise(z*19.52)+.02*airnoise(z*40.1);

 else n+=.066;

 float h=.89+.12*sin(3.7*p.z+1.4*p.x)+.11*p.x;

 return min(min(p.y-h,1.99-.26*p.z-p.x*.63+.51*p.y),min(5.8-p.z,2.9-p.y))+(n-.53)*1.76;

}

vec3 thunder(vec3 back,vec3 sun,float t,float r,vec2 fc){

 vec3 light=normalize(vec3(.91,.16,.44)),sum=vec3(0.);

 float tr=1.,dt=.082;

 float z=.24+dt*siteHash(fc);

 for(int j=0;j<82;j++){

  vec3 p=ray*z;

  if(tr<.008||p.y>3.5)break;

  float h=bank(p,t,true);

  if(h>0.){

   float a=1.-exp(-min(.44,h)*dt*29.);

   float o=max(0.,bank(p+.147*light,t,false));

   float k=max(0.,bank(p+.47*light,t,false));

   float trans=exp(-o*6.-k*4.3);

   float edge=clamp(.44+3.2*(h-o),.07,1.);

   vec3 illum=vec3(.076,.107,.146)+vec3(.15,.177,.197)*exp(-h*4.)*(.2+.8*edge);

   illum+=mix(vec3(.32,.34,.35),sun*1.52,exp(-2.6*r))*trans*(.41+.8*edge);

   illum=mix(illum,back,.31*smoothstep(1.1,7.,z));

   sum+=tr*a*illum;tr*=1.-a;

  }

  z+=dt;

 }

 return sum+tr*back;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 float t=iTime-4.;

 // Skim the field ahead of a gust, then look down the lines into a thunderhead.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(-73.+13.*beat,0.,-84.+12.*beat):
 shotIndex==1?vec3(-41.+9.*beat,0.,-59.+11.*beat):
 shotIndex==2?vec3(-32.+8.*beat,0.,-82.+8.*beat):
 vec3(-49.-29.*beat,0.,-66.-22.*beat);
 ro.y=land(ro.xz)+(shotIndex==1?1.21+.38*beat:shotIndex==3?3.+8.*beat:3.);
 vec3 fw=normalize(shotIndex==1?vec3(.51,.085+.17*beat,1.):shotIndex==2?vec3(.106,.19,1.):vec3(.27,.18,1.));
 vec3 rt=normalize(cross(vec3(0,1,0),fw));
 ray=normalize(fw*1.177+uv.x*rt+uv.y*cross(fw,rt));
 px=.79/iResolution.y;

 vec2 q=vec2(atan(ray.x,ray.z),asin(ray.y));

 float r=length(q-vec2(.795,.121));

 vec3 sun=vec3(1.,.627,.281);

 vec3 air=mix(vec3(.39,.465,.524),vec3(.92,.693,.465),smoothstep(-.18,.93,q.x));

 vec3 c=air-vec3(.44,.23,.095)*max(0.,q.y);

 float haze=tf(q*vec2(4.,23.)+iSeed);

 c+=sun*(.52*exp(-6.*r)+1.1*exp(-65.*r)+.21*(haze-.44));

 if(ray.y>-.06){

  for(int j=0;j<5;j++){

   float k=float(j),u=q.x-.17*q.y+.002*t+.018*k;

   float n=tf(vec2(u*17.,q.y*2.7)+k*17.+iSeed);

   float rain=smoothstep(.03,.39,.41-u+.51*(n-.5));

   c=mix(c,vec3(.208,.26,.312)+sun*.16*n,rain*(.13+.39*n));

  }

  c=thunder(c,sun,t,r,fragCoord);
  float strike=filmTime-17.62;
  float flicker=exp(-12.*abs(strike))+.61*exp(-17.*abs(strike-.33));
  float channel=q.x+.087-.19*q.y+.054*(tf(vec2(q.y*33.,5.))-.5)+.009*(tn(vec2(q.y*231.,6.))-.5);
  c+=vec3(.61,.73,1.)*flicker*(.44*exp(-3.*abs(channel))+
   smoothstep(.02,.092,q.y)*(1.-smoothstep(.29,.44,q.y))*(.58*exp(-58.*abs(channel))+3.*exp(-540.*abs(channel))));

 }

 float d=1.,lastD=0.;

 for(int i=0;i<115;i++){

  vec3 p=ro+ray*d;

  float dif=p.y-land(p.xz);

  if(dif<.6){

   dif-=.44*tn(p.xz*4.+vec2(.27*t,0))+.145*tn(p.xz*19.);

   if(dif<0.)break;

  }

  lastD=d;d+=max(.045+.014*d,1.19*(dif-.45));

  if(d>2200.)break;

 }

 if(d<2200.&&lastD<d&&ro.y+ray.y*d-land(ro.xz+ray.xz*d)<.62){

  vec3 p=ro+ray*d;

  vec2 v=p.xz;

  float g=land(v);

  vec3 N=normalize(vec3(g-land(v+vec2(1,0)),1.,g-land(v+vec2(0,1))));

  float m=tf(v*.049),b=tf(v*vec2(.9,.39)+m),grain=grains(v*.067,d*px*.067).r;

  float light=smoothstep(.34,.68,tn(v*.008+.74)+.33*N.x+.13*N.z);

  float shade=exp(-.03*dot(vec2(v.x,mod(v.y+87.,174.)-87.),vec2(v.x,mod(v.y+87.,174.)-87.)));

  vec3 field=mix(vec3(.166,.149,.08),vec3(.95,.659,.253),clamp(.16+.59*light+.65*(m-.5)+.29*(b-.5),0.,1.));

  field*=(.51+.68*grain+.47*b)*(1.-.77*shade)*(.8+.48*N.z+.26*N.x);

  field+=sun*.29*light*smoothstep(.5,.81,b+grain*.27);

  field*=.84+.33*tn(v*8.);

  if(d<142.){

   float stride=.184;

   float endZ=floor((ro.z+ray.z*d)/stride);

   for(int i=0;i<34;i++){

    float zz=(endZ-float(i))*stride;

    float dist=(zz-ro.z)/ray.z;

    if(dist<.1)break;

    vec3 pp=ro+ray*dist;

    float y=pp.y-land(pp.xz);

    if(y<.13||y>1.46)continue;

    float patchiness=tn(vec2(pp.x,zz)*.69);

    float bend=.21+.56*exp(-.51*abs(filmTime-12.+.081*(zz+44.)))+.16*sin(2.1*t+zz*.7+pp.x*.92);

    float xx=(pp.x+y*y*bend)*11.;

    vec2 id=vec2(floor(xx),floor(zz*17.));

    float f=siteHash(id),g0=siteHash(id+59.);

    float h=.16+.38*f+.57*patchiness*patchiness+.24*step(.93,g0);

    float a=y/h;

    if(a>1.)continue;

    float lateral=abs(fract(xx)-.5-.67*(g0-.5)*a);

    float tip=smoothstep(.71,.89,a)*step(.46,f);

    float w=.049+.104*tip+.056*(1.-a);

    float pixel=max(.016,11.*px*dist);

    float mask=clamp(.5+(w-lateral)/pixel,0.,min(1.,2.*w/pixel));

    vec3 stalk=mix(vec3(.122,.084,.036),vec3(.79,.54,.211),(.2+.8*a)*(.28+.66*g0+.33*light));

    stalk+=tip*sun*(.18+.48*g0)*(.49+light);

    field=mix(field,stalk,mask*(1.-smoothstep(60.,142.,d)));

   }

  }

  c=scatterAir(mix(field,air,1.-exp(-.00195*d)),ro,ray,d,vec3(.91,.16,.44),vec3(.36,.401,.47),vec3(.5,.28,.12),vec4(0.,13.,.0029,25.));

 }else d=1e5;

 vec3 steel=vec3(.051,.057,.062)+sun*(.03*tn(fragCoord*.35)+.077*exp(-6.*r));

 for(int i=11;i>=0;i--){

  float z=float(i)*174.;

  vec3 b=vec3(0,land(vec2(0,z)),z)-ro;

  float dep=length(b.xz)/length(ray.xz);

  if(dep>d+11.||abs(ro.x+ray.x*b.z/ray.z)>16.)continue;

  occ=0.;mast(b);

  c=mix(c,scatterAir(mix(steel,air,1.-exp(-dep*.00106)),ro,ray,dep,vec3(.91,.16,.44),vec3(.36,.401,.47),vec3(.5,.28,.12),vec4(0.,13.,.0029,25.)),occ);

 }

 if(ray.x>.014){

  for(int i=0;i<8;i++){

   float w=i>=6?5.:i/2==1?11.:9.;

   float dep=((i%2==0?w:-w)-ro.x)/ray.x;

   if(dep>d||dep>2500.)continue;

   float z=ro.z+dep*ray.z,l=floor(z/174.)*174.,u=(z-l)/174.;

   float h=land(vec2(0,l)),k=land(vec2(0,l+174.));

   float sag=i>=6?29.:42.;

   float dy=(k-h+sag*(2.*u-1.))/174.;

   float y=mix(h,k,u)+(i>=6?52.:31.+6.*float(i/2))-sag*u*(1.-u);

   float dist=abs(y-ro.y-ray.y*dep)*ray.x/length(cross(ray,vec3(0,dy,1)));

   float width=i>=6?.023:.042;

   float alpha=clamp(.55+(width-dist)/(px*dep),0.,min(1.,2.*width/(px*dep)));

   c=mix(c,steel,alpha*exp(-.0015*dep));

  }

 }

 c+=sun*.123*exp(-4.*r);

 c*=1.055-.106*dot(uv,uv);

 color=vec4(c+(siteHash(fragCoord)-.5)*.022,1.);

}







