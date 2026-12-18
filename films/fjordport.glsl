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



float sat(float a){return clamp(a,0.,1.);}

float n2(vec2 p){

 vec2 u=fract(p),q=floor(p);u=u*u*(3.-2.*u);

 return mix(mix(siteHash(q),siteHash(q+vec2(1,0)),u.x),mix(siteHash(q+vec2(0,1)),siteHash(q+1.),u.x),u.y);

}

float fb(vec2 p){

 float v=0.,a=.52;

 for(int i=0;i<6;i++){v+=a*n2(p);p=mat2(1.73,-1.23,1.23,1.73)*p+.3;a*=.5;}

 return v;

}

const vec3 L=vec3(.857,.357,-.375);

const vec3 haze=vec3(.52,.64,.73);

float hill(vec2 x){

 float coast=x.y-84.+.58*max(0.,-x.x+9.);

 vec2 u=x*.012+vec2(.011*iSeed,13.);

 float v=fb(u);

 return min(.66*coast,164.+30.*sin(x.x*.021))*(.24+1.27*v)+

  (v-.51)*min(95.,max(8.,coast*.82))+7.*n2(u*4.)+2.*n2(u*14.)-5.;

}

vec3 rangeColor(vec3 o,vec3 d){

 float t=24.;

 for(int i=0;i<121;i++){

  vec3 p=o+t*d;

  float h=p.y-hill(p.xz);

  if(h<t*.0014){

   float e=t*.0018;

   vec2 a=vec2(e,0.);

   vec3 N=normalize(vec3(hill(p.xz-a)-hill(p.xz+a),2.*e,hill(p.xz-a.yx)-hill(p.xz+a.yx)));

   vec3 g=weatherRock(N,p,.036,e*.55,1.2);

   float snow=smoothstep(1.05,1.31,N.y*.87+.004*p.y+g.r*.66+.17*fb(.15*p.xz));

   float sh=1.;

   for(float s=2.;s<95.;s*=1.72)sh=min(sh,sat(.55+2.6*(p.y+s*L.y-hill(p.xz+s*L.xz))/s));

   vec3 c=mix(vec3(.085,.09,.101)*(.34+g*1.7),vec3(.87,.89,.94),snow);

   c*=vec3(.35,.49,.68)*(.37+.59*N.y)+vec3(1.55,1.29,.97)*sat(dot(N,L))*sh;

   return mix(c,haze,1.-exp(-t*.00345-.22*exp(-abs(p.y-38.)*.043)));

  }

  t+=max(.26,.36*h);

  if(t>920.)break;

 }

 vec2 q=d.xz/(.1+d.y)*2.3+.013*iSeed+iTime*.002;

 float f=fb(q);

 return mix(haze,mix(vec3(.18,.32,.49),vec3(.92,.91,.84),smoothstep(.21,.71,f)),smoothstep(0.,.48,d.y))+.29*pow(sat(dot(d,L)),4.);

}

float box(vec3 p,vec3 b){p=abs(p)-b;return max(max(p.x,p.y),p.z);}

float rep(float p,float s,float a,float b){return p-s*clamp(round(p/s),a,b);}

void hit(inout vec2 r,float h,float m){if(h<r.x)r=vec2(h,m);}

