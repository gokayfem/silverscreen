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

float hashF(vec2 p){
 vec3 a=fract(p.xyx*vec3(.1031,.0973,.1099));
 a+=dot(a,a.yzx+31.19);
 return fract((a.x+a.y)*a.z);
}
float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hashF(i),hashF(i+vec2(1,0)),u.x),mix(hashF(i+vec2(0,1)),hashF(i+1.),u.x),u.y);
}
mat2 R=mat2(.8,.6,-.6,.8);
float fb(vec2 p){
 float s=0.,a=.51;
 for(int i=0;i<6;i++){s+=a*n(p);p=R*p*2.11+14.75;a*=.5;}
 return s;
}
float sat(float x){return clamp(x,0.,1.);}
float cloudNoise(vec3 p){
 vec2 q=p.xz+floor(p.y)*vec2(17.,41.);
 float f=fract(p.y);
 return mix(n(q),n(q+vec2(17.,41.)),f*f*(3.-2.*f));
}
float billow(vec3 p){
 float a=.514,v=0.;
 for(int k=0;k<5;k++){
  v+=a*cloudNoise(p);
  p.xz=R*p.xz;
  p=p*2.19+11.3;
  a*=.498;
 }
 return v;
}
#define fallSeed iSeed
const vec3 sun=vec3(.901,.426,-.055);
const vec3 A=vec3(-1.88,4.77,7.31);
const vec3 B=vec3(3.38,4.14,10.37);
float shelf(vec3 p,vec3 lip,float width){
 vec3 q=p-lip;
 float bank=smoothstep(.44,1.49,abs(q.x));
 float cliff=max(-q.z,abs(q.x)-width+.19*sin(2.1*q.y+.7*q.z));
 float rim=bank*(.19*sin(q.x*5.7+q.z)+.124*sin(q.x*11.3)+.33*bank);
 return max(q.y+rim,max(cliff,q.z-3.1));
}
// Fluted limestone walls with a weathered canopy.
float karst(vec3 p,int lod){
 float wall=min(shelf(p,A,2.36),shelf(p,B,1.86));
 vec2 u=p.xz;
 vec2 tile=round(u/3.36);
 vec2 local=u-tile*3.36;
 float h=4.84+3.82*hashF(tile+2.);
 vec2 v=local+.433*(vec2(hashF(tile),hashF(tile+6.))-.5);
 float radius=1.26+.222*hashF(tile+5.)-.072*p.y;
 float rock=length(v)-radius+1.37*pow(max(0.,p.y/h),8.);
 rock=max(rock,11.53-u.y);
 rock=min(rock,length((u-vec2(-4.13-.10*p.y,7.26))*vec2(1.06,1.))-.69+.58*pow(max(0.,p.y/5.62),11.));
 rock=min(rock,length((u-vec2(5.97-.18*p.y,8.06))*vec2(1.05,1.)) -1.03+.94*pow(max(0.,p.y/4.75),10.));
 rock=min(rock,length(u-vec2(6.18,7.91))-.83+.75*pow(max(0.,p.y/5.73),8.));
 rock=min(rock,length(u-vec2(-3.7,7.67))-.67+.6*pow(max(0.,p.y/5.03),10.));
 rock=min(rock,length(u-vec2(.44,8.58))-1.05+.93*pow(max(0.,p.y/4.97),7.));
 rock=min(rock,length(u-vec2(-2.63,2.61))-1.43+1.25*pow(max(0.,p.y/4.14),6.));
 rock=min(rock,length(u-vec2(3.34,3.66))-1.13+.89*pow(max(0.,p.y/3.15),6.));
 float river=min(length((p-A)*vec3(.95,1.,.33))-.56,length((p-B)*vec3(1.,1.,.3))-.41);
 float erode=smoothstep(-.06,.54,river);
 float d=min(wall,rock);
 if(d>.53)return min(1.24,d-.344);
 vec2 q=u*1.98+.18*vec2(sin(p.y*2.31),cos(p.y*2.16));
 float rough=.263*(n(q)-.54)+.116*(n(3.17*q)-.5);
 float amp=.111;
 vec3 b=p*8.+fract(fallSeed*.327)*3.1;
 for(int j=0;j<6;j++){
  if(j>=lod)break;
  rough+=amp*(cloudNoise(b)-.52);
  b.xz=R*b.xz;
  b=b*2.08+13.41;
  amp*=.588;
 }
 float canopy=0.;
 if(p.z<5.54){
  vec3 grove=p*vec3(5.3,6.37,5.3);
  grove.xy=R*grove.xy;
  grove.xz=R*grove.xz;
  grove+=rough*vec3(.92,-.62,.91);
  vec3 tile3=round(grove);
  vec2 key=tile3.xy+tile3.z*vec2(9.,17.);
  vec3 seed=vec3(hashF(key),hashF(key+3.),hashF(key+8.));
  vec3 cell=grove-tile3+.11*(seed-.5);
  // Taper each crown to zero slope before the neighboring cell.
  float crown=1.-smoothstep(.006,.136+.06*seed.y,dot(cell,cell));
  canopy=.041*crown*(1.-smoothstep(4.1,5.54,p.z));
 }
 return d+(rough*erode-canopy)*mix(.68,1.,smoothstep(4.,6.,p.z));
}
vec3 atmosphere(float dist,vec3 c,float glow){
 float fog=1.-exp(-.025*dist-.139*max(0.,dist-10.));
 return mix(c,vec3(.476,.664,.707)+vec3(.602,.337,.133)*glow,fog);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime+fract(fallSeed*.1731)*22.;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.52+1.41*travel,4.91-.69*travel,-.71+1.17*travel);
  bearing=vec2(.27-.17*travel,-.28+.18*travel);
 }
 else if(shotIndex==1){
  ro=vec3(1.2+.88*travel,4.76-.88*travel,.9+.79*travel);
  bearing=vec2(.37-.14*travel,-.11-.09*travel);
 }
 else if(shotIndex==2){
  ro=vec3(-.38-.94*travel,4.61-1.58*travel,1.11+.81*travel);
  bearing=vec2(-.33+.22*travel,-.08-.17*travel);
 }
 else {
  ro=vec3(-1.18+2.28*travel,3.38+2.01*travel,.72-1.26*travel);
  bearing=vec2(.23-.36*travel,-.08-.18*travel);
 }
 vec3 rd=normalize(vec3(uv+bearing,1.25));
 float glow=pow(sat(dot(rd,normalize(vec3(.76,.29,1.)))),5.);
 vec3 c=mix(vec3(.996,.814,.628),vec3(.193,.436,.599),smoothstep(-.021,.31,rd.y));
 c+=glow*vec3(.62,.32,.07)+vec3(.39,.331,.281)*smoothstep(.35,.78,fb(rd.xy*vec2(4.,11.)+vec2(.014*t,2.4)));
 float dist=.31,id=0.;
 for(int i=0;i<184;i++){
  vec3 p=ro+rd*dist;
  if(p.y>9.81||dist>35.||p.y<.21)break;
  float d=karst(p,3);
  if(d<.00058*dist){
   for(int j=0;j<3;j++){dist+=.36*karst(p,4);p=ro+rd*dist;}
   float footprint=.8*dist/iResolution.y;
   vec2 e=vec2(max(.0021+.00088*dist,.64*footprint),0.);
   vec3 N=normalize(vec3(karst(p+e.xyy,5)-karst(p-e.xyy,5),karst(p+e.yxy,5)-karst(p-e.yxy,5),karst(p+e.yyx,5)-karst(p-e.yyx,5)));
   float shadow=1.,occ=0.,s=.017;
   for(int j=0;j<19;j++){
    float diff=karst(p+s*sun,2);
    shadow=min(shadow,smoothstep(-.125,.125,(diff+.011)/s));
    occ=max(occ,-diff/s);
    s*=1.41;
   }
   vec2 branch=vec2(p.x*19.+p.z*8.,p.y*16.+p.z*11.);
   float tex=.5+.57*(n(branch)-.5)+.28*(n(R*branch*2.1)-.5);
   float moss=smoothstep(.09,.49,N.y+.94*(tex-.41)+.12*sin(6.*p.x)+.26*(1.-smoothstep(4.,7.,p.z)));
   float grove=n(p.xz*4.4+vec2(fallSeed*.184,p.y));
   vec2 twig=vec2(p.x+.37*p.z,p.y-.46*p.z);
   float leaf=n(R*twig*vec2(96.,159.)+tex*1.35);
   float tips=mix(smoothstep(.37,.85,leaf+.32*(tex-.5)),.31,smoothstep(.004,.015,footprint));
   vec3 leaves=mix(vec3(.042,.164,.068),vec3(.283,.415,.092),grove);
   leaves*=.79+.31*tips;
   leaves+=vec3(.093,.111,.026)*tips*shadow*sat(.48+N.y);
   if(revised()){
 vec3 m=weatherRock(N,p,1.74,footprint,.64);
 leaves*=max(.28,1.02+.83*(m.r-.5)-.58*m.g+.52*(m.b-.5));
 leaves=mix(leaves,leaves*vec3(1.18,.92,1.33),.73);
 }
vec3 base=mix(vec3(.283,.239,.19),leaves,moss)*(.43+1.11*tex);
   vec3 ambient=vec3(.293,.416,.503)*(.54+.31*N.y-.21*N.z)*(1.-.65*sat(occ));
   float dappling=mix(1.,.58+.49*smoothstep(.28,.66,grove+.42*(tex-.5)),moss);
   c=base*(ambient+vec3(1.61,1.24,.73)*shadow*dappling*sat(.11*moss+.89*dot(N,sun)));
   if(revised()&&dist<22.){
 // Use overlapping, staggered patches in world space instead of clipping cards at ray steps.
 vec2 xy=vec2(p.x+.34*p.z,p.y-.59*p.z);
 for(int layer=0;layer<3;layer++){
  vec2 planar=layer==0?xy:(layer==1?p.xz:vec2(.81*p.x-.59*p.z,.78*p.y+.36*p.z));
  vec2 grid=planar*(4.81+float(layer)*1.87)+float(layer)*vec2(.38,.63);
  vec2 key=floor(grid);
  float seed=siteHash(key+31.);
  vec2 uvCrowns=fract(grid);
  float edge=smoothstep(.0,.21,min(min(uvCrowns.x,1.-uvCrowns.x),min(uvCrowns.y,1.-uvCrowns.y)));
  uvCrowns.y=.23+.77*uvCrowns.y;
  vec4 crownTile=stand(deciduous,uvCrowns,floor(8.*seed),footprint*(4.+float(layer)*2.));
  float cover=smoothstep(-.22,.27,N.y+tex*.41-.14);
  vec3 canopyLight=vec3(.012,.042,.026)+crownTile.rgb*vec3(.58,.56,.51);
  canopyLight*=ambient*1.42+vec3(1.34,1.19,.71)*shadow*(.22+.78*max(0.,dot(N,sun)));
  c=mix(c,canopyLight,edge*cover*crownTile.a*.79);
 }
}

c=atmosphere(dist,c,glow);
   id=1.;break;
  }
  dist+=max(.00062*dist,.475*d);
 }
 if(id<.5)dist=34.;
 if(revised()&&rd.y>-.56&&rd.y<.24){
 // Set each trunk on the actual limestone surface at a fixed horizontal position.
 for(int j=0;j<9;j++){
  bool nearHill=j>=5;
  float plane=nearHill?2.76-.19*float(j-5):8.71-.31*float(j);
  float dep=(plane-ro.z)/rd.z;
  if(dep>=dist||dep<.1)continue;
  vec3 pos=ro+rd*dep;
  float pitch=nearHill?.137:.167;
  vec2 key=vec2(floor(pos.x/pitch),float(j));
  float f=siteHash(key+97.);
  float x=(key.x+.34+.32*f)*pitch;
  if(!nearHill&&x>4.5)continue;
  if(nearHill&&(x>-.96||x< -3.89))continue;
  if(!nearHill&&(abs(x+1.88*plane/7.31)<.73||abs(x-3.38*plane/10.37)<.53))continue;
  float low=nearHill?2.1:3.45,high=nearHill?4.62:6.1;
  if(karst(vec3(x,low,plane),2)>.0)continue;
  for(int k=0;k<7;k++){
   float level=(low+high)*.5;
   if(karst(vec3(x,level,plane),3)>.0)high=level;else low=level;
  }
  float ht=pitch*(.73+.73*siteHash(key+21.));
  float elev=(pos.y-low+.037)/ht;
  vec4 bough=stand(deciduous,vec2(.5+(pos.x-x)/(.82*pitch),elev),floor(f*8.),dep/(ht*iResolution.y));
  float rim=clamp(.28+(pos.x-x)/ht+.57*elev,0.,1.);
  vec3 lit=vec3(.014,.037,.026)+bough.rgb*vec3(.54,.55,.49)*(.45+rim);
  lit+=vec3(.22,.15,.046)*rim*rim*(.17+1.83*bough.g);
  c=mix(c,atmosphere(dep,lit,glow),bough.a);
 }
}

