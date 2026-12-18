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

float h(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(h(a),h(a+vec2(1,0)),b.x),mix(h(a+vec2(0,1)),h(a+1.),b.x),b.y);
}
float fb(vec2 p){
 float f=0.,w=.52;
 for(int i=0;i<7;i++){f+=w*n(p);w*=.51;p=mat2(1.75,1.13,-1.13,1.75)*p+3.11;}
 return f;
}
vec3 ro,rd;
vec3 normal=vec3(0.),pos=vec3(0.),size=vec3(0.);
float t=90.,id=0.;
const vec3 gold=vec3(1.,.58,.208),ion=vec3(.31,.79,1.);
vec3 flare=vec3(0.);
void hull(vec3 center,vec3 r,float material,float tilt){
 vec3 dir=rd,eye=ro-center;
 float s=sin(tilt),c=cos(tilt);
 mat2 spin=mat2(c,s,-s,c);
 dir.xy*=spin;eye.xy*=spin;
 vec3 d=-eye/dir,l=r/abs(dir);
 vec3 low=d-l,high=d+l;
 float f=max(low.x,max(low.y,low.z));
 if(f>.001&&f<t&&f<min(high.x,min(high.y,high.z))){
  normal=-sign(dir)*step(low.yzx,low)*step(low.zxy,low);
  pos=eye+f*dir;
  normal.xy=spin*normal.xy;
  size=r; t=f;id=material;
 }
}
// Drydock / compound curves approximated by rolled plate chines.
float nearD,farD;
vec3 face;
void plane(vec3 v,float d){
 float a=dot(v,rd);
 float l=(d-dot(v,ro))/a;
 if(a<0.&&l>nearD){nearD=l;face=normalize(v);}
 if(a>0.)farD=min(farD,l);
}
void clipShip(){
 nearD=.0;farD=80.;
 plane(vec3(.126,1,.022),7.13);
 plane(vec3(-.126,-1,-.022),-2.1);
 plane(vec3(0,-.53,-1),-11.2);
 for(int i=0;i<2;i++){
  float s=float(i)*2.-1.;
  plane(vec3(s,-.14,0),3.61);
  plane(vec3(s,-.175,-.17),1.21);
  plane(vec3(s,-.26,-.4),-1.47);
  plane(vec3(s,-.45,-.81),-6.64);
  plane(vec3(s,-.63,-1.33),-14.13);
  plane(vec3(s,-.86,-1.83),-19.79);
  plane(vec3(s,-.9,0),1.23);
  plane(vec3(s,-2.,0),-1.85);
 }
}
void vessel(){
 clipShip();
 if(nearD<farD&&nearD<t){
  id=10.;normal=face;t=nearD;
 }
}
// Fractional pixel coverage for narrow steel members in the crane plane.
float steelAlpha=0.,steelDepth=90.;
void member(vec2 q,vec2 r,float angle,float px,float d){
 float c=cos(angle),si=sin(angle);
 vec2 local=abs(q*mat2(c,si,-si,c));
 float coverage=clamp((r.x-local.x)/px+.5,0.,1.)*clamp(2.*r.x/px,0.,1.)
               *clamp((r.y-local.y)/px+.5,0.,1.);
 if(coverage>steelAlpha){steelAlpha=coverage;steelDepth=d;}
}
void crane(vec3 a,float k){
 float d=(a.z-ro.z)/rd.z;
 vec2 q=(ro.xy+rd.xy*d-a.xy)/k;
 float px=1.14*d/(k*iResolution.y);
 if(q.x<-1.25||q.x>2.73||q.y>5.35||q.y<-.1)return;
 for(int i=0;i<18;i++){
  float j=float(i);
  hull(a+vec3(0,.114+j*.22,-.083)*k,vec3(.011,.139,.012)*k,4.,.56*sign(mod(j,2.)-.5));
 }
 hull(a+vec3(.089,2.,-.079)*k,vec3(.011,2.,.015)*k,4.,0.);
 hull(a+vec3(-.089,2.,-.079)*k,vec3(.011,2.,.015)*k,4.,0.);
 hull(a+vec3(0,4.4,0)*k,vec3(.031,.53,.038)*k,4.,0.);
 member(q-vec2(.797,4.854),vec2(.009,.87),1.4778,px,d);
 member(q-vec2(-.49,4.401),vec2(.009,.722),2.3988,px,d);
 hull(a+vec3(0,2,0)*k,vec3(.067,2.,.073)*k,4.,0.);
 hull(a+vec3(0,4.07,0)*k,vec3(.22,.19,.143)*k,2.,0.);
 hull(a+vec3(.76,4.36,0)*k,vec3(1.93,.033,.064)*k,3.,.336);
 hull(a+vec3(.76,4.48,0)*k,vec3(1.93,.015,.041)*k,4.,.336);
 hull(a+vec3(-.78,3.89,0)*k,vec3(.214,.136,.14)*k,3.,0.);
 member(q-vec2(2.43,3.76),vec2(.009,1.16),0.,px,d);
 hull(a+vec3(2.43,2.59,0)*k,vec3(.055,.064,.07)*k,4.,0.);
 for(int i=0;i<16;i++){
  float j=float(i)*.23;
  member(q-vec2(j-.95,3.83+j*.349),vec2(.016,.134),.99,px,d);
 }
}
float stroke(float x,float w){return 1.-smoothstep(w,w+.0015,abs(x));}
// Sun direction expressed per unit height for projecting box silhouettes.
const vec3 lightDir=vec3(-.58,1.,.53);
float yardShadow(vec2 q,vec2 radius,float height){
 vec2 enter=-q/lightDir.xz;
 vec2 span=radius/abs(lightDir.xz);
 vec2 lo=enter-span,hi=enter+span;
 float depth=min(height,min(hi.x,hi.y))-max(0.,max(lo.x,lo.y));
 float blur=.038+.092*height;
 return smoothstep(-blur,blur,depth);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 float cam=sin(.32*(iTime-4.));
 vec3 fw,truck=vec3(-6.83,0.,7.7-6.8*smoothstep(5.,26.,filmTime));
 if(shotIndex==0){ro=vec3(-9.17+.77*uShot,.86,-.63+1.53*uShot);fw=vec3(.53,.22,1);}
 else if(shotIndex==1){ro=vec3(-7.7+.56*uShot,.33,2.36);fw=truck+vec3(0,.41,0)-ro;}
 else if(shotIndex==2){ro=vec3(-7.79-.67*uShot,.49,.84);fw=vec3(.73-.21*uShot,.29+.28*uShot,1);}
 else {ro=vec3(-7.93-.92*uShot,.67+1.33*uShot,-.57-1.5*uShot);fw=vec3(.55-.15*uShot,.17,1);}
 fw=normalize(fw);
 
 vec3 side=normalize(cross(vec3(0,1,0),fw));
 rd=normalize(1.119*fw+side*uv.x+cross(fw,side)*uv.y);
 vec2 skyuv=rd.xy*2.+vec2(iTime*.009,0.);
 float fog=fb(skyuv*vec2(2.,5.)+.11*iSeed);
 vec3 air=vec3(1.,.925,.808);
 vec3 sky=mix(air,vec3(.205,.437,.527),smoothstep(.0,.7,rd.y)*(.55+fog));
 sky+=vec3(.28,.245,.21)*smoothstep(.45,.76,fog);
 if(rd.y<0.){t=-ro.y/rd.y;id=1.;normal=vec3(0,1,0);}
 vessel();
 // Winch gantries and the exposed forecastle.
 for(int i=0;i<23;i++){
  float j=float(i);
  float z=10.46+j*.65;
  float edge=max(-4.34,max(8.72-.81*z,6.39-.4*z));
  edge=min(-.21,edge);
  float y=7.13-.126*edge-.022*z;
  float k=h(vec2(j,53.));
  hull(vec3(edge,y+.125,z),vec3(.084,.24+.16*k,.032),4.,-.065);
  hull(vec3(edge,y+.217,z),vec3(.032,.022,.363),3.,-.065);
  if(k>.43)hull(vec3(edge+.37,y+.09,z),vec3(.314,.146+.34*k,.197),3.,0.);
  if(k>.78)hull(vec3(edge+.27,y+.61,z),vec3(.023,.73+.44*k,.023),4.,.12);
 }
 // Pilot house and guard rails on the highest plates.
 for(int i=0;i<11;i++){
  float j=float(i);
  vec3 a=vec3(-.12*j,7.01+.014*j,8.06+.391*j);
  hull(a,vec3(.018,.235,.019),4.,.17);
  hull(a+vec3(.0,.187,0.),vec3(.018,.016,.23),3.,0.);
 }
 hull(vec3(-1.16,7.61,9.61),vec3(.418,.952,.71),2.,.149);
 hull(vec3(-1.28,8.53,9.61),vec3(.592,.098,.752),4.,.149);
 hull(vec3(-1.28,8.663,9.61),vec3(.627,.036,.815),2.,.149);
 hull(vec3(-1.3,8.97,9.61),vec3(.029,.53,.037),4.,.148);
 for(int i=0;i<14;i++){
  float j=float(i);
  float z=13.6+j*1.67;
  float x=-3.49+.035*j;
  hull(vec3(x,1.45,z),vec3(.16,1.45,.166),4.,0.);
  hull(vec3(x-.52,1.59,z),vec3(.073,1.65,.077),3.,-.383);
  hull(vec3(x-.11,2.28,z),vec3(.31,.16,.39),4.,0.);
  float k=h(vec2(j,15.));
  hull(vec3(-4.42,6.67-.03*j,z+4.),vec3(.218,.18+.24*k,.68),3.,0.);
  hull(vec3(-4.63,5.41,z+4.),vec3(.095,1.59,.102),3.,.123);
  hull(vec3(-3.,7.08-.03*j,z),vec3(.016,.58+k*.55,.016),4.,0.);
  hull(vec3(-2.41,6.71,z),vec3(.75,.38+k*.67,.512),2.,0.);
  if(k>.68)hull(vec3(-1.4,7.1,z),vec3(1.21,1.23,.76),3.,0.);
 }
 for(int i=0;i<28;i++){
  float j=float(i);
  float k=h(vec2(j,8.));
  float z=j*1.12+5.;
  float x=-11.3+k*1.25;
  float ht=.19+.47*h(vec2(j,21.));
  hull(vec3(x,ht,z),vec3(.85,ht,.52),2.+floor(k*3.),0.);
  hull(vec3(x,ht*2.,z),vec3(1.12,.037,.566),4.,.05);
  hull(vec3(x+.5,ht*2.,z),vec3(.024,.28+.8*k,.024),4.,0.);
  float stackY=.136+.236*k;
  vec3 rack=vec3(-5.02+.67*k,stackY,z+6.);
  hull(rack,vec3(.35+.22*k,stackY,.491),2.+floor(3.*h(vec2(j,6.))),0.);
  if(k>.37){
   hull(rack+vec3(-.123,stackY+.162,0),vec3(.276,.162,.38),2.+floor(k*2.),0.);
   hull(rack+vec3(-.19,stackY+.315,0),vec3(.526,.024,.42),4.,-.087);
  }
  float stack=.22+.45*k;
  vec3 b=vec3(4.31*k-1.56,0.,5.81+j*.81);
  hull(b+vec3(.0,stack,0),vec3(.63,stack,.404),2.+floor(k*3.),0.);
  hull(b+vec3(0,2.*stack,0),vec3(.728,.029,.46),4.,k*.125);
  hull(b+vec3(.43,2.*stack,0),vec3(.018,.36+.52*k,.018),4.,.07);
  if(k>.59)hull(b+vec3(-.11,2.*stack+.18,0),vec3(.356,.18,.32),3.,0.);
  
  hull(vec3(-2.9+5.*k,1.14,z+4.),vec3(.084,1.21,.071),4.,.07);
  hull(vec3(-2.9+5.*k,2.08,z+4.),vec3(.331,.129,.147),3.,0.);
 }
 // Hooded workshop and foreground junk
 for(int i=0;i<11;i++){
  float j=float(i);
  float r=h(vec2(j,35.));
  vec3 base=vec3(-4.26+r*.771,0.,4.01+.604*j);
  hull(base+vec3(0,.23,0),vec3(.31,.23,.24),2.+floor(r*3.),0.);
  hull(base+vec3(0,.47,0),vec3(.35,.017,.25),4.,0.);
  if(r>.47)hull(base+vec3(.051,.612,0),vec3(.18,.13,.19),2.,0.);
 }
 // Cross yard foreground awning
 vec3 stall=vec3(-3.41,0,3.81);
 hull(stall+vec3(0,.745,0),vec3(.71,.022,.462),4.,.096);
 hull(stall+vec3(.26,.314,.114),vec3(.36,.32,.277),2.,0.);
 for(int i=0;i<4;i++){
  vec3 pole=stall+vec3(-.58+float(i)*.374,0,-.392);
  hull(pole+vec3(0,.401,0),vec3(.014,.41,.013),4.,0.);
  hull(pole+vec3(0,.144,0),vec3(.072,.141,.067),3.,0.);
 }
 for(int i=0;i<5;i++){
  float j=float(i);
  vec3 a=vec3(-8.29+j*.917,0,7.9+h(vec2(j,4.))*4.6);
  hull(a+vec3(0,.132,0),vec3(.027,.049,.024),4.,-.039);
  hull(a+vec3(0,.196,0),vec3(.019,.019,.02),4.,0.);
  hull(a+vec3(0,.213,0),vec3(.024,.009,.026),2.,0.);
  hull(a+vec3(0,.154,0),vec3(.029,.025,.026),3.,0.);
  hull(a+vec3(.034,.133,0),vec3(.009,.041,.013),4.,.17);
  hull(a+vec3(-.034,.133,0),vec3(.009,.041,.013),4.,-.18);
  hull(a+vec3(-.016,.05,0),vec3(.011,.052,.012),4.,-.086);
  hull(a+vec3(.016,.05,0),vec3(.011,.052,.012),4.,.102);
 }
 crane(vec3(-9.17,0,13.6),1.11);
 crane(vec3(-9.96,0,24.6),1.32);
 crane(vec3(.86,0,6.45),.81);
 for(int i=0;i<5;i++){
  float j=float(i);
  vec3 a=vec3(-9.23,0,3.27+j*4.);
  hull(a+vec3(0,1.36,0),vec3(.033,1.36,.033),4.,0.);
  hull(a+vec3(0,2.52,0),vec3(.23,.041,.045),4.,0.);
  hull(a+vec3(.17,2.44,0),vec3(.053,.037,.061),5.,0.);
 }
 
 hull(truck+vec3(.0,.156,0),vec3(.22,.09,.44),3.,0.);
 hull(truck+vec3(.0,.281,-.212),vec3(.198,.088,.161),2.,0.);
 hull(truck+vec3(.0,.295,-.372),vec3(.171,.039,.008),4.,0.);
 hull(truck+vec3(0,.096,-.452),vec3(.222,.018,.016),4.,0.);
 hull(truck+vec3(0,.161,-.442),vec3(.097,.038,.008),4.,0.);
 hull(truck+vec3(0,.371,-.217),vec3(.208,.012,.175),2.,0.);
 for(int j=0;j<2;j++){
  float s=float(j)*2.-1.;
  hull(truck+vec3(.156*s,.147,-.443),vec3(.04,.021,.013),5.,0.);
  hull(truck+vec3(.199*s,.295,-.217),vec3(.005,.042,.121),4.,0.);
  hull(truck+vec3(.223*s,.293,-.32),vec3(.031,.021,.018),4.,0.);
  // Axles with circular tyre cross sections and inset hubs.
  vec3 o=ro-truck-vec3(0,.075,s*.276);
  float b=dot(o.yz,rd.yz),aa=dot(rd.yz,rd.yz);
  float disc=b*b-aa*(dot(o.yz,o.yz)-.077*.077);
  if(disc>0.){
   float cap=(-.245-o.x)/rd.x;
   float hit=max(cap,(-b-sqrt(disc))/aa);
   vec3 local=o+hit*rd;
   if(hit>0.&&hit<t&&local.x<.245&&hit<(-b+sqrt(disc))/aa){
    t=hit;id=7.;pos=local;size=vec3(.245,.077,.077);
    normal=hit==cap?vec3(-1,0,0):normalize(vec3(0.,local.yz));
   }
  }
 }
 for(int i=0;i<4;i++){
  float j=float(i);
  vec3 a=vec3(-4.006+.62*j,1.27+.31*j,4.06+j*3.64);
  hull(a-vec3(0,.48,0),vec3(.009,.63,.011),4.,0.);
  for(int k=0;k<8;k++){
   float u=float(k)/8.;
   float ripple=sin(9.*u-iTime*4.+j*3.14);
   hull(a+vec3(u*.41,.045+.037*u*ripple,.055*u*ripple),vec3(.031,.093-.052*u,.013),6.,0.);
  }
 }
 vec3 col=sky;
 float dust=fb(vec2(rd.x*6.-iTime*.18,rd.y*23.));
 if(id>0.&&t<75.){
  vec3 p=ro+rd*t;
  vec2 st=abs(normal.x)>.48?p.zy:p.xy;
  // Develop the port shell onto a continuous surface through the bow.
  if(id==10.)st.x=p.x-.82*max(0.,p.z+.53*p.y-11.2);
  if(normal.y>.93)st=p.xz;
  float seed=fract(iSeed*.17);
  float wear=fb(st*2.54+seed);
  float grime=fb(st*vec2(22.,1.53));
  float pitch=mix(n(st*vec2(43.,64.)),.5,smoothstep(.45,1.2,t*54./iResolution.y));
  float sun=max(.0,dot(normal,normalize(lightDir)));
  vec3 paint=id==2.?vec3(.668,.675,.584):id==3.?vec3(.65,.244,.079):vec3(.138,.152,.147);
  float rust=smoothstep(.47,.68,.59*wear+.12*pitch+.32*grime);
  paint=mix(paint,vec3(.278,.122,.066),rust*.68);
  if(id==10.){
   float v=p.y+.126*p.x+.022*p.z;
   // Stagger butt joints by strake. Corrosion follows weld toes and runoff.
   float row=(v-3.54)*1.61;
   float along=st.x*.59+h(vec2(floor(row),8.));
   vec2 tile=vec2(along,row);
   float plate=h(floor(tile));
   vec2 edge=abs(fract(tile+.5)-.5)*vec2(1.695,.621);
   float dist=min(edge.x,edge.y);
   float px=max(.003,t/iResolution.y);
   float seam=1.-smoothstep(.002,.005+px,dist);
   float bead=exp(-abs(dist-.012)*95.);
   float run=fb(st*vec2(26.,.71)+.045*wear);
   float drip=smoothstep(.47,.74,run+.11*grime);
   float water=abs(v-3.49+.052*(wear-.5));
   float salt=exp(-water*4.7);
   float oxide=smoothstep(.49,.68,.43*wear+.17*pitch+.25*grime+
      .18*drip+.11*salt+.15*exp(-dist*19.)+.06*plate);
   paint=mix(vec3(.445,.107,.049),vec3(.82,.311,.132),.66*wear+.34*plate);
   if(v<3.5)paint=vec3(.159,.201,.207)*(.81+.38*wear);
   if(v>6.65||abs(v-3.61)<.055)paint=vec3(.77,.705,.564);
   paint=mix(paint,mix(vec3(.163,.072,.037),vec3(.55,.219,.061),grime),oxide);
   paint*=1.-.28*drip-.16*salt;
   paint*=.78+.24*grime+.19*pitch;
   paint*=1.-.46*seam+.19*bead*(1.-oxide);
   paint*=1.-.62*exp(-abs(v-6.69)*7.);
   if(normal.y<-.74)paint*=.29;
   // Recessed scuppers and rust deposited directly below each drain.
   float drain=abs(fract(st.x*.48+.17)-.5)*2.08;
   float opening=length(vec2(max(0.,drain-.061),v-6.39));
   paint*=.09+.91*smoothstep(.041,.044+px,opening);
   paint*=1.-.49*exp(-drain*9.-abs(v-6.34)*1.5)*drip;
   if(v>4.72&&v<5.32&&p.z<10.7){
    vec2 hole=vec2(abs(p.x)-1.51,v-5.002);
    paint*=.15+.85*smoothstep(.164,.196,length(hole));
    paint+=vec3(.26,.16,.084)*stroke(length(hole)-.213,.021);
   }

  }else if(id!=1.){
   if(max(size.x,size.z)>.29&&size.y>.13&&abs(normal.y)<.3&&p.y<1.7){
   float rib=fract(st.x*18.);
   paint*=.67+.33*smoothstep(.04,.36,rib);
   paint*=1.-.29*exp(-abs(rib-.26)*24.);
   }
   // Steel edge abrasion on exposed corners.
   vec3 gap=size-abs(pos);
   float corner=min(max(gap.x,gap.y),min(max(gap.x,gap.z),max(gap.y,gap.z)));
   paint+=vec3(.13,.124,.112)*exp(-max(corner,0.)*142.)*smoothstep(.29,.74,wear);
   if(id==2.&&size.y>.9&&pos.y>.36&&pos.y<.75){
    float pane=abs(fract(st.x*3.9)-.5);
    paint=mix(paint,vec3(.069,.133,.152)+.072*grime,1.-smoothstep(.386,.46,pane));
   }
   paint*=.31+.69*smoothstep(.0,.087+.127*grime,p.y);
   paint*=.69+.32*wear+.16*pitch;
   if(p.y<.14&&p.y>.069&&id==3.&&size.x>.265){
    paint=mix(vec3(.079,.073,.048),vec3(.864,.541,.137),step(.52,fract(14.*(st.x+p.y))))*(.41+.71*wear);
   }
   if(id==4.&&p.y>1.941&&p.y<2.189&&size.x>.03)paint=mix(paint,gold,.91*step(.53,fract(8.*(st.x+p.y))));
  }
  // Test the same plate planes from each receiver toward the sun.
  float shade=0.;
  if(id!=10.&&p.y<7.5){
   vec3 eye=ro,ray=rd;
   ro=p;rd=lightDir;
   clipShip();
   shade=smoothstep(-.32,.32,farD-nearD);
   ro=eye;rd=ray;
  }
  vec3 indirect=mix(vec3(.307,.244,.186),vec3(.41,.507,.59),.5+.5*normal.y);
  indirect*=1.-.33*shade;
  if(id==10.)indirect*=.56+.52*smoothstep(1.62,4.2,p.y);
  col=paint*(indirect+(1.-shade)*sun*vec3(.98,.825,.623));
  if(id==7.)col=mix(vec3(.031,.029,.028),vec3(.24,.215,.187),1.-smoothstep(.026,.039,length(pos.yz)));
  if(id==5.)col=(.04+2.*smoothstep(8.,8.4,filmTime))*vec3(1.63,1.18,.63);
  if(id==6.)col=vec3(.761,.091,.018)*(.95+sin(34.*p.x-iTime*4.)*.26);
  if(id==1.){
   vec2 g=p.xz;
   float flats=fb(g*1.84);
   float track=abs(abs(g.x+7.14-.041*g.y)-.327);
   vec2 slab=g*vec2(.52,.36)+.006*(flats-.5);
   vec2 joint=abs(fract(slab+.5)-.5);
   float crack=1.-smoothstep(.001,.003+.46*t/iResolution.y,min(joint.x,joint.y));
   col=air*(.55+.337*flats-.17*exp(-track*18.)+.095*h(floor(slab))+.083*pitch);
   col*=1.-.34*crack*(1.-smoothstep(5.,12.,t));
   if(revised()){
 vec3 m=grains(g*.46,t/iResolution.y);
 vec3 fines=grains(g*1.67,t*1.6/iResolution.y);
 float loss=smoothstep(.23,.66,m.g+.19*fines.b)*smoothstep(.31,.62,flats);
 col*=max(.34,1.+.42*(m.r-.45)+.42*(fines.b-.5)-.51*loss-.25*m.g);
 col+=vec3(.073,.058,.042)*smoothstep(.55,.71,fines.r);
 }
float tracks=abs(abs(g.x+7.87+.042*g.y)-.31);
   float tire=exp(-track*28.)+.67*exp(-tracks*29.);
   float tread=sin(g.y*96.+9.*sin(g.x*43.));
   float grit=fb(g*vec2(5.,1.48));
   float gritEdge=smoothstep(.81,1.93,abs(g.x+7.21)+.39*grit);
   col*=1.-tire*(.06+.11*grit+.071*tread);
   col*=1.-.35*gritEdge*grit-.33*smoothstep(.68,.83,grit);
   col*=1.-.32*exp(-abs(g.x+4.57)*2.2);
   col*=1.-.35*exp(-abs(g.x+9.09)*2.1);
   float occlusion=1.;
   // Each point can receive a shadow from the nearest row and the next two.
   for(int i=-1;i<=2;i++){
    float j=floor((g.y-4.01)/.604)+float(i);
    if(j>=0.&&j<11.){
     float r=h(vec2(j,35.));
     vec2 q=g-vec2(-4.26+r*.771,4.01+.604*j);
     shade=max(shade,yardShadow(q,vec2(.35,.25),.49));
     occlusion=min(occlusion,smoothstep(.0,.24,length(max(abs(q)-vec2(.31,.24),0.))));
    }
    j=floor((g.y-5.81)/.81)+float(i);
    if(j>=0.&&j<28.){
     float k=h(vec2(j,8.));
     vec2 q=g-vec2(4.31*k-1.56,5.81+j*.81);
     shade=max(shade,yardShadow(q,vec2(.68,.44),.48+.9*k));
     occlusion=min(occlusion,smoothstep(.0,.32,length(max(abs(q)-vec2(.63,.404),0.))));
    }
   }
   shade=max(shade,yardShadow(g-truck.xz,vec2(.23,.44),.31));
   shade=max(shade,yardShadow(g-stall.xz+.745*lightDir.xz,vec2(.71,.462),.045));
   shade=max(shade,smoothstep(8.98,9.23,-g.x));
   col*=mix(vec3(1.),vec3(.246,.32,.418),shade);
   col*=.34+.66*occlusion;
   vec2 footprint=abs(g-truck.xz);
   col*=1.-.82*exp(-length(max(footprint-vec2(.19,.35),0.))*12.);
   col*=1.-.84*exp(-length(footprint-vec2(.21,.276))*23.);
   for(int i=0;i<5;i++){
    float j=float(i);
    vec2 s=g-vec2(-8.29+j*.917,7.9+h(vec2(j,4.))*4.6);
    col*=1.-.79*exp(-length(s)*24.);
    col*=1.-.61*exp(-length(vec2(s.x+1.094*s.y,s.y*.36))*18.)*(1.-smoothstep(.03,.12,s.y));
   }
  }
  float haze=1.-exp(-t*.011*(.52+dust)*(.69+.53*exp(-.39*p.y)));
  col=mix(col,air,haze);
 }
 if(steelDepth<t)col=mix(col,mix(vec3(.078,.074,.069),air,1.-exp(-steelDepth*.013)),steelAlpha);
 col=mix(col,air,.49*exp(-abs(rd.y)*16.)*dust*smoothstep(4.,28.,t));
 vec2 a=vec2((rd.x/rd.z),rd.y/rd.z);
 for(int i=0;i<3;i++){
  float j=float(i);
  float v=a.y-.359-.027*j-.37*(a.x-.264)*(a.x-.264)+.026*cam;
  float filterWidth=max(.00035,fwidth(v));
  float width=.0014+.001*j;
  float coverage=clamp(.5+(width-abs(v))/filterWidth,0.,1.);
  col=mix(col,vec3(.102,.101,.088),coverage*min(1.,2.*width/filterWidth));
 }
 col*=1.07-.14*dot(uv,uv);
 if(iDebug==1)col=vec3(t*.035);
 if(iDebug==2)col=id==10.?gold:id==1.?air:vec3(id*.17);
 color=vec4(col,1.);
}
