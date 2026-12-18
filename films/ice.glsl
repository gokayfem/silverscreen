uniform highp sampler2D geology,evergreen,deciduous;
uniform float divider;
bool revised(){return gl_FragCoord.x>=divider*iResolution.x;}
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

// Ice passage. +Z follows the underglacial stream towards the terminus.
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1099,.0931,.1031));
 q+=dot(q,q.yxz+33.81);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float sat(float x){return clamp(x,0.,1.);}
// Gap between the two closest fracture nuclei. Retain a dark lip beside each split.
float fissure(vec2 p){
 vec2 cell=floor(p),f=fract(p),d=vec2(8.);
 for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
  vec2 o=vec2(i,j),k=cell+o;
  vec2 v=o+.16+.68*vec2(hash(k),hash(k+31.7))-f;
  float r=dot(v,v);
  d=vec2(min(d.x,r),min(d.y,max(d.x,r)));
 }
 return sqrt(d.y)-sqrt(d.x);
}
float trappedAir(vec2 p,float w){
 vec2 k=floor(p);
 vec2 v=fract(p)-.2-.6*vec2(hash(k),hash(k+16.4));
 float r=.035+.115*hash(k-9.3);
 float a=max(w,.012);
 return (1.-smoothstep(r-a,r+a,length(v*vec2(1.,1.44))))*sat(r/a);
}
float drift(vec2 u){
 return n(u*vec2(14.,3.2))+.43*n(u*vec2(37.,11.));
}
float fb(vec2 p){
 float s=0.,a=.51;
 for(int i=0;i<6;i++){s+=a*n(p);p=mat2(1.72,1.21,-1.21,1.72)*p+7.13;a*=.51;}
 return s;
}
float path(float z){return 1.19*sin(z*.285)+.63*sin(z*.54+.9);}
float shell(vec3 p){
 float z=p.z;
 float x=p.x-path(z)-.16*p.y*sin(z*.56);
 float w=4.54+.82*sin(.69*z)+.42*sin(1.37*z+.8);
 float roof=5.3+1.14*sin(.48*z)+.54*sin(1.16*z);
 float a=max(0.,p.y-1.49);
 vec2 q=vec2(x/w,a/(roof-1.49));
 float d=(1.-length(q))*4.1;
 vec2 u=vec2(z+.39*sin(p.y*1.34+z*.63),x-.5*p.y);
 d+=1.43*(n(u*.61)-.5);
 float flute=sin(z*2.45+.94*sin(p.y+z)+.72*x+2.9*n(u*.73));
 d+=.42*sqrt(flute*flute+.035)+.27*(n(u*2.41)-.5)+.085*(n(u*5.4+vec2(sin(iSeed*2.53),sin(iSeed*4.17))*7.)-.5);
 return max(d,z-29.4+.45*sin(p.y*1.8+x));
}
float snow(vec2 p){
 float b=abs(p.x-path(p.y)-.54*sin(p.y*1.13));
 float ridge=.26+.17*b+.76*n(p*.53)+.26*n(p*1.29);
 float edge=b-1.23+.62*(n(p*.76)-.5);
 return (ridge-.57)*smoothstep(-.53,1.48,edge)+.033*n(p*3.4)-.118;
}
float terrain(vec3 p){
 float f=p.y-max(.0,snow(p.xz));
 return min(shell(p),f);
}
float marchGap(vec3 p){
 float f=p.y-1.38;
 if(p.y<1.81)f=p.y-max(.0,snow(p.xz));
 return min(shell(p),f);
}
vec3 norm(vec3 p,float h){
 vec2 e=vec2(h,0.);
 return normalize(vec3(terrain(p+e.xyy)-terrain(p-e.xyy),terrain(p+e.yxy)-terrain(p-e.yxy),terrain(p+e.yyx)-terrain(p-e.yyx)));
}
vec3 outside(vec3 r){
 return mix(vec3(1.69,2.34,2.82),vec3(.43,1.27,2.1),smoothstep(.04,.34,r.y));
}
float alpine(vec2 u){
 return 7.83-.91*length((u-vec2(6.,64.))*vec2(1.,.72))+6.83*(fb(u*.24)-.44);
}
vec3 farRange(vec3 ro,vec3 rd){
 vec3 c=outside(rd);
 float s=33.;
 for(int j=0;j<45;j++){
  vec3 a=ro+s*rd;
  if(a.z>78.||a.y>12.)break;
  float h=a.y-alpine(a.xz);
  if(h<.076){
   vec2 e=vec2(.088,0.);
   vec3 N=normalize(vec3(alpine(a.xz-e)-alpine(a.xz+e),.176,alpine(a.xz-e.yx)-alpine(a.xz+e.yx)));
   float sun=max(0.,dot(N,normalize(vec3(.78,.46,.31))));
   c=vec3(.081,.242,.447)+vec3(1.62,1.71,1.56)*sun*sat(.52+N.y);
   c=mix(c,vec3(.46,.73,1.03),1.-smoothstep(-.026,.09,rd.y));
   break;
  }
  s+=max(.083,.42*h);
 }
 return c;
}
vec3 skyLight(vec3 p,vec3 N,vec3 rd){
 vec3 L=normalize(vec3(1.08,2.74,30.)-p);
 float face=dot(L,N);
 float ao=sat(.23+.72*shell(p+N*.93));
 float fres=pow(sat(1.+dot(N,rd)),3.);
 float beam=.83*pow(sat(dot(reflect(rd,N),L)),10.)*smoothstep(.0,.27,-dot(N,rd));
 float scatter=.072+.63*pow(sat(.49+.5*face),1.37)+.66*beam;
 float nearGap=shell(p+L*3.1),farGap=shell(p+L*5.3);
 float escape=sat(.24+.17*(nearGap+farGap));
 vec3 c=mix(vec3(.001,.007,.037),vec3(.009,.251,.536),scatter*ao);
 c+=vec3(.018,.235,.32)*escape*scatter;
 // Thin projecting ribs transmit daylight even on their shadowed faces.
 float thickness=max(0.,.45-nearGap)+.57*max(0.,-farGap);
 float backlit=sat(.58-.8*face)*sat(.39+.21*farGap)*ao;
 c+=vec3(.058,.38,.37)*exp(-vec3(3.4,1.55,.86)*thickness)*backlit;
 c+=vec3(.018,.087,.141)*fres;
 c+=vec3(.95,1.32,1.38)*beam*escape;
 return c;
}
vec3 film(vec3 a){
 return pow(clamp((a*(2.51*a+.03))/(a*(2.43*a+.59)+.14),0.,1.),vec3(.45455));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float grain=hash(fragCoord);
 float t=filmTime*.49;
 float track=shotProgress;
 float z=shotIndex==0 ? -1.+6.*track : shotIndex==1 ? 5.+4.*track : shotIndex==2 ? 9.+6.*track : 15.+12.5*track;
 float heightCam=shotIndex==0 ? 2.12-.75*track : shotIndex==1 ? 1.06+.47*track : shotIndex==2 ? 1.7+.52*track : 1.76+.14*track;
 vec3 ro=vec3(path(z)+.67*sin(.56*t),heightCam,z);
 vec3 aim=vec3(path(z+5.)*.71,2.18,z+7.5);
 if(shotIndex==1)aim.y=.12+1.58*track;
 if(shotIndex==2)aim.xy+=vec2(4.2-2.92*track,2.83-track);
 if(shotIndex==3)aim.x=mix(aim.x,1.,track);
 vec3 F=normalize(aim-ro),R=normalize(cross(vec3(.047*sin(t*.81),1.,0.),F));
 vec3 rd=normalize(F*.938+R*uv.x+cross(F,R)*uv.y);
 float l=.04,id=0.;
 vec3 c=outside(rd);
 for(int j=0;j<166;j++){
  vec3 p=ro+rd*l;
  if(p.z>30.||l>45.)break;
  float d=marchGap(p);
  if(d<.00051*l||j==165){
   float e=max(.0013,l*.92/iResolution.y);
   vec3 N=norm(p,max(.008,1.52*e));
   vec2 u=p.xz;
   vec3 L=normalize(vec3(1.08,2.74,30.)-p);
   float ao=sat(.25+.66*terrain(p+N*.84));
   float wallGap=shell(p);
   if(wallGap<.004+l*.0006){
    id=1.;
    vec2 q=vec2(p.z-.39*p.x,p.y-.29*p.x);
    vec2 seed=vec2(sin(iSeed*7.814),sin(iSeed*13.73));
    float mottled=fb(q*3.3+seed*13.);
    float fold=fb(u*.41);
    float h=p.y+.215*sin(.84*p.z+.61*p.x)+.64*fold+.071*mottled;
    float layer=fb(vec2(p.z*.86,h*39.)+seed*27.);
    float fault=fissure(q*vec2(.86,.59)+seed*17.+vec2(.113*mottled,.18*n(q*2.)+.024*layer));
    float width=.0025+e;
    float crack=(1.-smoothstep(.0,width,fault))*sat(.005/width);
    float lip=1.-smoothstep(width,3.*width,fault);
    float silt=n(vec2(p.z*.47,h*4.7)+seed*9.);
    float seams=smoothstep(.62,.81,silt+.23*(layer-.5))*(1.-smoothstep(.6,4.3,p.y));
    float air=trappedAir(q*32.+seed,e*30.)*smoothstep(.41,.69,.6*mottled+.4*layer);
    vec3 frostVein=vec3(.5,0.,.5);
 if(revised())frostVein=weatherRock(N,p*vec3(.86,1.63,1.),.147,e,.19);
float flash=.57*pow(sat(dot(reflect(rd,N),L)),44.)*smoothstep(.0,.26,-dot(N,rd));
    c=skyLight(p,N,rd)*(.49+.56*mottled+.46*layer);
    c=mix(c,c*vec3(.58,.29,.17)+vec3(.018,.014,.012)*mottled,.82*seams);
    c*=1.-.31*lip*smoothstep(.34,.64,mottled);
    if(revised()){
 c*=.966+.32*(frostVein.r-.41)-.23*frostVein.g;
 c+=vec3(.123,.23,.26)*frostVein.g*(.25+.81*layer);
 }
float wake=p.z-8.-2.24*(filmTime-14.)+.81*p.y;
    c+=vec3(.09,.74,1.26)*exp(-.31*wake*wake)*(.22*lip+2.67*crack+.11*layer);
    c+=vec3(.16,.35,.45)*crack*smoothstep(.34,.64,mottled);
    float milk=smoothstep(.35,.75,.56*fold+.23*mottled+.21*layer);
    c+=vec3(.045,.132,.138)*milk*(.24+sat(2.*c.g));
    c+=vec3(.21,.32,.34)*air*(.29+milk);
    c+=vec3(.49,.83,1.)*flash;
    c+=vec3(.038,.104,.18)*smoothstep(.71,.9,layer);
    c*=1.+vec3(.24*seed.x,.19*seed.y,-.11*seed.y);
    c*=(.23+.81*ao)*(.47+.69*smoothstep(1.,23.,p.z));
    if(p.y<1.95)c*=.38+.62*smoothstep(.0,.35,p.y-snow(u));
   }else if(snow(p.xz)>.0){
    id=2.;
    vec2 wind=vec2(u.x+.32*sin(.91*u.y)+.18*n(u*1.7),u.y);
    float relief=drift(wind);
    float lod=1.-smoothstep(.009,.043,e);
    vec2 slope=vec2(drift(wind+vec2(.012,0)),drift(wind+vec2(0,.012)))-relief;
    N=normalize(N-.42*lod*vec3(slope.x,0.,slope.y));
    float light=sat(.22+.45*N.y+.36*dot(N,L));
    c=vec3(.264,.475,.726)*light*ao*(.36+.57*sat(.4+shell(p+L*6.)*.32))*(.76+.42*fb(u*4.));
    if(revised()){
 vec3 grainsSnow=grains(wind*1.12,e);
 c*=.99+.17*(grainsSnow.r-.45)+.16*(grainsSnow.b-.5);
 }
float crystals=n(u*87.);
    c*=1.+lod*(.18*(relief-.71)+.105*(crystals-.5));
    float dirt=(1.-smoothstep(.01,.32,p.y))*smoothstep(.34,.83,relief*.52+.44*crystals);
    c*=mix(vec3(1.),vec3(.42,.31,.23),dirt);
    c+=vec3(.25,.33,.39)*lod*smoothstep(.954,.998,crystals)*light*ao;
    c+=vec3(.54,.56,.61)*pow(sat(dot(reflect(rd,N),L)),23.);
    c*=(.32+.68*smoothstep(.0,.69,wallGap))*(.61+.39*smoothstep(.0,.12,p.y));
   }else{
    id=3.;
    vec3 b=ro-rd*(ro.y/min(-.001,rd.y))+vec3(0,.013,0);
    vec2 flow=b.xz*1.6+vec2(0.,iTime*.28);
    // Project a pixel onto the stream plane before selecting the FFT mip levels.
    float footprint=1.84*e/max(.08,-rd.y);
    vec2 levels=max(vec2(.3,1.6),log2(256.*footprint/vec2(12.,2.1)));
    vec4 longWave=textureLod(slope2,flow/12.,levels.x);
    vec4 shortWave=textureLod(slope3,flow/2.1,levels.y);
    vec2 ripples=longWave.xy+shortWave.xy;
    vec2 unresolved=longWave.zw+shortWave.zw-longWave.xy*longWave.xy-shortWave.xy*shortWave.xy;
    float blur=sat(.22+1.6*footprint+.65*sqrt(max(0.,unresolved.x+unresolved.y)));
    vec3 v=reflect(rd,normalize(vec3(-.22*ripples.x,1.,-.28*ripples.y)));
    float portal=pow(sat(dot(v,normalize(vec3(1.08,2.74,30.)-b))),32.);
    vec3 ambient=vec3(.035,.16,.29)+vec3(.29,.48,.58)*portal;
    vec3 reflection=ambient;
    float s=.057;
    for(int k=0;k<69;k++){
     vec3 a=b+s*v;
     if(a.z>30.){reflection=mix(ambient,farRange(b,v),.53);break;}
     float dist=marchGap(a);
     if(dist<.003+s*.001||k==68){
      vec3 W=norm(a,min(.32,.019+.46*footprint+.013*s));
      float gap=shell(a);
      vec3 bank=vec3(.23,.46,.67)*sat(.37+.47*W.y+.35*dot(W,L));
      reflection=gap>.12?bank:mix(skyLight(a,W,v),bank,smoothstep(.006,.12,gap));
      reflection=mix(reflection,ambient,max(smoothstep(50.,68.,float(k)),.68*smoothstep(23.,30.,a.z)));
      break;
     }
     s+=max(.038,.66*dist);
    }
    reflection=mix(reflection,ambient,min(.72,blur));
    c=mix(vec3(.006,.043,.089),reflection,.16+.49*pow(1.+rd.y,4.));
    c=mix(c,vec3(.32,.52,.67),.26*smoothstep(-.133,-.014,snow(u)));
   }
   float fog=1.-exp(-.011*l);
   c=mix(c,vec3(.19,.52,.81),fog*fog);
   c+=vec3(.076,.161,.237)*smoothstep(20.,31.,p.z);
   break;
  }
  l+=max(.00061*l,.482*d);
 }
 if(id==0.)c=.62*farRange(ro,rd);
 c/=1.+.16*max(c-vec3(.62),vec3(0.));
 c=film(c*(1.02-.29*dot(uv,uv)))+.018*(grain-.5);
 if(iDebug==1)c=vec3(sat(l/34.));
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}

