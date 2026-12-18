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



// Saltern | mineral works, last light

float sn(vec2 p){

 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);

 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y);

}

float strata(vec2 p){

 mat2 m=mat2(1.73,1.14,-1.14,1.73);

 float a=0.,s=.51;

 for(int i=0;i<6;i++){a+=s*abs(sn(p)-.52);p=m*p+3.17;s*=.51;}

 return a;

}

vec2 haul(vec2 q){

 float r=floor(q.y/124.+.5);

 return vec2(mod(q.x+(r==0.?90.:siteHash(vec2(r,14.))*353.)-filmTime*6.+186.,372.)-186., q.y-r*124.-1.65);

}

float works(vec2 p,out vec4 info){

 vec2 q=vec2(p.x,p.y+28.*sin(p.x*.006)+6.*sin(.017*p.x)+31.);

 float row=floor(q.y/124.);

 float v=q.y-124.*row;

 float j=siteHash(vec2(row,2.4));

 float span=142.+j*109.;

 float x=q.x+(j-.5)*v*.85+row*91.;

 float id=siteHash(vec2(floor(x/span),row)+4.);

 float side=abs(mod(x+span*.5,span)-span*.5);

 float edge=min(side-3.,min(v-6.,124.-v-10.));

 float bank=2.9*clamp(1.-edge/5.,0.,1.);

 float dam=4.*clamp((v-110.)/10.,0.,1.);

 vec2 a=p+vec2(iSeed,7.);

 float f=strata(a*vec2(.005,.003));

 float hill=abs(p.x+101.*sin(p.y*.006)+62.)-428.+(f-.24)*390.;

 hill=max(hill,p.y-575.+220.*(sn(a*.005)-.5));

 float rock=hill*.52+(strata(a*.024)-.23)*35.+p.y*.032;

 float ground=row*4.+bank+dam;

 vec2 tr=abs(haul(q));

 float truck=1.-smoothstep(-.19,.16,max(tr.x-5.2,tr.y-1.65));

 ground+=truck*(2.9+.65*step(2.6,haul(q).x));

 info=vec4(edge,id,rock-ground,truck);

 return max(ground,rock);

}