vec2 dock(vec3 p){

 vec2 r=vec2(box(p-vec3(-7,3,0),vec3(39,.55,5)),1);

 float x=rep(p.x,4.,-11.,7.);

 hit(r,box(vec3(x,p.y,abs(p.z)-4.),vec3(.32,3.5,.35)),2.);

 hit(r,box(vec3(x,p.y-2.,p.z+5.),vec3(.21,2.5,.19)),2.);

 hit(r,box(p-vec3(-30,2,18),vec3(14,1.6,15)),1.);

 // riveted ore bins and common head house

 vec3 q=p-vec3(-19,13,1);

 q.x=rep(q.x,7.,-2.,1.);

 float b=length(q.xz);

 hit(r,max(b-3.32,abs(q.y)-9.65),3.);

 hit(r,max(b-3.45,abs(rep(q.y,3.,-3.,3.))-.086),2.);

 hit(r,max(b-3.57,abs(q.y-9.6)-.19),2.);

 hit(r,max(b-3.42,abs(q.y+9.)-.61),1.);

 hit(r,box(p-vec3(-22.5,24,1),vec3(12.8,1.43,1.61)),4.);

 hit(r,box(p-vec3(-22.5,25.48,1),vec3(13,.13,1.91)),5.);

 hit(r,box(p-vec3(-30,26,1),vec3(2.4,2.6,2.7)),3.);

 hit(r,box(p-vec3(-30,28.64,1),vec3(2.58,.11,2.9)),5.);

 hit(r,box(p-vec3(-39,7,0),vec3(4,3.5,4)),4.);

 // sloped belt with braced truss and steel bents

 float y=p.y-12.4-.196*p.x,z=p.z+2.8;

 hit(r,box(vec3(p.x-10.,y,z),vec3(24.,.61,1.12))*.96,4.);

 hit(r,box(vec3(p.x-10.,y-.64,z),vec3(24.,.102,1.26))*.96,5.);

 hit(r,box(vec3(p.x-10.,y+2.6,z),vec3(24.,.133,1.17))*.96,2.);

 float tr=abs(abs(rep(p.x,4.,-3.,8.))-1.-y-1.6)*.61;

 hit(r,max(tr-.088,box(vec3(p.x-10.,y+1.55,abs(z)-1.06),vec3(24.,1.1,.1))),2.);

 float u=rep(p.x,12.,0.,2.);

 vec3 legs=vec3(abs(u)-2.,p.y,abs(z)-1.18);

 hit(r,max(y+2.5,box(legs,vec3(.17,18.,.19))),2.);

 hit(r,max(y+2.5,max(abs(abs(u)-abs(rep(p.y,4.,1.,4.)))*.69-.095,box(legs,vec3(2.,17.,.12)))),2.);

 hit(r,box(vec3(legs.x,p.y-4.,legs.z),vec3(.41,.73,.42)),1.);

 hit(r,box(p-vec3(25,18.6,-2.8),vec3(3.,2.6,2.)),3.);

 hit(r,box(p-vec3(25,21.3,-2.8),vec3(3.25,.15,2.31)),5.);

 hit(r,box(p-vec3(33.,15.,-2.8),vec3(.8,3.,.81)),2.);

 // service rails

 hit(r,box(p-vec3(-8,4.56,-4.93),vec3(39,.055,.065)),2.);

 hit(r,box(vec3(rep(p.x,2.,-22.,15.),p.y-4.,p.z+4.93),vec3(.057,.6,.057)),2.);

 return r;

}

float traceDock(vec3 o,vec3 d,float stopT,out float m){

 float t=max(.02,(-5.5-o.z)/d.z);m=0.;

 for(int i=0;i<115;i++){

  vec3 p=o+d*t;

  if(t>stopT||p.z>34.||p.y>29.5||p.y<-.5)break;

  vec2 r=dock(p);

  if(r.x<.00039*t){m=r.y;return t;}

  t+=r.x*.94;

 }

 return stopT;

}

