float mtn(vec2 p){return textureLod(airVolume,vec3(p,.45+iSeed*.031),0.).r-.5;}
vec2 bend(vec2 p){
 p.x+=25.*sin(.025*p.y+.2)+.26*p.y+1.78*sin(.069*p.y+.008*p.x);
 p.y+=10.*sin(.021*p.x+.021*p.y)+4.*sin(.046*p.x-.01*p.y)-.115*p.x;
 return p;
}
// Develop the curved road onto a strip. x is signed offset, y is chainage.
vec2 route(vec2 p){
 float i=floor(p.y/46.+.5),s=1.-2.*mod(i,2.);
 vec2 q=vec2(p.x*s,p.y-i*46.);
 const float L=248.25663;
 if(abs(q.x)<88.)return vec2(q.y,i*L+q.x);
 float d=sign(q.x);
 q*=d;q-=vec2(88.,23.);
 return vec2(d*(23.-length(q)),i*L+d*(88.+23.*atan(q.x,-q.y)));
}
float hill(vec2 p){
 vec2 b=bend(p),r=route(b);
 float dist=abs(r.x);
 float grade=r.y*.062;
 if(dist<4.6)return grade;
 float h=b.y*.337+32.*mtn(p*.002)+14.*mtn(p*.0071)+4.*mtn(p*.024)+1.8*mtn(p*.064);
 float cut=smoothstep(4.7,9.7,dist);
 float shelf=grade+clamp(h-grade,-4.5,4.5)*cut;
 h+=.94*mtn(p*.118);
 return mix(shelf,h,smoothstep(8.5,21.,dist));
}
vec3 cars(vec2 r,float d,float speed){
 float period=d>0.?156.:224.;
 float x=r.x+d*1.85;
 float z=mod(d*r.y-filmTime*speed+period*.5+41.*d,period)-period*.5;
 vec3 warm=vec3(1.,.73,.39),red=vec3(1.,.046,.008);
 float a=abs(x);
 float cone=smoothstep(1.,3.,z)*exp(-max(z,0.)*.106)*exp(-pow(a/(1.2+abs(z)*.17),2.));
 float body=1.-smoothstep(.78,1.,max(a,abs(z)*.405));
 vec2 q=vec2(a-.63,abs(z)-1.95);
 float t=length(q);
 float brake=smoothstep(73.,94.,abs(mod(r.y+124.13,248.26)-124.13));
 vec3 lamp=z>0.?warm:red*(1.+3.1*brake);
 return cone*warm*.54+lamp*(2.3*exp(-t*2.6)+.29*exp(-t*.45))+
 body*(vec3(-.163,-.171,-.18)+vec3(.083,.099,.123)*(1.-smoothstep(.72,1.4,abs(z))));
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;
 float dolly=shotProgress;
 float a=.54+.12*dolly;
 vec3 ro=vec3(-42.+41.*dolly,162.-21.*dolly,-247.+54.*dolly);
 if(shotIndex==1||shotIndex==2){
  // Invert chainage and the terrain warp to follow one uphill car through the hairpin.
  float chain=10.*filmTime-41.;
  float angle=clamp((chain-88.)/23.,0.,3.14159265);
  vec2 lane=vec2(min(chain,88.)+24.85*sin(angle)-max(0.,chain-160.25663),23.-24.85*cos(angle));
  vec2 at=lane;
  for(int k=0;k<7;k++)at+=lane-bend(at);
  a=shotIndex==1?.84:1.22-.24*dolly;
  float height=shotIndex==1?84.-17.*dolly:73.+12.*dolly;
  ro=vec3(at.x,chain*.062+height,at.y-height/tan(a));
 }else if(shotIndex==3){
  a=.78-.19*dolly;
  ro=vec3(57.-61.*dolly,137.+62.*dolly,-92.-144.*dolly);
 }
 vec3 rd=normalize(vec3(uv.x,uv.y*cos(a)-1.19*sin(a),uv.y*sin(a)+1.19*cos(a)));
 float t=(ro.y-ro.z*.337)/(.337*rd.z-rd.y)-75.;
 vec3 P;
 for(int i=0;i<52;i++){
  P=ro+t*rd;
  float g=P.y-hill(P.xz);
  if(g<.045)break;
  t+=max(.08,g*.36);
 }
 for(int i=0;i<7;i++){
  t+=(P.y-hill(P.xz))*.57;
  P=ro+t*rd;
 }
 vec2 p=P.xz,r=route(bend(p));
 float dist=abs(r.x),px=t/(1.19*iResolution.y);
 vec2 e=vec2(.42,0.);
 vec3 n=normalize(vec3(hill(p-e)-hill(p+e),.84,hill(p-e.yx)-hill(p+e.yx)));
 vec3 sun=normalize(vec3(-.87,.32,.39));
 vec3 tex=weatherRock(n,P,.036,px,1.5);
 float lit=max(0.,dot(n,sun));
 float patchy=mtn(p*.0031);
 vec3 c=(.36+tex)*(.9+patchy)*(.4+n.y*.6)*(vec3(.094,.124,.131)+lit*vec3(.48,.275,.13));
 c=mix(c,vec3(dot(c,vec3(.4,.42,.18)))*vec3(1.,1.06,1.12),.62); if(dist<4.7){
  float paint=(1.-smoothstep(.06,.12+px,abs(dist-3.6)))+.75*(1.-smoothstep(.04,.08+px,dist))*step(4.,mod(r.y,7.));
  vec3 asphalt=vec3(.18,.215,.244)*(.86+.31*tex)+.22*paint;
  float tyre=abs(abs(dist-1.82)-.82);
  float wet=clamp(.49+1.1*mtn(p*.011)+.53*mtn(p*.051),0.,1.);
  asphalt*=1.-.21*exp(-3.4*tyre)*wet;
  asphalt+=vec3(.045,.057,.068)*wet*wet;
  asphalt*=.98+.21*mtn(p*.161)+.17*mtn(p*.38);
  float gravel=smoothstep(3.76,4.59,dist+.58*mtn(p*.19));
  asphalt=mix(asphalt,tex*vec3(.42,.36,.31),gravel);
 asphalt+=.09*exp(-pow(abs(dist-4.14)/.25,2.));
  asphalt*=.86+.42*mtn(p*.023)+.25*mtn(p*.071); c=mix(asphalt,c,smoothstep(3.95,4.65,dist));
 }
 
 float shadow=0.;
 for(int i=1;i<=8;i++){
  float rayD=float(i)*4.;
  vec2 b=p+sun.xz*rayD;
  float cover=smoothstep(6.,13.,abs(route(bend(b)).x))*smoothstep(-.24,.1,mtn(b*.0054)+.035);
  shadow=max(shadow,smoothstep(-2.,4.,hill(b)+cover*(8.+10.*mtn(b*.029))-P.y-.44*rayD));
 }
 c*=1.-shadow*.51;
 float sheen=smoothstep(.1,.29,mtn(p*.013)+.23*mtn(p*.059));
 c+=vec3(.089,.109,.126)*sheen*(1.-smoothstep(3.45,4.16,dist))*(1.-.87*shadow);
 float wheelpath=exp(-5.*abs(abs(dist-1.75)-.84));
  c+=vec3(.071,.084,.096)*sheen*wheelpath*(1.-.87*shadow);
  c+=vec3(.18,.146,.097)*smoothstep(.36,.49,mtn(p*1.5))*exp(-abs(dist-3.76)*4.);
 c+=cars(r,1.,10.)+cars(r,-1.,8.);
 // Resolve individual spruce crowns between the ground hit and canopy.
 for(int j=0;j>=-8;j--){
  float row=floor(p.y/3.6)+float(j);
  float z=(row+.5)*3.6;
  float x=ro.x+rd.x*(z-ro.z)/rd.z;
  for(int k=-1;k<=1;k++){
   vec2 id=vec2(floor(x/4.)+float(k),row);
   float u=siteHash(id+.23),v=siteHash(id+1.235);
   vec2 b=(id+vec2(.13+.74*u,.17+.66*v))*vec2(4.,3.6);
   vec3 Q=ro+rd*((b.y-ro.z)/rd.z);
   float off=Q.x-b.x;
   if(abs(off)>5.||Q.z>P.z+.35)continue;
   float d=abs(route(bend(b)).x);
   if(d<5.9)continue;
   float cluster=mtn(b*.0054);
   float age=siteHash(id+3.12);
   float clearing=mtn(b*.014);
   float H=(9.+12.*age+4.*clearing)*smoothstep(-.25,.09,cluster+.048)*smoothstep(6.,13.,d);
   if(H<2.||abs(off)>.25*H)continue;
   float base=hill(b);
   float span=.41+.19*siteHash(id+5.07);
   vec2 st=vec2(.5+.012*sin(iTime*1.87+b.x*.12+b.y*.24)*smoothstep(.21,.84,(Q.y-base)/H)+off/(span*H),.13+(Q.y-base)/H);
   vec4 pine=stand(evergreen,st,floor(8.*siteHash(id+9.3)),px/H);
   float rim=smoothstep(.55,.97,st.y-.45*off/H)*smoothstep(-.1,.24,patchy+.14*u);
   vec3 wood=(vec3(.016,.041,.047)+vec3(dot(pine.rgb,vec3(.21,.66,.13)))*vec3(.24,.38,.375))*(.55+.65*u+.32*st.y)+rim*vec3(.21,.16,.08);
   
   vec3 tint=mix(vec3(.73,.93,1.08),vec3(1.32,1.12,.74),smoothstep(-.21,.23,clearing+.19*(u-.5)));
   float tips=clamp(dot(pine.rgb,vec3(.56,1.,.42)),.0,1.);
   wood*=tint*(.69+.53*tips);
   wood+=vec3(.038,.061,.058)*(.62+.38*st.y)*tint;
 vec2 up=b+sun.xz*19.;
   float exposed=smoothstep(-6.,7.,base+H*st.y-hill(up)-12.*smoothstep(6.,11.,abs(route(bend(up)).x))-6.);
   float sideLight=smoothstep(-.25,.41,.59-st.x+.26*tips-.14);
   float contact=smoothstep(.04,.56,st.y);
   wood*=(.65+.55*exposed)*(.66+.38*contact);
   wood+=vec3(.127,.098,.068)*sideLight*exposed*tips;
   wood+=vec3(.31,.232,.139)*exposed*sideLight*(.55+tips)*smoothstep(.58,.88,st.y)*(.6+.4*u);
   float litCrown=smoothstep(.43,.9,st.y)*exposed;
   float needleClump=mtn(b*.036)+.6*mtn(b*.077);
   wood*=.92+.43*needleClump;
   wood+=vec3(.13,.061,.021)*litCrown*smoothstep(-.06,.12,needleClump);
   wood*=.8+.2*smoothstep(.03,.64,st.y);
 c=mix(c,wood,pine.a);
  }
 }
 vec3 sky=vec3(.51,.623,.698)+vec3(.46,.12,-.07)*(1.-smoothstep(-.65,.4,rd.x));
 c=mix(c,sky,1.-exp(-.00062*hazeGain*max(0.,t-179.)));
 float fog=0.;
 for(int i=0;i<14;i++){
  vec3 q=ro+rd*t*(.42+.58*(float(i)+.5)/14.);
  float h=q.y-.34*q.z;
  float f=airPocket(q,34.,37.);
  float drift=airPocket(q+vec3(iTime*.26,0.,0.),34.,16.);
  fog+=smoothstep(.4,.89,f*.84+drift*.16)*smoothstep(-65.,110.,q.z+q.x*.55+95.*mtn(q.xz*.0012))*exp(-abs(h-40.)*.027);
 }
 c=mix(c,sky,1.-exp(-fog*(.42+.6*smoothstep(18.,29.,filmTime))*hazeGain));
 c=scatterAir(c,ro,rd,t,vec3(-.77,.32,.65),vec3(.295,.386,.436),vec3(.83,.468,.219),vec4(21.,48.,.00165,175.));
 if(iDebug==1)c=vec3(fract(r.y*.02),dist*.05,0.);
 fragColor=vec4(c*(1.07-.08*dot(uv,uv)),1.);
}





