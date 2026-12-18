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



float vn(vec2 p){

 vec2 a=floor(p),u=fract(p);u=u*u*(3.-2.*u);

 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),u.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),u.x),u.y);

}

float vf(vec2 p){

 float f=0.,a=.52;

 for(int j=0;j<6;j++){f+=a*vn(p);p=mat2(1.68,1.24,-1.24,1.68)*p+7.1;a*=.5;}

 return f;

}

float repv(float x,float d){return abs(mod(x+.5*d,d)-.5*d);}

float vBox(vec3 p,vec3 b){

 vec3 d=abs(p)-b;

 return max(max(d.x,d.y),d.z);

}

float vStock(vec3 p,float phase){

 float x=p.x,y=p.y,z=abs(p.z);

 if(x>20.){

  float k=repv(x-29.5,19.);

  float d=max(max(k-9.11,z-1.36),max(.99-y,y-3.67));

  d=min(d,max(k-9.17,max(length(vec2(z,y-1.76))-2.39,3.62-y)));

  d=min(d,max(k-9.5,max(z-.95,max(.63-y,y-3.47))));

  d=min(d,vBox(vec3(k,y-.93,z),vec3(9.19,.084,1.42)));

  d=min(d,vBox(vec3(k-6.53,y-.58,z),vec3(1.55,.21,1.18)));

  d=min(d,max(length(vec2(abs(k-6.53)-1.,y-.46))-.46,abs(z-.87)-.17));

  d=min(d,max(length(vec2(repv(k,3.3),z))-.25,abs(y-4.12)-.115));

  return d;

 }

 float R=length(vec2(y-2.56,z));

 float d=max(R-1.01,abs(x-5.52)-4.4);

 d=min(d,max(R-1.06,max(abs(x-5.52)-4.39,repv(x,1.48)-.052)));

 d=min(d,max(R-.915,abs(x-1.08)-.15));

 d=min(d,max(R-.78,abs(x-1.)-.116));

 d=min(d,max(length(vec2(y-3.21,z))-.184,abs(x-.87)-.248));

 float flue=length(vec2(x-2.,z));

 d=min(d,max(flue-.29-.11*smoothstep(4.03,4.32,y),abs(y-3.89)-.48));

 d=min(d,max(flue-.43,abs(y-4.33)-.055));

 d=min(d,length(vec3(abs(x-6.)-1.46,max(0.,y-3.8),z)+vec3(0,max(0.,3.46-y),0))-.43);

 d=min(d,vBox(vec3(x-10.98,y-2.51,z),vec3(1.73,1.29,1.31)));

 d=min(d,max(abs(x-11.05)-2.,max(length(vec2(y-1.89,z))-2.36,3.74-y)));

 d=min(d,vBox(vec3(x-16.52,y-2.17,z),vec3(3.24,1.18,1.31)));

 d=min(d,vBox(vec3(x-16.52,y-3.32,z),vec3(3.29,.063,1.38)));

 d=min(d,vBox(vec3(x-16.25,y-3.38,z),vec3(2.35,.23,1.12))+.09*sin(x*6.)*sin(z*8.));

 d=min(d,vBox(vec3(x-10.,y-1.16,z),vec3(9.92,.11,.74)));

 d=min(d,vBox(vec3(x-6.65,y-1.67,z),vec3(6.1,.075,1.36)));

 d=min(d,vBox(vec3(x-.3,y-.89,z),vec3(.144,.192,1.3)));

 d=min(d,max(abs(x-.07)-.19,length(vec2(y-.94,z-.93))-.16));

 d=min(d,max(length(vec2(y-2.72,z-1.127))-.046,abs(x-5.5)-4.2));

 d=min(d,max(length(vec2(y-1.96,z-1.097))-.088,abs(x-6.2)-3.3));

 d=min(d,vBox(vec3(x-2.34,y-1.06,z-.97),vec3(.72,.365,.34)));

 float wheel=length(vec2(repv(x-4.,1.76),y-.836));

 d=min(d,max(abs(z-.97)-.166,max(abs(x-5.76)-2.61,wheel-.83)));

 d=min(d,max(abs(z-.99)-.136,max(length(vec2(repv(x-.9,1.58),y-.52))-.52,min(x-3.,8.44-x))));

 d=min(d,vBox(vec3(x-5.5,y-.83-.35*sin(phase),z-1.26),vec3(2.63,.078,.056)));

 d=min(d,max(length(vec2(repv(x-4.-.35*cos(phase),1.76),y-.83-.35*sin(phase)))-.136,max(abs(z-1.24)-.12,abs(x-5.76)-2.4)));

 return min(20.01-x,d);

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 float t=iTime-4.,s=iSeed*.21,focus=1.74;

 // Meet the locomotive, track level with its wheels, then let it pull ahead.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);float front=-24.+2.6*filmTime;
 vec3 ro=shotIndex==0?vec3(34.-9.*beat,16.-7.*beat,46.-9.*beat):
 shotIndex==1?vec3(front+25.-6.*beat,6.+4.*beat,24.-5.*beat):
 shotIndex==2?vec3(front+11.-5.*beat,2.4+2.*beat,14.+3.*beat):
 vec3(52.+12.*beat,9.+16.*beat,31.+37.*beat);
 float aimX=shotIndex==0?-7.:shotIndex==3?29.+9.*beat:front-3.;
 vec3 fw=normalize(vec3(aimX-ro.x,0,-ro.z)),rt=vec3(-fw.z,0,fw.x);
 vec3 look=normalize(vec3(aimX,shotIndex==0?-3.:shotIndex==3?-4.:2.58,0.)-ro);
 vec3 rd=normalize(look*focus+rt*uv.x+cross(rt,look)*uv.y);

 vec2 q=vec2(dot(rd,rt),rd.y)/dot(rd,fw);

 float r=length(q-vec2(.294,-.014));

 float sky=vf(q*vec2(5.,34.)+s);

 vec3 glow=vec3(1,.55,.24);

 vec3 air=vec3(.67,.749,.815)+glow*(.47*exp(-r*3.));

 vec3 c=air+glow*(.25+.59*exp(-r*10.)+.9*exp(-r*60.))-.24*sky;

 float pix=1./(focus*iResolution.y);

 // Successive moraine ridges and bands of spruce

 for(int j=17;j>=0;j--){

  float i=float(j),d=79.+i*6.2+i*i*2.9;

  float x=q.x*d+dot(rt,ro);

  float y=ro.y+q.y*d;

  vec2 a=vec2(x/(43.+.19*d),s+i*7.);

  float h=-49.+d*(.012+.22*abs(q.x-.14))+(vf(a)-.53)*(.52*d+25.);

  float mist=vf(vec2(x*.023-t*.014,y*.092+i+s));

  float f=1.-exp(-d*.0025-.015*max(0.,-y+mist*30.-8.));

  vec3 wood=vec3(.059,.122,.144)+vec3(.27,.29,.32)*(.41*mist+.63*vf(a*13.));

  float al=step(y,h);

  for(int k=-1;k<=1;k++){

   float cell=floor(x/3.)+float(k);

   float n=siteHash(vec2(cell,i+s));

   float cx=(cell+.14+.72*n)*3.;

   float ht=6.+10.*n;

   float base=-49.+d*(.012+.22*abs((cx-dot(ro,rt))/d-.14))+(vf(vec2(cx/(43.+.19*d),a.y))-.53)*(.52*d+25.);

   vec2 st=vec2(.5+(x-cx)/(.43*ht),.19+(y-base)/ht);

   vec4 pine=stand(evergreen,st,floor(n*8.),pix*d/ht);

   wood=mix(wood,vec3(.024,.06,.083)+pine.rgb*vec3(.57,.53,.51)+pow(max(st.y,0.),3.)*vec3(.18,.18,.2),pine.a);

   al=max(al,pine.a);

  }

  c=mix(c,scatterAir(mix(wood,air+glow*.08*(mist-.5),f),ro,rd,d,fw+.294*rt+vec3(0.,.04,0.),vec3(.49,.601,.712),vec3(.098,.062,.031),vec4(-13.,23.,.0047,25.)),al);

 }

 

 vec3 steel=vec3(.059,.073,.096);

 // Two parallel lattice girders, splayed towers, gussets, railings

 for(int j=0;j<2;j++){

  float z=j==0?-2.35:2.35;

  float dep=(z-ro.z)/rd.z;

  vec2 p=ro.xy+rd.xy*dep;

  float x=p.x,y=-p.y,w=dep*pix;

  float tx=repv(x-4.,29.),tw=3.3+.08*y;

  float v=repv(y-5.,7.);

  float brace=abs(tx/tw-v/3.5)*2.9;

  float tower=min(abs(tx-tw)-.24,max(tx-tw,min(brace-.105,v-.125)));

  float truss=min(min(abs(y-4.6)-.19,repv(x,4.)-.115),abs(repv(x,8.)-abs(y-.75))*.67-.15);

  truss=max(truss,max(y-4.8,.7-y));

  float rail=max(min(repv(x,2.)-.035,repv(y,.45)-.03),max(-y-.92,y));

  float dist=min(rail,min(max(tower,4.5-y),min(truss,abs(y-.45)-.48)));

  float grain=grains(p*.062,w*.062).r;

  vec3 iron=steel*(.75+grain)+vec3(.17,.114,.064)*smoothstep(.04,.17,-dist)*grain;

  if(j==0)iron*=.67;

  if(y<.09&&y>-.04)iron=vec3(.71,.75,.78);

  c=mix(c,scatterAir(mix(iron,air,1.-exp(-dep*.00125-.016*max(0.,y-10.))),ro,rd,dep,fw+.294*rt+vec3(0.,.04,0.),vec3(.49,.601,.712),vec3(.098,.062,.031),vec4(-13.,23.,.0047,25.)),smoothstep(-w,w,-dist));

 }

 // Snow along the track and sleepers

 float D=-ro.y/min(-.001,rd.y);

 vec3 b=ro+rd*D;

 if(abs(b.z)<2.37){

  c=vec3(.46,.5,.56)*(.64+.36*grains(b.xz*.14,D*pix*.14).r);

  if(abs(b.z)<1.34&&repv(b.x,.64)<.126)c*=.47;

  if(abs(abs(b.z)-.83)<.08)c=vec3(.19,.2,.22);

  c*=mix(.24,1.,smoothstep(1.45,2.34,abs(b.z)+max(0.,b.x-front)));

 }

 vec3 origin=vec3(front-ro.x,ro.yz),ray=vec3(-rd.x,rd.yz);

 vec3 t0=(vec3(-.2,0.,-1.53)-origin)/ray,t1=(vec3(194.,4.5,1.53)-origin)/ray;

 vec3 lo=min(t0,t1),hi=max(t0,t1);

 float d=max(lo.x,max(lo.y,lo.z)),endD=min(hi.x,min(hi.y,hi.z));

 float phase=front/.83;

 for(int j=0;j<94;j++){

  if(d>endD||d<0.)break;

  vec3 P=origin+d*ray;

  float sd=vStock(P,phase);

  if(sd<.005){

   vec2 e=vec2(.019,0.);

   vec3 N=normalize(vec3(vStock(P+e.xyy,phase)-vStock(P-e.xyy,phase),vStock(P+e.yxy,phase)-vStock(P-e.yxy,phase),vStock(P+e.yyx,phase)-vStock(P-e.yyx,phase))+1e-6);

   float x=P.x,y=P.y,z=abs(P.z);

   float dirt=grains((P.xy+P.z*vec2(.16,1.))*.21,d*pix*.21).r;

   float rain=vn(vec2(x*15.,y*.95));

   float ao=clamp(vStock(P+.24*N,phase)/.24,.21,1.);

   vec3 m=vec3(.063,.072,.082),em=vec3(0.);

   float shine=1.;

   vec3 burgundy=vec3(.37,.052,.046)*(.7+.35*dirt+.19*rain);

   if(x>20.){

    float k=mod(x-20.,19.)-9.5;

    if(y>1.&&y<3.62&&z>1.29){

     m=burgundy;

     float u=mod(k+.87,1.74)-.87;

     float n=siteHash(vec2(floor(k/1.74+.5),floor((x-20.)/19.)+s));

     if(abs(k)>7.93){u=abs(k)-8.53;m*=.64;}

     vec2 ww=abs(vec2(u,y-2.68))-vec2(abs(k)>7.93?.22:.473,.406);

     float windowDist=length(max(ww,0.))+min(0.,max(ww.x,ww.y))-.093;

     if(windowDist<.072)m=steel*.62;

     if(windowDist<.0){

      m=vec3(.094,.125,.149);

      float curtain=smoothstep(.28,.33,abs(u+n*.23-.1))*(.5+.33*sin(57.*u));

      float blinds=smoothstep(.0,.06,y-3.21+.56*pow(n,4.));

      float light=smoothstep(.145,.48,n)*(.74+.25*n);

      float passenger=1.-smoothstep(.15,.21,length(vec2(u+.28-n*.54,max(0.,y-2.41))));

      em=vec3(1.08,.692,.334)*light*(1.-.63*curtain)*(1.-.67*blinds)*(1.-.84*passenger)*(.63+.4*smoothstep(2.26,2.99,y));

      em*=smoothstep(.016,.042,abs(y-2.966));

      em+=vec3(.17,.147,.119)*exp(-abs(y-3.)*12.);

     }

     em+=glow*.081*exp(-abs(windowDist)*5.)*n;

     if(abs(y-1.926)<.036||abs(y-3.44)<.026)m=vec3(.75,.51,.25);

     if(abs(u)>.848)m*=.55;

     if(length(vec2(repv(y,.143),abs(u)-.805))<.024)m+=.108;

     if(y<1.39)m*=.58+.18*sin(41.*y);

    }

    if(y>=3.62){

     m=vec3(.126,.15,.18)*(.8+.43*dirt);

     if(repv(k,1.65)<.032)m*=.51;

     m+=.23*smoothstep(.92,1.18,N.y+.26*dirt);

    }

   }else{

    if(x>9.26&&y>1.75&&y<3.71&&z>1.28){

     m=burgundy*.71;

     if(x<12.76&&abs(x-11.)<1.24&&abs(y-2.928)<.58){

      m=steel;

      if(repv(x-11.,1.22)>.088&&abs(y-2.93)<.49)em=glow*(.19+.55*rain)*smoothstep(2.43,3.11,y);

     }

     if(abs(y-2.12)<.034||abs(y-3.15)<.028&&x>13.)m=vec3(.65,.4,.171);

     if(repv(x,.86)<.044)m*=.55;

    }

    if(x<.45&&z<1.24)m=burgundy;

    if(x<.65&&y>3.0)em=glow*1.8;

    if(x<9.26&&y>1.72){

     if(abs(y-2.72)<.06&&z>1.07)m=vec3(.38,.286,.162);

     if(repv(x,1.48)<.056)m*=1.97;

     if(length(vec2(repv(x,.174),y-2.27))<.037)m+=.14;

     if(x<1.15&&abs(length(vec2(y-2.56,z))-.768)<.036)m+=.124;

    }

    if(x<8.5&&x>3.&&y<1.62){

     vec2 wh=vec2(mod(x-4.+.88,1.76)-.88,y-.83);

     float rad=length(wh);

     m=vec3(.17,.042,.027)*(.34+.66*step(.6,cos(14.*(atan(wh.y,wh.x)-phase))));

     if(rad>.753||z>1.18)m=vec3(.39,.354,.313);

    }

   }

   float rim=pow(max(0.,dot(reflect(ray,N),normalize(vec3(-.58,.81,-.12)))),13.);

   vec3 lit=m*(.74+.43*max(.0,N.y)+.34*dirt)+vec3(.174,.196,.235)*pow(max(0.,N.y),3.)+glow*.48*rim;

   lit*=ao*mix(.39,1.,smoothstep(.19,1.8,y));

   c=scatterAir(mix(lit+em,air,1.-exp(-d*.00186)),ro,rd,d,fw+.294*rt+vec3(0.,.04,0.),vec3(.49,.601,.712),vec3(.098,.062,.031),vec4(-13.,23.,.0047,25.));

   break;

  }

  d+=sd*.91;

 }

 float lamp=length((ro+rd*((front-.61-ro.x)/rd.x)).yz-vec2(3.21,0.));

 c+=glow*(1.4*exp(-lamp*4.)+.22*exp(-lamp*1.2));

 float nearD=(2.35-ro.z)/rd.z;

 vec2 railP=ro.xy+rd.xy*nearD;

 float railDist=max(min(repv(railP.x,2.)-.03,repv(railP.y,.43)-.025),max(-railP.y,railP.y-.88));

 c=mix(c,scatterAir(mix(steel,air,1.-exp(-nearD*.0013)),ro,rd,nearD,fw+.294*rt+vec3(0.,.04,0.),vec3(.49,.601,.712),vec3(.098,.062,.031),vec4(-13.,23.,.0047,25.)),smoothstep(-nearD*pix,nearD*pix,-railDist));

 // Backlit exhaust

 float dep=-ro.z/rd.z;

 vec2 p=ro.xy+rd.xy*dep;

 float l=front-p.x-2.;

 float width=.46+.43*smoothstep(12.,15.,filmTime)*(1.-smoothstep(16.,19.,filmTime))+.235*max(0.,l);

 vec2 a=vec2(p.x+t*1.3,p.y-.73*t+s);

 float n=vf(a*.66);

 float plume=abs(p.y-4.32-1.67*sqrt(max(0.,l))+(n-.5)*width*2.4)/width;

 float smoke=(1.-smoothstep(.23,1.24,plume))*smoothstep(-.42,.26,l)*exp(-.027*max(l,0.));

 c=mix(c,mix(vec3(.39,.42,.46),vec3(1.,.932,.839),smoothstep(.18,.77,n+.07*(p.y-5.-sqrt(max(l,0.))))),smoke);

 c+=glow*.108*exp(-r*4.);

 c*=1.035-.105*dot(uv,uv);

 c+=(siteHash(fragCoord)-.5)*.019;

 color=vec4(c,1.);

}



