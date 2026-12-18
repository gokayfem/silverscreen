float kn(vec2 p){return textureLod(airVolume,vec3(p*.019,.37+.032*iSeed),0.).r;}
float kf(vec2 p){
 float v=.5*kn(p);p=mat2(1.7,1.28,-1.28,1.7)*p;
 v+=.26*kn(p)+.15*kn(p*2.2)+.09*kn(p*5.);
 return v;
}
float sqk(float x){return x*x;}
float dome(vec2 q){
 return pow(max(.0,1.-q.x*q.x),.32)-q.y-max(0.,abs(q.x)-1.)*.41;
}
float mountain(vec2 p,float j,float mid,float width,float high){
 vec2 q=(p-vec2(mid,0.))/vec2(width,high);
 vec2 u=p*.036+j*7.;
 q.x+=.54*(kn(u*.52)-.5)+.34*(kf(u*2.)-.5);
 float b=max(dome(q),.76*dome((q-vec2(.71,0.))/vec2(.59,.76)));
 b=max(b,.58*dome((q+vec2(.89,0.))/vec2(.73,.58)));
 b+=.32*(kf(u*vec2(6.,.76))-.5)+.045*(kn(p*.95)-.5); // Fluted rock faces and broken tree line
 vec2 kar=p*vec2(.31,.072)+j;
 kar.x+=.36*kf(p*.096+j);
 float cleft=abs(kf(kar)-.49);
 b+=.125*(cleft-.098)+.023*(kf(p*1.42)-.5);
 return b+.62*(kf(u*vec2(2.3,.95))-.5)+.135*(kf(u*14.)-.5);
}
const vec2 sunK=vec2(.111,.246);
float linkage(vec2 p,vec2 a,vec2 b,float r0,float r1){
 vec2 v=b-a;
 float t=clamp(dot(p-a,v)/dot(v,v),0.,1.);
 return length(p-a-t*v)-mix(r0,r1,t);
}
void mainImage(out vec4 color,in vec2 fc){
 vec2 uv=(fc-.5*iResolution)/iResolution.y;
 float tm=iTime, glide=shotProgress;
 float ship=-17.+1.16*filmTime;
 vec2 eye=vec2(-5.+9.*glide,14.-4.*glide);
 float forward=11.*glide;
 vec2 aim=vec2(-.04,-.024);
 if(shotIndex==1){
  eye=vec2(ship+6.-5.*glide,3.2);
  forward=26.+5.*glide;
  aim=vec2((ship-eye.x)/(64.-forward),-.062);
 }else if(shotIndex==2){
  eye=vec2(ship-3.+5.*glide,2.+.5*glide);
  forward=37.+4.*glide;
  aim=vec2((ship+1.5-eye.x)/(64.-forward),-.027);
 }else if(shotIndex==3){
  eye=vec2(4.-9.*glide,7.+11.*glide);
  forward=14.-23.*glide;
  aim=vec2(.066,.01+.047*glide);
 }
 vec2 d=uv*.89+aim;
 float waterZ=eye.y/max(.0001,-d.y);
 vec2 waterP=vec2(eye.x+d.x*waterZ,waterZ+forward);
 float wake=0.; vec2 ripple=vec2(0.);
 
 vec2 delta=waterP-vec2(ship,64.);
 if(d.y<-.005){
  float variance;
  vec3 n=seaNormal(waterP*1.8,waterZ*.0015,variance);
  float trail=abs(delta.y)+.24*delta.x;
  wake=exp(-.47*trail*trail+.045*min(0.,delta.x))*smoothstep(.0,5.,-delta.x);
  vec2 r=.15*n.xz;
  r.y+=wake*.021*sin(6.*trail+tm*2.);
  ripple=r*min(1.,-d.y*13.);
 }
 vec2 rd=vec2(d.x,abs(d.y))+ripple;
 float g=length(rd-sunK);
 float cloud=kf(rd*vec2(8.,36.)-.09*tm);
 vec3 c=mix(vec3(1.38,.92,.51),vec3(.18,.37,.48),smoothstep(.04,.55,rd.y+.27*(cloud-.5)));
 c+=vec3(1.,.59,.25)*(1.9*exp(-6.*g)+4.*exp(-43.*g)+14.*(1.-smoothstep(.024,.026,g)));
 float depth=9999.;
 for(int i=11;i>=0;i--){
  float j=float(i);
  float z=61.+j*(45.+10.*j);
  float t=z-forward;
  vec2 p=vec2(eye.x+t*d.x,abs(eye.y+t*d.y))+ripple*max(0.,t-waterZ);
  float side=mod(j,2.)*2.-1.;
  float mid=side*(.56*z+28.);
  float width=.296*z+8.;
  float high=z*(.28+.22*siteHash(vec2(j,8.)));
  if(i==0){mid=-118.;width=27.;high=95.;}
  if(i==1){mid=126.;width=34.;high=98.;}
  if(i==2){mid=-101.;width=58.;high=82.;}
  if(i==3){mid=162.;width=62.;high=110.;}
  if(i==4){mid=-59.;width=72.;high=84.;}
  if(i>=5){
   float cell=z*.38;
   float ix=floor(p.x/cell+.5+.27*j);
   mid=(ix-.27*j)*cell;
   high=(.066+.289*siteHash(vec2(ix,j)))*z;
   width=.126*z;
  }
  if(abs(p.x-mid)>width*2.||p.y>1.2*high)continue;
  float bank=clamp(sqk((p.x-mid)/width),.0,2.); float shoal=kf(vec2(p.x*.103,j));
  float inset=.18*bank+.084*(shoal-.5)-.095;
  t+=z*inset;
  vec2 hit=vec2(eye.x+t*d.x,abs(eye.y+t*d.y))+ripple*max(.0,t-waterZ);
  p=mix(p,hit,vec2(.36,1.));
  p.x+=.9*(kf(p*.08+j)-.5); float shore=p.y; p.y+=.045*z*bank; float h=mountain(p,j,mid,width,high);
  if(h<.0)continue;
  float e=.002*t;
  vec2 grad=vec2(mountain(p+vec2(e,0),j,mid,width,high),mountain(p+vec2(0,e),j,mid,width,high))-h;
  vec3 N=normalize(vec3(-grad*width/e,1.97));
  vec2 u=p+j*51.;
  vec3 stone=grains(u*vec2(.032,.012),e*.009);
  vec2 wall=u*vec2(.49,.082)+.47*kf(u*.086);
  float runnel=abs(kf(wall)-.52);
  float crowns=kf(u*.89)+.53*(kf(u*2.47)-.52);
  float moss=kf(.125*u)+.21*N.y+.39*stone.r+.61*(crowns-.47)+.028-.10*exp(-17.*runnel);
  float forest=smoothstep(.53,.66,moss+.25*exp(-p.y*.052)-.26*(kf(u*vec2(.21,.028))-.43));
  float canopy=kn(u*.9)*.5+kn(u*2.5)*.24+kn(u*5.1)*.26; float leaf=kn(u*2.9+vec2(0.,.83))-kn(u*2.9);
  vec3 albedo=mix(vec3(.42,.39,.32)*(.08+stone.r*.67),vec3(.049,.098,.024)*(.06+3.15*canopy*canopy),forest);
  vec3 limestone=vec3(.295,.285,.268)*(.45+stone.r)*(.42+.78*smoothstep(.0,.19,runnel));
  limestone*=.72+.56*kf(wall*4.);
  vec3 leaves=mix(vec3(.013,.041,.031),vec3(.139,.197,.049),smoothstep(.24,.86,crowns+.29*(canopy-.41)));
  leaves*=.54+.87*smoothstep(.29,.68,kf(.063*u));
  albedo=mix(limestone,leaves,forest);
  float tideLine=shore+.23*(kn(u*1.73)-.5);
  albedo=mix(limestone*.45,albedo,smoothstep(.24,1.07,tideLine));
  float facing=(sunK.x*z-p.x)/z;
  float lit=smoothstep(-.5,.62,facing*(p.x-mid)/width+N.x*facing+.33*N.y+.19-.49*h);
  // Sample visibility toward the sun along the eroded surface
  vec2 solar=normalize(vec2(facing,.29));
  float vis=1.;
  for(int k=1;k<=4;k++){
    float run=float(k*k)*.006*width;
    float dh=mountain(p+run*solar,j,mid,width,high)-h;
    vis=min(vis,smoothstep(-.85,1.32,.71-dh*width/run));
  }
  lit*=.39+.61*vis;
  vec3 rock=albedo*(vec3(.208,.304,.366)*(.83+.32*N.y+.22*vis)+vec3(1.87,1.35,.52)*lit*lit);
  rock+=vec3(.56,.38,.17)*lit*exp(-h*39.)*(.36+canopy);
  float talus=exp(-.107*max(.0,shore))*smoothstep(.26,.59,kn(u*.93));
  rock=mix(rock,vec3(.17,.152,.11)*(.48+kn(p*.36)),talus*.48);
  rock+=vec3(.096,.13,.042)*forest*lit*smoothstep(.58,.8,canopy);
 float fog=kf(p*vec2(.023,.102)-vec2(.16*tm,j));
  float low=exp(-sqk((p.y-high*.17)/(.17*high)));
  float tau=max(0.,t-89.)*.00121+.71*low*smoothstep(.27,.72,fog)*smoothstep(100.,390.,t);
  float fogbank=airPocket(vec3(p.x,p.y,t+forward),6.,22.);
  tau+=smoothstep(55.,320.,t)*(.18+.89*smoothstep(.23,.79,fogbank))*exp(-abs(p.y-7.-6.*fogbank)*.083)*hazeGain;
 vec3 mist=vec3(.35,.49,.525)+vec3(1.26,.67,.25)*exp(-4.6*g);
  rock*=max(.18,1.+leaf*(.6+.82*forest)+.63*(kn(u*3.45)-.5)); rock*=.19+.81*smoothstep(0.,3.,shore); c=mix(rock,mist,1.-exp(-tau*(.23+.77*hazeGain)));
  depth=t;
 }
 float tz=64.-forward;
 vec2 boat=vec2(eye.x+tz*d.x-ship,abs(eye.y+tz*d.y));
 boat+=ripple*min(24.,max(0.,tz-waterZ)*5.); float x=boat.x,y=boat.y-.053*sin(2.*tm)-.013*boat.x*sin(1.31*tm);
 float hull=max(abs(x)-4.17-.76*y,y-.46-.25*pow(min(1.2,abs(x*.22)),4.));
 // Woven canopy, braces, ropes and baskets.
 float weave=kn(boat*42.);
 float cap=1.49-.054*sqk(x+1.);
 float roof=max(abs(x+1.)-1.98,abs(y-cap)-.072-.081*weave);
 float posts=max(abs(abs(x+1.)-1.65)-.041,y-1.36);
 float u=abs(x+1.);
 posts=min(posts,max(abs(y+.66*u-2.24)-.022,abs(u-1.48)-.22));
 posts=min(posts,max(abs(y-.90+.055*sqk(x+1.))-.011,u-1.65));
 for(int i=0;i<5;i++){
  float dx=x+.54*float(i)+.025;
  float lid=.68+.086*cos(float(i)*5.);
  posts=min(posts,max(abs(dx)-.234,abs(y-lid+.14+.59*dx*dx)-.19));
 }
 float stroke=6.283185*fract(filmTime/4.6);
 float reach=.34+.83*sin(stroke);
 vec2 z=vec2(x,y);
 vec2 hip=vec2(1.86+.085*cos(stroke),1.16);
 vec2 shoulder=hip+vec2(.108+.18*sin(stroke),.48-.055*sin(stroke));
 vec2 head=shoulder+vec2(.072,.208);
 vec2 grip=vec2(2.40+.18*cos(stroke),1.56+.085*sin(stroke));
 vec2 axis=normalize(vec2(-.58*reach,1.));
 float pole=linkage(z,grip+axis*1.7,grip-axis*(2.1-.48*cos(stroke)),.017,.027);
 float man=linkage(z,hip,shoulder,.153,.176);
 man=min(man,linkage(z,hip-.12*vec2(0,1),shoulder,.207,.126));
 man=min(man,linkage(z,shoulder,head,.095,.095));
 man=min(man,length((z-head)*vec2(1.,.84))-.12);
 vec2 hat=z-head;
 hat.y+=.095*hat.x;
 man=min(man,max(abs(hat.x)-.348,max(hat.y-.255+.53*abs(hat.x),.044-hat.y)));
 for(int i=0;i<2;i++){
  float side=2.*float(i)-1.;
  vec2 knee=hip+vec2(.172*side+.075,-.321);
  vec2 ankle=vec2(1.92+.29*side,.47);
  man=min(man,linkage(z,hip,knee,.118,.088));
  man=min(man,linkage(z,knee,ankle,.09,.049));
  vec2 hand=grip+axis*side*.182;
  vec2 elbow=mix(shoulder,hand,.5)+vec2(-.05,-.163+side*.103);
  man=min(man,linkage(z,shoulder,elbow,.101,.067));
  man=min(man,linkage(z,elbow,hand,.066,.042));
 }
 float obj=min(min(hull,roof),min(man,min(posts,pole)));
 obj=max(obj,abs(x)-5.);
 vec3 bamboo=vec3(.019,.013,.009)+vec3(.074,.044,.016)*exp(-abs(hull+.096)*12.);
 bamboo+=vec3(.16,.102,.049)*smoothstep(1.47,1.65,y)*step(roof,.0);
 bamboo+=vec3(.083,.044,.015)*smoothstep(.35,.46,y)*(1.-smoothstep(.46,.512,y));
 bamboo*=.71+.56*kn(boat*9.)+.13*weave;
 bamboo+=vec3(.083,.042,.014)*smoothstep(.6,.96,weave)*step(y,.55);
 bamboo+=vec3(.27,.146,.052)*smoothstep(.93,1.,cos(51.*x))*step(roof,0.);
 if(man<0.)bamboo+=vec3(.077,.04,.018)*weave*weave;
 float aa=clamp(tz/iResolution.y*.76,.009,.073);
 if(depth>tz)c=mix(c,bamboo,1.-smoothstep(-aa,aa,obj));
 if(waterZ<min(depth,obj<.0?tz:9999.)){
  c=mix(c*vec3(.64,.82,.76),vec3(.012,.085,.072),smoothstep(.0,.62,-d.y));
  float foam=.17+.92*kf(waterP*vec2(2.,5.)-vec2(tm*.53,.0));
  float contact=exp(-abs(delta.y)*1.34)*(1.-smoothstep(2.,5.,abs(delta.x)));
  c*=1.-.63*contact;
  c+=vec3(.24,.27,.22)*wake*foam*foam;
 }
 c*=1.27-.22*dot(uv,uv);
 if(iDebug==1)c=vec3(depth*.001);
 color=vec4(pow(c/(1.+.84*c),vec3(.49))+.015*(siteHash(fc)-.5),1.);
}




