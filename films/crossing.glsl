float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),u.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),u.x),u.y);
}
float f(vec2 p){
 float a=0.,b=.5;
 for(int i=0;i<6;i++){a+=b*n(p);p=mat2(1.72,1.1,-1.1,1.72)*p+3.7;b*=.5;}return a;
}
vec3 localize(vec3 p){
 p.xz=mat2(.8,-.6,.6,.8)*p.xz;return p;
}
float snow(vec2 p){
 vec2 q=mat2(.96,.28,-.28,.96)*p;
 q.y+=1.3*n(q*.14)+.23*n(q*.62);
 q*=vec2(.29,1.15);
 float a=n(q*.59),b=n(q*1.6);
 return .22*a+.11*abs(a+.53*b-.76)+.023*b+.009*n(q*4.4)+.004*n(q*11.);
}
vec3 sun=normalize(vec3(.48,.109,1.));
float depthHit;
vec3 hitLocal,body,hitPoint,hitNormal,hitSize;
void panel(vec3 o,vec3 inv,vec3 center,vec3 size,vec3 paint){
 vec3 t=(center-o)*inv,s=size*abs(inv),a=t-s,b=t+s;
 float d=max(max(a.x,a.y),a.z);
 if(d<depthHit && d<min(min(b.x,b.y),b.z)){
 vec3 N=-sign(inv)*step(vec3(d),a);
 vec3 p=o+d/inv-center;
 float bevel=min(size.x,min(size.y,size.z))*.66;
 if(bevel>.085){
 vec2 u=vec2(o.x+o.y,o.x-o.y)-vec2(center.x+center.y,center.x-center.y);
 vec2 v=1./vec2(1./inv.x+1./inv.y,1./inv.x-1./inv.y);
 vec2 e=abs(v)*(size.x+size.y-bevel),k=-u*v-e;
 float w=max(k.x,k.y);
 if(max(w,d)>=min(min(b.x,min(b.y,b.z)),min(k.x+2.*e.x,k.y+2.*e.y)))return;
 if(w>d){
 d=w;if(d>=depthHit)return;
 N=w==k.x?-sign(v.x)*vec3(.707,.707,0):-sign(v.y)*vec3(.707,-.707,0);
 p=o+d/inv-center;
 }
 }
 body=paint;hitLocal=p;
 hitPoint=p+center;hitNormal=N;hitSize=size; depthHit=d;
 }
}
void tractor(vec3 o,vec3 inv,float k){
 vec3 tire=vec3(.035,.047,.059),iron=vec3(.23,.28,.32),orange=mix(vec3(.86,.078,.014),vec3(.94,.34,.031),step(1.5,k)),glass=vec3(.05,.11,.14);
 panel(o,inv,vec3(1.5,3.55,0),vec3(.12,.16,.12),vec3(4.,.53,.05));
 panel(o,inv,vec3(-.25,1.,0),vec3(3.,.38,1.51),tire);
 for(int j=-1;j<=min(1,int(iResolution.y));j+=2){
 float z=float(j)*1.28;
 panel(o,inv,vec3(-.2,.48,z),vec3(2.83,.54,.52),tire);
 panel(o,inv,vec3(-.2,.48,z),vec3(2.54,.26,.54),iron);
 for(int h=-2;h<=2;h++)panel(o,inv,vec3(-.2+float(h),.47,z),vec3(.215,.215,.555),tire);
 panel(o,inv,vec3(-.2,1.06,z),vec3(3.,.12,.59),orange);
 }
 panel(o,inv,vec3(1.55,1.62,0),vec3(1.49,.51,1.55),orange);
 panel(o,inv,vec3(1.42,2.51,0),vec3(1.23,.44,1.48),glass);
 for(int j=-1;j<=1;j++)panel(o,inv,vec3(1.42+1.21*float(j),2.51,0),vec3(.067,.48,1.5),orange);
 panel(o,inv,vec3(1.42,3.,0),vec3(1.42,.12,1.59),orange);
 panel(o,inv,vec3(1.,3.22,0),vec3(.77,.11,.49),iron);
 panel(o,inv,vec3(-1.66,1.88,0),vec3(1.36,.54,1.35),orange*.78);
 panel(o,inv,vec3(-1.85,1.86,-1.38),vec3(.75,.34,.045),tire);
 panel(o,inv,vec3(-.23,2.61,-1.1),vec3(.099,1.27,.1),tire);
 panel(o,inv,vec3(1.,4.,1.),vec3(.038,1.3,.04),tire);
 panel(o,inv,vec3(3.09,1.72,-1.),vec3(.075,.13,.25),vec3(6,3,1));
 for(int j=-1;j<=min(1,int(iResolution.y));j+=2){
 float z=float(j);
 panel(o,inv,vec3(-1.72,2.52,z*.98),vec3(1.24,.036,.041),iron);
 for(int m=-2;m<=2;m++)panel(o,inv,vec3(-1.72+.58*float(m),2.37,z*.98),vec3(.035,.17,.036),iron);
 panel(o,inv,vec3(2.43,2.75,z*1.78),vec3(.075,.18,.088),tire);
 panel(o,inv,vec3(2.43,2.9,z*1.62),vec3(.05,.047,.2),iron);
 panel(o,inv,vec3(2.63,3.15,z),vec3(.11,.085,.21),iron);
 panel(o,inv,vec3(1.2,1.38,z*1.65),vec3(1.63,.063,.12),iron);
 }
 panel(o,inv,vec3(-1.68,2.35,0),vec3(.67,.24,.68),iron);
 panel(o,inv,vec3(-5.,.55,0),vec3(2.,.09,.17),iron);
 panel(o,inv,vec3(-10.,.42,0),vec3(3.87,.14,1.51),iron);
 for(int j=-1;j<=min(1,int(iResolution.y));j+=2)panel(o,inv,vec3(-10.,.14,1.18*float(j)),vec3(3.72,.17,.22),tire);
 for(int m=-1;m<=1;m++){
 float x=float(m)*2.37-10.,a=siteHash(vec2(x,k)),h=.35+.83*a;
 vec3 tarp=mix(vec3(.073,.12,.14),vec3(.55,.59,.61),a);
 panel(o,inv,vec3(x,.54+h,0),vec3(1.14,h,1.35),k==1.?orange*.56:tarp);
 for(int j=-1;j<=min(1,int(iResolution.y));j+=2)panel(o,inv,vec3(x+.54*float(j),.55+h,0),vec3(.048,h+.02,1.37),tire);
 }
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float time=filmTime-10., travel=time*1.8;
 float pass=shotProgress;
 vec3 run=vec3(.8,0,.6);
 vec3 eye=run*travel+vec3(-24.+20.*pass,22.-8.*pass,-109.);
 vec3 aim=run*travel+vec3(6.,7.,4.);
 if(shotIndex==1){
  eye=run*(travel+22.+15.*pass)+vec3(0.,4.8,-26.);
  aim=run*(travel+31.)+vec3(0.,1.65,0.);
 }else if(shotIndex==2){
  eye=run*(travel+4.-22.*pass)+vec3(0.,12.+7.*pass,-37.);
  aim=run*(travel+4.-22.*pass)+vec3(0.,1.,0.);
 }else if(shotIndex==3){
  eye=run*travel+vec3(17.-32.*pass,26.+15.*pass,-98.-64.*pass);
  aim=run*travel+vec3(6.,9.+9.*pass,4.);
 }
 vec3 axis=normalize(aim-eye),side=normalize(cross(vec3(0,1,0),axis));
 vec3 rd=normalize(axis*1.85+side*uv.x+cross(axis,side)*uv.y);
 float glow=length(rd-sun);
 vec3 mist=vec3(.62,.75,.875)+vec3(.77,.49,.23)*exp(-4.*glow);
 vec2 sky=rd.xy+vec2(iSeed*.721,0.);
 float cloud=f(sky*vec2(5.,13.)-time*.009);
 vec3 col=mix(mist,vec3(.19,.36,.54),smoothstep(-.02,.35,rd.y+.29*(cloud-.55)));
 col+=vec3(1.,.77,.51)*(.008/(.001+glow*glow)+3.*(1.-smoothstep(.011,.014,glow)));
 // Multiple serrated walls of the ice shelf
 for(int j=0;j<3;j++){
 float k=float(j);
 vec2 p=vec2(rd.x/rd.z+eye.x/(3500.-k*1200.),rd.y/rd.z)+vec2(7.18*k+iSeed*.79,0.);
 float h=.16-.032*k+.033*(f(vec2(p.x*93.,k))-.5)+.007*(n(p*532.)-.5)+.24*(f(vec2(p.x*5.,3.))-.45)+.18*abs(rd.x-.3)-.15*exp(-19.*pow(abs(rd.x-.29),2.));
 float y=p.y+.004*k;
 if(y<h&&y>-.04){
 vec2 q=p*vec2(38.,5.);
 q.x+=p.y*6.+f(p*49.)*.34;
 float a=f(q),b=f(q*2.7+7.),r=f(p*88.);
 float strata=f(q*vec2(3.,21.)+r);
 a+=.21*(strata-.5);
 float fiss=abs(a+.28*b-.59);
 vec3 ice=mix(vec3(.091,.225,.34),vec3(.56,.73,.84),smoothstep(.0,.3,fiss+.21*(r-.5)));
 ice+=vec3(.64,.52,.39)*smoothstep(.54,.72,b+.38*(r-.5)+.29*exp(-80.*(h-y)));
 float vis=(.45+.21*k)*smoothstep(-.023,.096,y+.11*(f(p*vec2(7.,18.)-.012*time)-.51));
 col=mix(mist,ice,vis*exp(-.19*hazeGain));
 }
 }
 float dist=eye.y/max(.0001,-rd.y);
 vec3 P=eye+rd*dist;
 vec3 o=localize(eye),d=localize(rd),g=localize(P);
 o.x-=time*1.8;g.x-=time*1.8;
 float spray=0.,sh=1.,ao=1.;
 depthHit=dist;
 if(rd.y<-.0001){
 for(int i=0;i<min(3,int(iResolution.x));i++){
 float pos=36.-float(i)*26.;
 vec3 a=o-vec3(pos,0,0);
 if(abs(g.z)<42.)tractor(a,1./d,float(i));
 for(int j=0;j<2;j++){
 vec2 u=g.xz-vec2(pos-10.*float(j),0);
 float wake=clamp(-u.x/17.,0.,1.);
 float wisps=f((g.xz+vec2(time*2.6,time*.13))*vec2(.26,1.1));
 spray+=smoothstep(.31,.78,wisps)*(1.-wake)*smoothstep(0.,4.,-u.x)*exp(-abs(u.y-1.-wake*2.)/(1.+4.*wake));
 vec2 l=localize(sun).xz/sun.y;
 float t=clamp(-dot(u,l)/dot(l,l),0.,j==0?3.:2.73-.56*float(i));
 vec2 s=vec2(3.31,1.72);
 sh=min(sh,smoothstep(-.38,.38+.27*t,length(max(abs(u+l*t)-s+.46,0.))-.46));
 ao=min(ao,.32+.68*smoothstep(0.,2.,length(max(abs(u)-s,0.))));
 }
 }
 vec2 p=P.xz+iSeed*14.;
 float e=clamp(dist/1400.,.018,.48);
 float a=snow(p);
 vec2 slope=(a-vec2(snow(p+vec2(e,0)),snow(p+vec2(0,e))))/e;
 slope+=.021*vec2(n(p*13.),n(p*16.+3.))-.0105;
 float tread=abs(abs(g.z)-1.28);
 float trail=(1.-smoothstep(.35,.63,tread))*step(g.x,36.);
 float grooves=.5+.5*cos(g.x*24.+n(g.xz*6.));
 trail*=.67+.33*grooves;
 float light=clamp(.54+dot(slope,sun.xz)*4.6,0.,1.);
 light=mix(light,.18+.2*n(vec2(g.x*7.,g.z)),trail);
 light+=.39*exp(-70.*pow(abs(tread-.69),2.))*step(g.x,36.);
 float patchy=f(p*.019);
 vec3 snowCol=(vec3(.095,.193,.358)+vec3(.86,.675,.491)*light*sh*smoothstep(.12,.51,patchy))*ao;
 snowCol*=(.83+.33*n(p*6.))*(1.-.39*trail)*(.61+.39*sh);
 // Wind-scoured crust and blue subsurface light in deep shadows.
  float curd=f(p*vec2(.19,.74)+.44*f(p*.4));
  float lee=smoothstep(.39,.62,curd)*smoothstep(-.09,.094,slope.y);
  snowCol*=.86+.24*lee;
  snowCol+=vec3(.013,.028,.051)*ao*(1.-sh);
 if(depthHit<dist){vec3 size=hitSize,N=hitNormal; vec3 q=hitPoint;
  float streak=n(hitLocal.xy*vec2(7.,1.5)+hitLocal.z);
 body*=(vec3(.59,.54,.59)*(.71+.45*N.y)+vec3(1.4,1.1,.8)*max(0.,dot(N,localize(sun))))*(.8+.35*streak);

 float dirt=f(q.xy*vec2(3.,7.)+q.z);
 body*=mix(.52,1.19,dirt)*(.58+.42*smoothstep(.2,1.8,q.y));
 if(size.y==.44)body=mix(vec3(.012,.023,.04),vec3(.35,.52,.64),.67*smoothstep(.1,.52,q.y-2.51+.1*dirt));
 if(size.z==.045)body+=.08*step(.45,cos(q.x*26.));
 if(size.z==.52)body+=vec3(.093,.12,.159)*smoothstep(.2,.8,cos(q.x*23.+iTime*41.)+dirt);
 float frost=smoothstep(.52,.82,dirt+.18*N.y-.23*smoothstep(.38,1.,q.y));
 body=mix(body,vec3(.59,.73,.84),.49*frost);
 snowCol=body*vec3(1.11,1.023,.96);}
 float grazing=pow(max(0.,dot(reflect(rd,normalize(vec3(slope.x,1.,slope.y))),sun)),132.);
 if(depthHit>=dist)snowCol+=vec3(1.,.81,.59)*grazing*sh*(.048+.21*n(p*11.));
 snowCol=mix(snowCol,mist,clamp(spray*(depthHit<dist?.22:.78),0.,.69));
 float drift=f((p+vec2(0.,.83*n(p*.1-time*.07)))*vec2(.039,.34)-vec2(time*.38,0.));
 float fog=hazeGain*(.00066*depthHit+.46*smoothstep(.44,.88,drift)*smoothstep(0.,1.6,1.95-eye.y-rd.y*depthHit));
 vec3 vAir=eye+rd*depthHit;
  float spindrift=airPocket(vAir-vec3(time*.98,0.,time*.12),.2,9.);
  float gust=smoothstep(12.,18.,filmTime)*(1.-smoothstep(19.,25.,filmTime));
  fog+=gust*(.26+1.7*spindrift)*exp(-.39*max(vAir.y,0.))*smoothstep(.14,.78,drift);
  fog+=smoothstep(29.,159.,depthHit)*hazeGain*(.09+.35*spindrift)*exp(-.24*max(0.,vAir.y))*(.25+.75*smoothstep(.22,.72,drift))*(depthHit<dist?.36:1.);
 col=mix(col,mix(snowCol,mist,1.-exp(-fog)),smoothstep(.01,.047,-rd.y));
 }
 col*=1.-.19*dot(uv,uv);
 col=col*(1.49*col+.22)/(col*(1.4*col+.72)+.19);
 color=vec4(pow(max(col,vec3(0)),vec3(.49)),1.);
 if(iDebug==1)color.rgb=vec3(sh);
}


