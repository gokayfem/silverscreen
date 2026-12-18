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
const vec3 sun=vec3(.627,.218,.745);
float channel(vec2 p){
 float x=p.x-.879*sin(p.y*.974)-.397*sin(p.y*2.1)+.227;
 return abs(x)-.582-.154*sin(2.31*p.y);
}
float mud(vec2 p,int lod){
 float r=channel(p);
 float d=.12*smoothstep(-.32,.5,r)-.041;
 vec2 q=p*vec2(2.48,1.29);
 float a=.103;
 for(int j=0;j<8;j++){
  if(j>=lod)break;
  d+=a*(n(q)-.462);
  q=q*2.12+13.21;q=R*q;a*=.514;
 }
 if(revised()){
  float deposit=n(p*vec2(3.3,1.2));
  float fan=abs(n(p*vec2(13.,2.1)+deposit*1.53)-.48);
  d+=.061*smoothstep(-.06,.45,r)*(deposit-.23-1.54*fan);
 }
d+=.286*smoothstep(1.1,3.67,r)*n(p*1.2);
 return d;
}
float boxO(vec3 p,vec3 b){
 vec3 d=abs(p)-b;
 return max(d.x,max(d.y,d.z));
}
const vec3 camp=vec3(1.36,.113,5.94);
float relay(vec3 p){
 p-=camp;
 float hull=boxO(p-vec3(-.1,.2,0.),vec3(.47,.37,.21));
 if(hull>.087)return hull;
 float d=boxO(p-vec3(0.,.055,0.),vec3(.16,.078,.094));
 d=min(d,boxO(p-vec3(0.,.137,0.),vec3(.179,.009,.111)));
 d=min(d,boxO(p-vec3(.076,.159,0.),vec3(.031,.027,.032)));
 d=min(d,boxO(p-vec3(-.112,.155,0.),vec3(.036,.016,.048)));
 d=min(d,boxO(p-vec3(.103,.197,0.),vec3(.003,.06,.004)));
 for(int k=0;k<3;k++){
  vec3 q=p-vec3(-.259-.081*float(k),.021,-.135+.047*sin(float(k)*5.));
  d=min(d,length(q-vec3(0.,.099,0.))-.012);
  d=min(d,boxO(q-vec3(0.,.052,0.),vec3(.013,.039,.009)));
  q.x=abs(q.x)-.008;
  d=min(d,boxO(q-vec3(0.,.002,0.),vec3(.005,.039,.007)));
 }
 d=min(d,boxO(p-vec3(.179,.04,0.),vec3(.065,.054,.074)));
 d=min(d,boxO(p-vec3(-.104,.28,0.),vec3(.007,.22,.007)));
 d=min(d,boxO(p-vec3(-.104,.39,0.),vec3(.067,.004,.005)));
 d=min(d,boxO(p-vec3(-.427,.017,.04),vec3(.067,.051,.069)));
 return d;
}
// Post-inundation housing estate. Each tower is oriented in its own tilted frame.
mat2 turn(float r){return mat2(cos(r),sin(r),-sin(r),cos(r));}
vec3 facade;
float blockID;
float district(vec3 p){
 float best=50.;
 for(int k=0;k<10;k++){
  float j=float(k);
  float side=mod(j,2.)<.5?-1.:1.;
  float seed=hashF(vec2(j,3.11));
  vec3 a=p-vec3(side*(3.42+.79*sin(j*2.61)),0.,4.36+2.09*j);
  float lean=side*(.14+.35*seed);
  float yaw=-side*(.14+seed*.63);
  float height=2.34+3.09*seed;
  if(k==0){lean=-.245;yaw=.19;height=3.4;}
  if(k==1){lean=.145;yaw=-.36;height=2.74;}
  if(k==2){lean=.246;yaw=.98;height=4.23;}
  if(k==3){float slip=smoothstep(14.,19.,filmTime);lean=.34+.53*slip;a.y+=1.36*slip;height=4.77;}
  if(k==5||k==8){lean=-.44;height=3.23;}
  if(k==7)a.x-=2.37;
  if(k==6){a.x+=2.11;height=4.76;lean=-.11;yaw=-.49;}
  a.xy=turn(lean)*a.xy;
  a.xz=turn(yaw)*a.xz;
  a.yz=turn(.17*sin(3.54*j+.42))*a.yz;
  float bound=boxO(a-vec3(0.,height*.5-.4,0.),vec3(1.004,height*.5+.4,.538));
  if(bound>best)continue;
  if(bound>.46){best=min(best,bound-.37);continue;}
  vec3 g=vec3(mod(a.x+.114,.228)-.114,mod(a.y,.185)-.0925,mod(a.z+.115,.23)-.115);
  float damage=a.x*(.48+.86*seed)+a.y-height+.47+seed*.39+(.83-seed)*a.z;
  float storey=floor(a.y/.185);
  float fracture=hashF(vec2(storey,j));
  damage+=.113*(fracture-.5);
  damage=max(damage,.61-length((a.xy-vec2(-.85,height*.45))*vec2(1.6,.81))+.34*a.z);
  if(abs(damage)<.56)damage+=.098*(n(a.xy*11.+a.z+iSeed*.07)-.5);
  float d=max(bound,damage);
  float window=max(abs(g.x)-.078,abs(g.y)-.055);
  d=max(d,-max(window,.353-abs(a.z)));
  d=max(d,-max(max(abs(g.z)-.057,abs(g.y)-.05),.79-abs(a.x)));
  float shear=max(bound,damage-.219-.31*fracture);
  float walls=max(abs(g.x)-.016,damage-.123);
  walls=min(walls,max(abs(g.x)-.022,abs(g.z)-.022));
  float slabs=max(shear,min(abs(abs(g.y)-.0925)-.011,walls));
  d=min(d,slabs);
  float edge=abs(a.z)-.662;
  float deck=max(max(max(edge,abs(a.x)-.973),a.y-height),damage-.096);
  float rail=min(abs(abs(g.y)-.0925)-.011,max(abs(edge)-.009,g.y+.041));
  deck=max(deck,abs(mod(a.x+.27,1.14)-.57)-(.21+.24*seed));
  if(fracture>.78)deck=max(deck,.075);
  d=min(d,max(deck,rail));
  float stair=boxO(a-vec3(-.641,height,0.),vec3(.173,.126,.243));
  d=min(d,stair);
  d=min(d,boxO(a-vec3(-.71,height+.17,.14),vec3(.006,.224,.006)));
  if(d<best){best=d;facade=a;blockID=j;}
 }
 return best*.736;
}
float debris(vec3 p){
 vec3 a=p-vec3(-1.63,.031,3.31);
 a.xz=turn(.744)*a.xz;
 a.xy=turn(.187)*a.xy;
 float d=boxO(a,vec3(.694,.065,.209));
 d=max(d,.76*abs(a.x+.54*a.z)-.46+.49*a.y);
 d=max(d,.69*abs(a.z-.24*a.x)+.61*a.y-.177);
 vec3 chip=a-vec3(.49,.016,-.126);
 chip.xy=turn(-.53)*chip.xy;
 d=min(d,max(boxO(chip,vec3(.217,.076,.118)),dot(chip,vec3(.5,.63,-.52))-.094));
 a=p-vec3(2.14,.054,4.31);
 a.xz=turn(.316)*a.xz;
 a.yz=turn(.215)*a.yz;
 d=min(d,boxO(a,vec3(.271,.039,.58)));
 float rim=boxO(a-vec3(.21,.112,0.),vec3(.029,.143,.55));
 return min(d,max(rim,a.y+.33*a.z-.246));
}
vec2 world(vec3 p){
 float d=district(p),b=relay(p);
 float floorD=p.y>.644?p.y-.53:(p.y-max(0.,mud(p.xz,5)))*.69;
 if(p.y<.63&&p.z<5.59){
  float rubble=debris(p);
  if(rubble<min(floorD,min(d,b)))return vec2(rubble,5.);
 }
 return min(d,b)<floorD?vec2(min(d,b),d<b?1.:2.):vec2(floorD,3.);
}
vec3 haze(float glow){return vec3(.776,.704,.589)+glow*vec3(.511,.328,.173);}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 float t=iTime;
 vec3 ro,aim;
 if(shotIndex==0){ro=vec3(-1.2+1.17*uShot,1.33,-2.+2.6*uShot);aim=vec3(.076-.09*uShot,.072,1);}
 else if(shotIndex==1){ro=vec3(-.43+1.18*uShot,.78-.2*uShot,2.13+1.37*uShot);aim=camp+vec3(0,.29,0)-ro;}
 else if(shotIndex==2){ro=vec3(.53-.86*uShot,.85,2.7);aim=vec3(.32-.15*uShot,.28-.11*uShot,1);}
 else {ro=vec3(-.46-.79*uShot,.69+.78*uShot,1.46-4.*uShot);aim=vec3(.18-.097*uShot,.076,1);}
 float tumble=exp(-abs(filmTime-19.)*1.75);
 vec3 rd=normalize(vec3(uv+1.19*aim.xy/aim.z+.008*tumble*sin(vec2(47.,69.)*filmTime),1.19));
 
 float glow=pow(sat(dot(rd,sun)),14.);
 float cloud=fb(rd.xy*vec2(3.6,11.)+vec2(t*.009,iSeed*.37));
 vec3 c=mix(haze(glow),vec3(.671,.642,.583),smoothstep(-.01,.48,rd.y));
 c+=vec3(.257,.21,.147)*(cloud-.37)+glow*vec3(.61,.383,.176);
 float dist=.02,id=0.;
 for(int i=0;i<186;i++){
  vec3 p=ro+dist*rd;
  if(p.y>5.63||dist>29.)break;
  vec2 d=world(p);
  if(d.x<.00056*dist){
   id=d.y;vec3 local=facade;float tower=blockID;
   float pixel=dist/(1.19*iResolution.y);
   vec2 e=vec2(id==1.?min(.014,max(.84*pixel,.00087*dist)):.00081*dist,0.);
   vec3 N=normalize(vec3(world(p+e.xyy).x-world(p-e.xyy).x,world(p+e.yxy).x-world(p-e.yxy).x,world(p+e.yyx).x-world(p-e.yyx).x)+.00001);
   float shadow=1.,s=.012,occ=0.;
   // Probe both the local joint and the wider recess for missing skylight.
   float radius=.023+.002*dist;
   float nearAO=world(p+N*radius).x/radius;
   float farAO=world(p+N*.174).x/.174;
   occ=.56*sat(1.-1.49*nearAO)+.44*sat(1.-1.49*farAO);
   for(int j=0;j<30;j++){
    vec3 a=p+sun*s+N*(.0018+.00021*dist);
    float diff=world(a).x;
    shadow=min(shadow,smoothstep(-.008,.036,(diff+.0009)/s));
    if(shadow<.002)break;
    s+=clamp(diff,.006,.44);
   }
   vec2 u=p.xz;
   vec2 grain=fract(iSeed*.3134)*11.+vec2(p.x*9.+p.z*19.,p.y*7.31)+.74*sin(p.xy*4.8);
   float tex=fb(grain);
   float patina=fb(4.1*grain+2.7*tex);
   vec3 base=mix(vec3(.265,.159,.082),vec3(.906,.794,.633),smoothstep(.249,.674,tex));
   base*=.49+.51*smoothstep(0.,1.42,p.y);
   base*=.46+1.02*patina;
   base*=.67+.33*smoothstep(.235,.416,patina);
   if(id==5.){
    vec2 plane=p.xz+vec2(.43,.91)*p.y;
    float aggregate=fb(plane*97.);
    float crust=fb(plane*12.+aggregate*.27);
    base=mix(vec3(.184,.116,.068),vec3(.658,.598,.49),smoothstep(.21,.73,crust));
    base*=(.47+.99*aggregate)*(.39+.61*smoothstep(.004,.149,p.y));
    N=normalize(N+.21*vec3(aggregate-.5,crust-.5,patina-.5));
   }
   if(id==1.){
    // Filter rust and joints by the projected width of a pixel.
    float footprint=min(.021,pixel/max(.33,abs(dot(N,rd))));
    vec2 runoff=vec2(local.x+local.z,.044*local.y)*51.;
    float streak=mix(fb(runoff),.5+.52*(n(runoff*.36)-.5),smoothstep(.004,.023,footprint));
    float ox=smoothstep(.53,.755,streak+.21*(tex-.5));
    base=mix(vec3(.723,.666,.559),vec3(.431,.132,.045),ox)*(.27+.71*tex+.27*patina);
    float panel=abs(fract(local.y/.185)-.5);
    base*=.76+.24*smoothstep(.018,.069,.5-panel);
    bool endWall=abs(local.x)>.977;
    vec2 bay=vec2((endWall?local.z/.23:local.x/.228)+.5,local.y/.185);
    float room=hashF(floor(bay)+tower*19.);
    vec2 aperture=abs(fract(bay)-.5);
    base*=.87+.16*room+.19*(patina-.43);
    float joint=min(.5-aperture.x,.5-aperture.y);
    float blur=footprint/.185;
    base*=1.-.26*.032/(.032+blur)*(1.-smoothstep(.002,.032+blur,joint));
    // A bevel catches light at the opening, then the reveals darken gradually.
    float depth=min(.538-abs(local.z),1.004-abs(local.x));
    float recess=smoothstep(.003-footprint,.044+footprint,depth);
    float rim=max((aperture.x-(endWall?.248:.342))*(endWall?.23:.228),
                  aperture.y*.185-(endWall?.05:.055));
    float coverage=1.-smoothstep(-footprint,.004+footprint,rim);
    float lip=1.-smoothstep(.001,.009+footprint,abs(rim-.005));
    base*=1.+.14*lip*(1.-recess)*smoothstep(-.02,.0,depth);
    base*=mix(1.,.43+.09*room,coverage*smoothstep(-.008,.0,depth));
    base*=mix(1.,.126+.29*room,recess);
    float glass=1.-smoothstep(.006,.018+footprint,abs(abs(local.z)-.353));
    if(room>.76)base+=glass*recess*vec3(.103,.132,.147)*(.5+.5*tex)*smoothstep(.035,.06+blur,aperture.x);
    float tide=p.y+.173*tex+.079*patina;
    base*=mix(vec3(.36,.39,.28),vec3(1.),smoothstep(.68,.76,tide));
    vec2 paint=vec2(local.z,local.y-1.42);
    if(abs(local.x)>.984&&max(abs(paint.x),abs(paint.y))<.35){
     float mark=min(abs(abs(paint.x)-.56*paint.y-.118),abs(paint.y-.062));
     float paintEdge=.034*tex+.011;
     float remaining=(1.-smoothstep(paintEdge-footprint,paintEdge+footprint,mark))*smoothstep(.292,.435,patina);
     base=mix(base,vec3(.476,.089,.035),remaining*.68);
    }
   }
   if(id==2.)base=vec3(.187,.129,.091);
   if(id!=3.&&p.y<.46){
    float clearance=p.y-max(.0,mud(u,5));
    base*=mix(vec3(.31,.265,.22),vec3(1.),smoothstep(.0,.109,clearance));
   }
   float wet=0.;
   if(id==3.){
    float h=mud(u,8);
    N=normalize(vec3(mud(u-e.xy,8)-mud(u+e.xy,8),2.*e.x,mud(u-e.yx,8)-mud(u+e.yx,8)));
    float salinity=fb(u*vec2(4.,13.));
    base=mix(vec3(.274,.139,.084),vec3(.797,.736,.627),smoothstep(.39,.663,salinity));
    base=mix(base,vec3(.308,.353,.226),smoothstep(.11,.25,h));
    wet=1.-smoothstep(.002,.045,h+.018*(salinity-.5));
    base*=1.-.48*wet;
    N=normalize(mix(N,vec3(0.,1.,0.),.22+.26*wet));
    if(revised()){
 vec3 m=grains(u*.91,e.x);
 base*=max(.36,1.01+.56*(m.r-.46)-.87*m.g+.43*(m.b-.5));
 base+=vec3(.09,.084,.075)*smoothstep(.52,.74,m.r)*(1.-wet);
 wet=clamp(wet+.41*m.g,0.,1.);
 N=normalize(N+vec3(m.b-.51,0.,m.r-.5)*(.39-.25*wet));
 }
if(h<.0025){
     float variance;
     vec3 waterN=seaNormal(u*38.,38.*e.x,variance);
     N=normalize(mix(vec3(0.,1.,0.),waterN,.186));
     base=mix(vec3(.278,.089,.039),vec3(.417,.167,.071),smoothstep(-.039,.003,h));id=4.;
    }
   }
   vec3 light=vec3(.328,.391,.447)*(.66+.27*N.y-.19*N.z)*(1.-.64*sat(occ));
   light+=vec3(1.61,1.18,.612)*shadow*max(0.,dot(N,sun));
   c=base*light;
   if(id==3.){
    vec3 refl=reflect(rd,N);
    c+=wet*(.04+.27*pow(1.-sat(-dot(rd,N)),4.))*haze(glow)*(1.-occ);
    c+=wet*shadow*vec3(1.46,.91,.39)*pow(sat(dot(refl,sun)),57.);
   }
   if(id==4.){
    vec3 r=reflect(rd,N);
    float sky=1.,l=.024,hitRange=25.;
    for(int k=0;k<36;k++){
     vec3 q=p+r*l;
     float d=min(district(q),relay(q));
     if(q.z<5.59)d=min(d,debris(q));
     float visibility=smoothstep(.0,.012,d/l);
     if(visibility<sky)hitRange=l;
     sky=min(sky,visibility);
     if(sky<.01||l>24.)break;
     l+=max(.03,d);
    }
    float fresnel=.108+.84*pow(1.-sat(-dot(rd,N)),5.);
    float reflectedGlow=pow(sat(dot(r,sun)),14.);
    vec3 skyLight=mix(haze(reflectedGlow),vec3(.671,.642,.583),smoothstep(-.01,.48,r.y));
    skyLight+=reflectedGlow*vec3(.61,.383,.176);
    vec3 reflectedWall=mix(vec3(.063,.054,.047),haze(reflectedGlow),1.-exp(-.063*hitRange));
    c=mix(c,mix(reflectedWall,skyLight,sky),fresnel);
    c+=vec3(.225,.103,.042)*sky*pow(sat(dot(r,sun)),5.);
    c+=vec3(2.4,1.51,.62)*shadow*pow(sat(dot(r,sun)),169.);
   }
   float fog=1.-exp(-.042*dist-.049*dist*exp(-2.7*max(0.,p.y))-.089*max(0.,dist-10.));
   float surge=max(0.,filmTime-16.);
   float dustCloud=smoothstep(0.,4.,surge)*exp(-.19*length(p.xz-vec2(3.,10.))-.65*max(p.y,0.));
   c=mix(c,haze(glow),fog+(1.-fog)*dustCloud);
   c+=vec3(.177,.123,.066)*glow*smoothstep(2.,13.,dist);
   break;
  }
  dist+=d.x;
 }
 for(int j=0;j<4;j++){
  vec3 lamp=camp+vec3(.091*float(j)-.11,j==0?.481:.095,-.095);
  vec3 a=lamp-ro;
  float b=length(a-rd*dot(a,rd));
  if(length(a)<dist+.117)c+=(.19+1.6*step(.0,sin(filmTime*6.))*smoothstep(8.,11.,filmTime))*vec3(1.32,.626,.193)*exp(-b*79.);
 }
 c*=1.08-.145*dot(uv,uv);
 c-=.518*max(c-.829,vec3(0.));
 c+=.017*(hashF(fragCoord)-.5);
 if(iDebug==1)c=vec3(dist*.05);
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