// Falling sheets follow a ballistic arc. Texture advection uses time of flight.
 for(int i=0;i<2;i++){
  vec3 lip=i==0?A:B;
  float width=i==0?.505:.358;
  float s=(lip.z-ro.z)/rd.z;
  for(int j=0;j<4;j++){
   float drop=max(0.,lip.y-ro.y-s*rd.y);
   s=(lip.z-.031-.36*sqrt(drop)-ro.z)/rd.z;
  }
  vec3 p=ro+s*rd-lip;
  if(p.y>.009||p.y< -4.1||s>dist+.022||abs(p.x)>width+.29*max(0.,-p.y)+.12)continue;
  float drop=max(0.,-p.y),age=sqrt(drop);
  float surge=exp(-.4*pow(abs(filmTime-14.7-2.6*age+float(i)*6.),2.));
  width*=1.+.31*surge;
  float phase=age-.36*t+float(i)*7.13;
  float x=p.x-(.051+.064*surge)*drop;
  float gust=n(vec2(x*4.2,phase*3.7));
  x+=(gust-.5)*(.024+.098*drop);
  float f=fb(vec2(x*23.+fract(fallSeed*.171)*3.,phase*7.4));
  x+=(f-.5)*(.041+.079*drop);
  float channel=x+float(i)*4.17;
  float split=n(vec2(channel*12.,3.7))*.52+n(vec2(channel*44.,4.))*.48;
  split*=1.-.57*exp(-abs(x-(i==0?.238:-.131))*27.);
  float foam=fb(vec2(x*54.,phase*12.6));
  float pulse=n(vec2(x*8.1,phase*4.9+18.));
  float edge=width-abs(x)+.027*drop+(foam-.5)*(.102+.096*drop)+(pulse-.5)*(.047+.092*drop);
  float alpha=smoothstep(.16,.56,split+.054*drop+.31*(foam-.5))*smoothstep(-.016,.055,edge);
  vec3 water=mix(vec3(.376,.631,.693),vec3(1.16,1.094,.968),smoothstep(.17,.76,.47*f+.53*foam));
  float veils=fb(vec2(p.x*39.+.68*f,phase*5.21));
  // A slower, recessed sheet shows through breaks in the outer curtain.
  float inner=n(vec2(31.*p.x+gust,phase*6.+.19*t));
  float under=smoothstep(.18,.82,inner)*(1.-smoothstep(.63*width,width,abs(p.x)));
  float spray=smoothstep(.25,.79,veils+.31*(pulse-.5))*smoothstep(.06,1.94,drop);
  float fringe=1.-smoothstep(width-.05,width+.22*drop+.05,abs(p.x-.055*drop));
  float backlit=smoothstep(-width,width,x);
  water*=.64+.34*split+.31*x+.13*spray;
  water=mix(water,vec3(.24,.48,.53)+.26*inner,(1.-alpha)*under);
  alpha+=.72*under*(1.-alpha);
  float haze=fringe*spray*(.47+.5*backlit);
  water=mix(water,vec3(1.17,1.05,.87),haze*backlit);
  alpha+=haze*(1.-alpha);
  c=mix(c,atmosphere(s,water,glow),alpha);
  if(alpha>.55){dist=s;id=2.;}
 }
 if(rd.y<-.021){
  float start=(ro.y-3.74)/-rd.y;
  float farD=min(dist,14.);
  if(farD>start){
   float ds=(farD-start)/34.;
   for(int k=0;k<34;k++){
    vec3 p=ro+rd*(farD-(float(k)+.5)*ds);
    float plume=exp(-.84*min(length(p.xz-A.xz),length(p.xz-B.xz)));
    float f=billow(p*vec3(1.29,1.86,1.29)+vec3(.049*t,-.094*t,fract(fallSeed*.119)*4.));
    float sigma=max(0.,1.00-p.y*.665+f+(1.17+1.7*exp(-.16*pow(abs(filmTime-20.),2.)))*plume);
    // Project the central crag's shadow across the mist along the sun slope.
    float crag=length(vec2((p.z-8.58)*.84,max(0.,p.y-.47*(p.x-.44)-4.38)));
    float shade=(1.-smoothstep(.53,1.57,crag))*(1.-smoothstep(.25,1.45,p.x));
    vec3 mist=mix(vec3(.376,.513,.572),vec3(1.084,.96,.772),smoothstep(.31,.91,f+.23*glow-.21*sigma+.086*plume-.21*shade));
    c=mix(c,mist,1.-exp(-2.31*sigma*ds));
   }
  }
 }
 c+=vec3(.149,.093,.053)*glow*smoothstep(4.,11.,dist);
 c*=1.059-.151*dot(uv,uv);
 c-=.54*max(c-.83,vec3(0.));
 if(iDebug==1)c=vec3(dist*.06);
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