vec3 portColor(vec3 p,float m,vec3 d){

 vec2 e=vec2(.035,0);

 vec3 N=normalize(vec3(dock(p+e.xyy).x-dock(p-e.xyy).x,dock(p+e.yxy).x-dock(p-e.yxy).x,dock(p+e.yyx).x-dock(p-e.yyx).x)+.001);

 float sh=1.;

 for(float s=.13;s<26.;){

  float h=dock(p+.075*N+L*s).x;

  sh=min(sh,sat(12.*h/s));if(sh<.02)break;

  s+=max(.097,h);

 }

 float ao=.34+.34*sat(dock(p+.55*N).x/.55)+.32*sat(dock(p+N*2.4).x/2.4);

 vec2 uv=vec2(p.x+.77*p.z,p.y);

 float grain=grains(uv*.12,.004).r;

 float rust=fb(uv*vec2(1.7,.15)+iSeed*.021)+grain*.58;

 vec3 paint=mix(vec3(.155,.041,.023),vec3(.61,.115,.048),smoothstep(.49,.92,rust));

 vec3 c=m==3.?paint:m==1.?vec3(.21,.204,.19):m==5.?vec3(.57,.59,.59):m==4.?vec3(.31,.295,.254):vec3(.082,.057,.041);

 if(m==4.||m==3.){

  c*=.87+.13*sin(uv.x*26.);

  if((m==4.&&p.y>22.&&abs(p.y-24.)<.46)||(m==3.&&p.x>20.&&abs(p.y-19.6)<.63)){

   if(fract(p.x*.82)>.12)c=vec3(.024,.04,.053);

  }

 }

 c*=.4+1.53*grain;

 c*=ao*(vec3(.315,.465,.64)*(.71+.31*N.y)+vec3(1.74,1.33,.97)*sh*sat(dot(N,L)));

 return c+.12*sh*pow(sat(dot(reflect(d,N),L)),14.);

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 // Track the conveyor, see the warning light ignite and ore drop from the chute.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 o=shotIndex==0?vec3(27.-13.*beat,9.-4.*beat,-79.+12.*beat):
 shotIndex==1?vec3(-12.+23.*beat,4.+7.*beat,-39.+6.*beat):
 shotIndex==2?vec3(38.+6.*beat,8.+3.*beat,-36.+5.*beat):
 vec3(36.-18.*beat,5.+9.*beat,-49.-34.*beat);
 vec3 aim=shotIndex==1?vec3(-18.+30.*beat,13.,0.):shotIndex==2?vec3(30.,12.-5.*beat,-3.):vec3(-3,9,0);
 vec3 look=normalize(aim-o),side=normalize(cross(vec3(0,1,0),look));
 vec3 d=normalize(look*1.37+side*uv.x+cross(look,side)*uv.y);
 float w=d.y<0.?-o.y/d.y:2000.,m;

 float t=traceDock(o,d,w,m);

 vec3 p=o+t*d,c;

 if(m>0.)c=mix(portColor(p,m,d),haze,.063);

 else if(w<175.&&p.z<85.-.58*max(0.,-p.x+9.)){

  float varr;

  vec3 N=seaNormal(p.xz,.00076*w,varr);

  N=normalize(mix(vec3(0,1,0),N,.49));

  vec3 rd=reflect(d,N);

  vec3 refl=mix(vec3(.164,.238,.32),haze,smoothstep(.12,.4,rd.y));

  if(p.z<0.){

   float id,dt=traceDock(p,rd,130.,id);

   if(id>0.)refl=id==3.?vec3(.225,.058,.027):vec3(.045,.058,.07);

  }

  c=mix(vec3(.009,.056,.089),refl,.085+.78*pow(1.-sat(-dot(N,d)),4.));

  c*=.49+.51*smoothstep(-3.,8.,-p.z);

  vec2 a=p.xz*.17+iSeed*.08+vec2(.01*iTime,0);

  float k=siteHash(floor(a));

  vec2 r=fract(a)-.5+.27*vec2(sin(k*27.),cos(k*59.));

  float edge=length(r*vec2(.8,1.4))+.109*fb(32.*r)-.32*pow(k,3.4);

  c*=.64+.36*smoothstep(-.01,.061,edge);

  c+=vec3(.05,.11,.124)*(1.-smoothstep(.0,.014,abs(edge)));

  c=mix(c,mix(vec3(.18,.38,.47),vec3(.76,.87,.92)*(.73+.42*fb(11.*r)),smoothstep(.0,.051,-edge)),1.-smoothstep(-.008,.01,edge));

 }else c=rangeColor(o,d);

 for(int j=0;j<3;j++){

  float h=float(j);

  float s=(1.+h*.76-o.z-.42*(o.x+30.))/(d.z+.42*d.x);

  vec3 a=o+s*d;float x=-a.x-30.;

  float cable=abs(a.y-26.6-.084*x-.0011*x*x+.21*h);

  if(x>0.&&s<t)c=mix(c,vec3(.035,.042,.046),1.-smoothstep(.022,.022+s/iResolution.y,cable));

 }

 float loadTime=filmTime-16.;
 vec3 warning=vec3(25.,21.73,-2.8)-o;
 if(filmTime>11.&&loadTime<8.&&length(warning)<t+2.)
  c+=vec3(2.,.36,.05)*exp(-length(cross(warning,d))*2.3)*pow(.5+.5*sin(filmTime*6.),3.);
 float drop=(-2.8-o.z)/max(d.z,.001);
 vec3 ore=o+drop*d;
 if(drop<t&&ore.y<12.2&&ore.y>0.){
  float fall=loadTime-sqrt((12.2-ore.y)*.204);
  float grit=fb(vec2(ore.x*6.,ore.y+filmTime*12.));
  float amount=smoothstep(0.,.55,fall)*(1.-smoothstep(5.,5.6,fall));
  c=mix(c,vec3(.105,.071,.041)*(.53+grit),amount*(1.-smoothstep(.29,.68,abs(ore.x-33.)-.51*grit)));
 }
 if(m<=0.&&w<175.){
  float splash=length(p.xz-vec2(33.,-2.8));
  c+=vec3(.49,.56,.59)*smoothstep(1.5,2.,loadTime)*(1.-smoothstep(7.,9.,loadTime))*exp(-.44*splash)*fb(p.xz*2.+filmTime);
 }
 c=scatterAir(c,o,d,m>0.?t:min(w,204.),L,vec3(.41,.56,.69),vec3(.83,.72,.63),vec4(1.,7.2,.0037,26.));

 c*=1.27-.21*dot(uv,uv);

 c=pow(max(vec3(0),c/(1.+.59*c)),vec3(.47));

 color=vec4(c+.019*(siteHash(fragCoord)-.5),1.);

}