float elev(vec2 p){vec4 d;return works(p,d);}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;

 // Follow the salt truck across the causeway, then climb above the evaporation beds.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);float truckX=6.*filmTime-90.;
 vec2 roadCenter=vec2(truckX,-29.35-28.*sin(truckX*.006)-6.*sin(.017*truckX));
 float angle=shotIndex==0?.51-.18*beat:shotIndex==1?-.58+.25*beat:shotIndex==2?.74-.68*beat:.19+.52*beat;
 mat2 rot=mat2(cos(angle),sin(angle),-sin(angle),cos(angle));
 float altitude=shotIndex==0?445.-149.*beat:shotIndex==1?152.-42.*beat:shotIndex==2?46.+12.*beat:128.+370.*beat;
 vec3 ro=vec3(0.,altitude,-(altitude-3.)*1.043);
 vec3 rd=normalize(vec3(uv.x,.72*uv.y-1.15,.69*uv.y+1.2));
 rd.xz=rot*rd.xz;ro.xz=rot*ro.xz+roadCenter;
 
 float t=12.,last=t;

 for(int i=0;i<94;i++){

  vec3 p=ro+rd*t;

  float d=p.y-elev(p.xz);

  if(d<.02)break;

  last=t;t+=max(.25,d*.38);

 }

 for(int i=0;i<7;i++){

  float b=.5*(last+t);vec3 p=ro+b*rd;

  if(p.y>elev(p.xz))last=b;else t=b;

 }

 vec3 pos=ro+rd*t;

 vec2 p=pos.xz;

 float px=t/(1.64*iResolution.y);

 vec4 k;float y=works(p,k);

 vec2 e=vec2(max(.28,.62*px),0.);

 vec3 N=normalize(vec3(elev(p-e)-elev(p+e),2.*e.x,elev(p-e.yx)-elev(p+e.yx)));

 vec3 sun=normalize(vec3(-.92,.38,.49));

 float sh=1.,ds=.68;

 for(int i=0;i<30;i++){

  float dh=y+ds*sun.y-elev(p+ds*sun.xz);

  sh=min(sh,clamp(10.*(dh+.18)/ds,0.,1.));ds=ds*1.163+.27;

 }

 vec2 a=p+iSeed;

 vec3 g=grains(a*.011,px*.011);

 vec3 b=grains(a*.057,px*.057);

 float grain=dot(g+b,vec3(.38,.42,.2))-.98;

 float cloudy=sn(a*.017)*.55+sn(a*.049)*.29+sn(a*.123)*.16;

 float edge=min(k.x-5.,-k.z*1.6)+grain*3.+(cloudy-.5)*4.;

 float salt=1.-smoothstep(.7,4.+cloudy*3.,abs(edge+.6));

 vec3 sand=mix(vec3(.46,.265,.16),vec3(.78,.59,.412),cloudy);

 sand=mix(sand,vec3(.94,.85,.704),salt*.98);

 vec2 q=vec2(p.x,p.y+28.*sin(p.x*.006)+6.*sin(.017*p.x)+31.);

 float road=abs(mod(q.y+62.,124.)-62.);

 float lane=1.-smoothstep(2.9,3.8,road+grain*.6);

 lane*=1.-smoothstep(-.1,.2,k.z);

 float tracks=1.-smoothstep(.12,.34+px*.45,abs(mod(road,1.7)-.85));

 sand=mix(sand,vec3(.74,.55,.39)*(1.-.19*tracks),lane);

 N=normalize(N+vec3(g.r-b.r,0.,b.b-g.g)*mix(1.7,.22,lane));

 float ao=clamp(.96+.075*(4.*y-elev(p+3.*e)-elev(p-3.*e)-elev(p+3.*e.yx)-elev(p-3.*e.yx)),.44,1.);

 vec3 land=sand*(1.+grain*.83)*(vec3(.43,.48,.605)*ao+vec3(1.06,.841,.609)*sqrt(max(0.,dot(N,sun)))*sh);

 vec2 car=haul(q);

 land=mix(land,vec3(.95,.76,.52),.42*smoothstep(4.,9.,-car.x)*exp(-.037*abs(car.x)-abs(car.y+grain*3.)*.36));
 vec3 paint=car.x>2.65?vec3(.98,.925,.8):vec3(.34,.21,.16);

 if(car.x>4.4||abs(car.y)>1.33||abs(car.x-2.5)<.33)paint*=.3;

 if(abs(car.y)>1.13&&car.x<2.3)paint=vec3(.97,.57,.22);

 land=mix(land,paint*(.31+.82*sh),k.w*step(k.z,0.));

 float id=k.y;

 vec3 brine=mix(vec3(.033,.226,.23),vec3(.32,.758,.695),smoothstep(.03,.74,id));

 if(id>.74)brine=mix(vec3(.61,.264,.133),vec3(.965,.61,.355),(id-.74)*3.85);

 if(id<.09)brine=vec3(.78,.742,.639);

 float depth=exp(-.114*max(edge,0.));

 brine=mix(brine,vec3(.86,.854,.71),depth*(.25+.53*cloudy));

 brine*=.91+.18*cloudy+.13*grain*depth;

 float variance;

 vec3 w=seaNormal(p,px,variance);

 vec3 R=reflect(rd,normalize(mix(vec3(0,1,0),w,.36)));

 vec3 sky=mix(vec3(.44,.605,.76),vec3(1.,.751,.51),pow(max(0.,dot(R,sun)),6.));

 vec3 water=mix(brine*(.61+.39*sh),sky,.085+.48*pow(1.-max(0.,R.y),2.));

 water+=sh*vec3(1.,.79,.51)*pow(max(0.,dot(R,sun)),180.);

 vec3 col=mix(land,water,smoothstep(-.25,max(.55,px),edge));

 col=mix(col,vec3(.817,.698,.651),1.-exp(-max(t-330.,0.)*.00031));

 col=scatterAir(col,ro,rd,t,sun,vec3(.56,.58,.62),vec3(1.7,1.17,.63),vec4(0.,94.,.00077,278.));

 col=clamp((col-.39)*1.08+.39,0.,1.);

 col*=1.-.123*dot(uv,uv);

 color=vec4(col+.009*(siteHash(fragCoord)-.5),1.);

}

