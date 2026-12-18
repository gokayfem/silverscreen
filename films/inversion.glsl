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
float fb(vec2 p){
 float s=0.,a=.51;
 for(int i=0;i<5;i++){s+=a*n(p);p=mat2(1.72,1.21,-1.21,1.72)*p+7.13;a*=.51;}
 return s;
}
// Closest surface record; all boxes use the current world or carriage coordinates.
vec3 O,D,I,P,N,B;
float depth=480.,mat=0.,key=0.;
void box(vec3 center,vec3 size,float m,float k){
 vec3 a=(center-O)*I,b=abs(I)*size;
 vec3 nearT=a-b,farT=a+b;
 float t=max(nearT.x,max(nearT.y,nearT.z));
 if(t<=.0||t>=depth||t>min(farT.x,min(farT.y,farT.z)))return;
 depth=t;mat=m;key=k;
 N=-sign(D)*step(vec3(t),nearT);
 P=O+t*D-center;
 B=size;
}
// A swept cylindrical girder in the active coordinate frame
void beam(vec3 a,vec3 b,float r,float m){
 vec3 axis=b-a,v=O-a;
 float h=dot(axis,axis);
 float d=dot(D,axis),o=dot(v,axis);
 float A=h*dot(D,D)-d*d,B1=h*dot(v,D)-o*d,C=h*(dot(v,v)-r*r)-o*o;
 float det=B1*B1-A*C;
 if(det<.0)return;
 float t=(-B1-sqrt(det))/A;
 float s=(o+d*t)/h;
 if(t<.0||t>depth||s<0.||s>1.)return;
 depth=t;P=v+t*D-axis*s;N=normalize(P);mat=m;key=.1;B=vec3(r);
}
void tower(vec2 x,vec2 size,float low,float k){
 float height=113.;
 for(int j=0;j<6;j++){
  float a=hash(vec2(float(j),13.+k));
  float b=hash(vec2(float(j),9.+k));
  vec2 u=(vec2(a,b)*2.-1.)*size;
  float z=(j<3?-.4:.28)*size.y-8.*a+6.*b;
  box(vec3(x.x+u.x,low+51.+z,x.y+u.y),vec3(.13+size.x*.24*a,51.,.23+size.y*.3*b),1.,k+a);
  box(vec3(x.x+u.x,low+z-3.,x.y+u.y),vec3(.05+.32*b,1.96+a*2.,.04+.21*a),2.,k);
 }
 box(vec3(x.x,height+low,x.y),vec3(size.x,height,size.y),1.,k);
 box(vec3(x.x,low,x.y),vec3(size.x*1.06,.52,size.y*1.06),2.,k);
 box(vec3(x.x,low-1.71,x.y),vec3(size.x*.73,1.9,size.y*.69),1.,k);
 box(vec3(x.x,low-3.84,x.y),vec3(size.x*.48,.67,size.y*.49),2.,k);
 box(vec3(x.x+.24*size.x,low-6.13,x.y),vec3(.086,4.8,.082),2.,k);
 box(vec3(x.x-.78*size.x,low+56.,x.y-.44*size.y),vec3(.38*size.x,54.,.69*size.y),1.,k+.12);
}
vec3 wall(){
 vec2 u=vec2(abs(N.x)>.5?P.z:P.x,P.y+B.y);
 float style=hash(vec2(key,17.));
 vec2 density=vec2(1.47+1.6*style,1.36+.85*style);
 vec2 tile=u*density+vec2(key*17.,0.);
 vec2 f=fract(tile);
 float h=hash(floor(tile)+key+iSeed);
 // Estimate each pixel's footprint on the facade even at grazing angles.
 vec2 footprint=density*depth/(1.14*iResolution.y)*vec2(1./max(.16,abs(dot(N,D))),1.);
 vec2 edge=clamp(.56*footprint,.012,.22);
 vec2 aperture=vec2(.405-.11*style,.28);
 vec2 pane=1.-smoothstep(aperture-edge,aperture+edge,abs(f-vec2(.5,.55)));
 float glass=pane.x*pane.y;
 float fins=step(.87,fract(tile.x*.136));
 float band=step(.88,fract(tile.y*.167));
 vec3 c=mix(vec3(.002,.004,.009),vec3(.043,.087,.092),.12+.62*max(0.,N.x)+.19*key);
 c*=.26+.9*fb(u*vec2(2.6,.174))+.26*h;
 c*=1.-.73*glass-.17*band;
 float bay=fract(tile.x/(4.+floor(style*6.)));
 float deck=fract(tile.y/(7.+floor(style*8.)));
 c*=1.+.41*fins-.57*step(bay,.12)+.38*step(bay,.033);
 c*=.54+.46*smoothstep(.012,.14,deck);
 c+=vec3(.019,.037,.043)*glass*smoothstep(.39,.75,n(vec2(floor(tile.x)*.52,u.y*.21)));
 if(mat==2.)c*=.5;
 if(mat==1.&&N.y==0.){
  float office=hash(floor(tile/vec2(4.,1.))+key);
  float resolved=1.-smoothstep(.45,1.38,max(footprint.x,footprint.y));
  float lights=step(.949,.66*office+.34*h+.08)*glass*(1.-band)*step(.13,bay)*resolved;
  float trim=1.-smoothstep(.016-edge.y*.1,.016+edge.y*.1,abs(fract(deck+.482)-.5));
  c+=vec3(.21,.48,.59)*trim*step(.77,style)*step(.22,bay);
  c+=mix(vec3(.39,.86,1.1),vec3(1.72,.75,.21),step(.28,key))*lights*(.22+h*.77);
 }
 if(N.y<-.5)c*=.23;
 if(mat==7.){
  vec3 world=O+D*depth;
  float rust=n(world.zy*vec2(7.,1.4)+world.x*3.);
  c=mix(vec3(.005,.012,.016),vec3(.026,.014,.009),smoothstep(.68,.93,rust))
    *(.37+.56*N.x+.83*max(0.,N.y)+.42*n(world.xy*17.));
  c+=vec3(.49,.139,.025)*exp(-2.4*length(vec3(world.x+9.41,mod(world.y+4.812,4.9)-2.45,world.z-13.91)));
 }
 if(mat==8.)c=vec3(3.,.69,.083);
 return c;
}
vec3 cabin(){
 float face=abs(N.z)>.5?1.:.0;
 float x=face>.5?P.x:P.z;
 float w=face>.5?B.x:B.z;
 float y=P.y;
 vec3 metal=vec3(.006,.012,.015);
 vec3 c=vec3(.54,.019,.003)*(.19+.69*face+.28*max(.0,N.y));
 c*=.48+.45*smoothstep(-.88,-.38,y)+.21*sin(x*3.7);
 c+=vec3(.039,.058,.061)*exp(-abs(y+.41)*26.)*face;
 // Broad reflection from the luminous cloud deck below the carriage.
 float incidence=sat(-dot(N,D));
 float fresnel=pow(1.-incidence,4.);
 float sheen=smoothstep(.42,.82,n(vec2(x*1.8-D.x*7.,y*.55)));
 if(mat==4.){
  float cloud=smoothstep(.08,.86,-N.y);
  return metal*(.34+.48*abs(N.z)+.91*max(N.y,.0)+.26*sheen)
    +vec3(.072,.112,.119)*(.28*cloud+fresnel*(.36+.64*cloud));
 }
 c+=vec3(.046,.075,.079)*(.22+sheen)*(.21+fresnel)*(1.-smoothstep(.0,.81,abs(y+.35)));
 if(mat==5.)return vec3(8.,2.33,.32);
 if(mat==6.)return vec3(.61,.52,.39);
 if(N.y<-.5)return metal*.45;
 float a=(x/w*.5+.5)*(face>.5?7.:3.);
 float f=abs(fract(a)-.5);
 if(abs(y-.16)<.485&&f<.434){
  c=metal;
  if(abs(y-.16)<.428&&f<.375){
   float pass=hash(vec2(floor(a)+33.,face));
   float dx=(fract(a)-.5)*.63-.19*sin(pass*86.);
   float head=length(vec2(dx,(y+.065-pass*.33)*.86));
   float body=step(abs(dx),.127+.019*pass-.038*y)*step(y,-.137+pass*.33-.63*abs(dx));
   c=vec3(2.1,.98,.27)*(.39+.48*pass+.22*sin(4.*y));
   c*=.63+.31*cos(3.5*x+1.2)+.21*n(vec2(x*5.,y*4.));
   c*=.58+.42*smoothstep(.0,.24,.375-f);
   if(abs(fract(a+.17)-.5)<.017)c*=.28;
   if(pass>.49&&(head<.071+.021*pass||body>.5))c*=.042;
   float reflected=n(vec2(x*3.2-D.x*12.,y*.65));
   c+=vec3(.14,.251,.296)*(.06+.94*smoothstep(.44,.68,reflected))*(.48+y)*(.65+2.*fresnel);
   c+=vec3(.14,.22,.24)*exp(-42.*abs(y+.19-.036*x))*(.24+sheen);
   if(abs(y-.435)<.017)c*=.09;
   if(y>.55)c+=vec3(.86,.37,.04);
  }
 }
 if(abs(y+.49)<.022)c=vec3(.68,.51,.32);
 if(abs(y+.59)<.012)c=metal;
 if(y<-.74)c*=.52;
 c*=1.-.73*smoothstep(.57,.89,y);
 if(y<-.32&&abs(a-3.5)<.46)c*=.54;
 if(abs(x)>.94*w)c*=.49;
 if(face>.5&&abs(x+1.51)<.23&&abs(y+.692)<.056)c=metal;
 if(y<-.65&&abs(x-1.63)<.52&&fract(x*16.)>.47)c*=.41;
 if(abs(abs(a-3.5)-.53)<.018)c*=.25;
 c*=.78+.25*n(vec2(x*31.,y*5.));
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 float uShot=shotProgress;
 
 float t=iTime;
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 vec3 carriage=vec3(4.21,-.81,17.)+(normalize(vec3(1,0,.45))+vec3(0,.202,0))*(.61*filmTime-8.);
 vec3 ro,aim;
 if(shotIndex==0){ro=vec3(-3.+2.*uShot,1.33,-3.+2.*uShot);aim=vec3(.032,-.031,1);}
 else if(shotIndex==1){ro=vec3(-2.+3.4*uShot,-3.7,5.+1.54*uShot);aim=carriage+vec3(.55,.47,0)-ro;}
 else if(shotIndex==2){ro=vec3(4.+3.8*uShot,-.36,10.+.65*uShot);aim=carriage+vec3(-.45,.16,0)-ro;}
 else {ro=vec3(4.-4.*uShot,2.7+3.1*uShot,1.-4.*uShot);aim=vec3(.25+.07*uShot,-.12+.16*uShot,1);}
 vec3 rd=normalize(vec3(uv+1.14*aim.xy/aim.z,1.14));
 
 O=ro;D=rd;I=1./D;
 // Hanging downtown blocks traversed in depth order
 vec2 stepDir=sign(rd.xz),delta=24./abs(rd.xz);
 vec2 cell=floor((ro.xz+31.*rd.xz)/24.);
 vec2 next=((cell+.5+.5*stepDir)*24.-ro.xz)/rd.xz;
 for(int j=0;j<25;j++){
  float k=hash(cell+51.);
  float h=hash(cell+24.);
  vec2 x=(cell+.5)*24.+5.*(vec2(k,h)-.5);
  float low=9.+28.*h-19.*k;
  if(cell.y>1.&&abs(x.x-.23*x.y)>.246*x.y+2. && k>.14)tower(x,vec2(2.7+3.8*k,3.8+2.4*h),low,k);
  float s=min(next.x,next.y);
  if(s>depth||s>340.)break;
  vec2 a=step(next,next.yx);
  next+=delta*a;cell+=stepDir*a;
 }
 tower(vec2(-28.,49.),vec2(7.,7.),-3.,.83);
 tower(vec2(40.,48.),vec2(5.8,6.),2.,.59);
 if(rd.x<-.24){
  box(vec3(-14.,0,13.),vec3(3.1,49.,5.),7.,0.);
  for(int i=0;i<8;i++){
   float k=float(i);
   beam(vec3(-10.91+.17*sin(k),-31.,9.4+k*.69),vec3(-10.91+.17*sin(k),30.,9.4+k*.69),.21+.11*hash(vec2(k,11.)),7.);
  }
  for(int j=-1;j<=1;j++){
   float y=-2.+4.9*float(j);
   box(vec3(-11.7,y,12.6),vec3(3.5,.21,2.7),7.,0.);
   box(vec3(-9.41,y-.263,13.91),vec3(.71,.064,.098),7.,0.);
   box(vec3(-9.41,y-.362,13.91),vec3(.64,.071,.052),8.,0.);
   for(int i=0;i<9;i++){
    float k=float(i);
    box(vec3(-8.3,y+.5,10.+.65*k),vec3(.025,.42,.031),7.,0.);
    box(vec3(-8.3-.42*k,y+.5,10.),vec3(.025,.42,.031),7.,0.);
   }
   box(vec3(-8.3,y+.91,12.6),vec3(.032,.029,2.7),7.,0.);
   box(vec3(-10.,y+.91,10.),vec3(1.72,.029,.028),7.,0.);
   beam(vec3(-10.77,y-2.4,14.3),vec3(-8.3,y,14.3),.115,7.);
   beam(vec3(-10.77,y-2.4,11.1),vec3(-8.3,y,11.1),.081,7.);
  }
 }
 tower(vec2(-22.,31.),vec2(4.,3.),-18.,.4);
 tower(vec2(-5.,59.),vec2(4.6,6.),13.,.45);
 tower(vec2(12.,93.),vec2(4.1,5.4),17.,.65);
 tower(vec2(22.,118.),vec2(5.8,4.),1.,.36);
 tower(vec2(30.,90.),vec2(3.1,4.6),21.,.37);
 // High service catwalk ladder and its slack feed lines
 if(rd.x<-.18){
  for(int i=0;i<2;i++){
   float x=-8.36;float zrail=13.92+.53*float(i);
   beam(vec3(x,-7.,zrail),vec3(x,4.,zrail),.044,7.);
   for(int j=0;j<14;j++){
    float a=float(j),b=a+1.;
    vec3 u=vec3(-8.33-.06*a,2.85-.34*a,11.2+float(i)*.49-.72*sin(.22*a));
    vec3 v=vec3(-8.33-.06*b,2.85-.34*b,11.2+float(i)*.49-.72*sin(.22*b));
    beam(u,v,.025,7.);
   }
  }
  for(int i=0;i<27;i++)box(vec3(-8.36,-5.7+.335*float(i),14.18),vec3(.023,.028,.29),7.,0.);
 }
 // Tiny maintenance craft crossing the depth of the shaft
 for(int j=0;j<9;j++){
  float k=float(j);
  float x=hash(vec2(82.,k)+iSeed);
  float y=hash(vec2(31.,k)+iSeed);
  vec3 craft=vec3(-36.+85.*x+(.87+y)*t,-11.-18.*y,61.+44.*x);
  box(craft,vec3(.72,.116,.27),7.,k);
  box(craft+vec3(.12,.096,0),vec3(.22,.093,.22),7.,k);
  box(craft+vec3(.63,0.,-.30),vec3(.12,.116,.069),8.,k);
 }
 vec3 c=mat==0.?vec3(.4,.67,.62):wall();
 // Broken light diffused through low clouds under the towers.
 vec2 gap=uv-vec2(.63,-.72);
 float plume=fb(uv*vec2(3.,6.)+vec2(-t*.008,3.));
 float cloud=fb(uv*vec2(3.6,12.)+vec2(t*.013,1.));
 float shafts=n(vec2(7.*uv.x+3.6*uv.y+.84*plume,2.8*uv.y+.52*cloud));
 float altitude=rd.y+.13*(cloud-.49);
 float floorLight=1.-smoothstep(-.29,.37,altitude);
 vec3 sky=mix(vec3(.026,.065,.096),vec3(.92,1.76,1.81),floorLight*floorLight);
 sky*=.48+.88*cloud;
 float scattered=exp(-3.2*dot(gap,gap))*(.64+.36*plume+.17*shafts);
 sky+=vec3(1.32,1.04,.68)*scattered;
 float mist=(.29+1.23*plume)*(.91+.18*shafts);
 float air=1.-exp(-max(0.,depth-16.)*(.0058+.058*max(.0,-altitude))*mist);
 if(mat==7.||mat==8.)air*=.47;
 c=mix(c,sky,air);
 vec3 lightVec=vec3(-9.41,2.538,13.91)-ro;
 float lamp=length(cross(lightVec,rd));
 c+=vec3(1.,.38,.078)*exp(-lamp*3.1)*step(lightVec.z-1.,depth);
 float worldDepth=depth;
 // Carriage basis, hanger and track cables
 vec3 X=normalize(vec3(1.,0.,.45)),Y=vec3(0,1,0),Z=cross(X,Y);
 mat3 local=transpose(mat3(X,Y,Z));
 vec3 axis=carriage;
 O=local*(ro-axis);D=local*rd;I=1./D;
 box(vec3(0),vec3(2.44,.87,.91),3.,0.);
 box(vec3(0,.91,0),vec3(2.55,.071,.99),4.,0.);
 box(vec3(0,.994,0),vec3(2.42,.026,.91),4.,0.);
 box(vec3(0,-.355,-.923),vec3(2.44,.027,.036),4.,0.);
 box(vec3(0,-.846,-.925),vec3(2.44,.024,.028),4.,0.);
 box(vec3(0,-.976,-.992),vec3(.46,.042,.164),4.,0.);
 box(vec3(0,-.19,-.93),vec3(.014,.68,.019),4.,0.);
 for(int j=-1;j<=1;j+=2){
  float side=float(j);
  box(vec3(.071*side,-.397,-.969),vec3(.015,.116,.016),6.,0.);
  box(vec3(2.466*side,-.72,0),vec3(.062,.059,.94),4.,0.);
  box(vec3(2.47*side,-.49,.57),vec3(.042,.064,.083),5.,0.);
 }
 box(vec3(0,-.92,0),vec3(2.4,.076,.89),4.,0.);
 box(vec3(-.42,-1.07,.0),vec3(1.58,.19,.68),4.,0.);
 for(int i=-1;i<=1;i+=2){
  float k=float(i);
  beam(vec3(.28*k,2.23,-.26),vec3(1.38*k,.94,-.51),.043,4.);
  beam(vec3(.28*k,2.23,.26),vec3(1.38*k,.94,.51),.043,4.);
  box(vec3(1.32*k,1.044,-.51),vec3(.112,.061,.084),4.,0.);
  beam(vec3(.36*k,2.136,-.28),vec3(.56*k,1.902,-.325),.066,4.);
  beam(vec3(.094*k,1.39,-.1),vec3(.69*k,1.75,-.35),.024,4.);
  box(vec3(.094*k,1.66,0),vec3(.042,.69,.14),4.,0.);
  box(vec3(.38*k,-.21,-.927),vec3(.024,.61,.024),4.,0.);
  box(vec3(2.21*k,-1.13,0),vec3(.16,.094,.53),4.,0.);
  box(vec3(2.12*k,1.12,0),vec3(.038,.14,.042),4.,0.);
  box(vec3(2.41*k,.0,-.91),vec3(.021,.82,.021),6.,0.);
  box(vec3(.79*k,-1.23,-.41),vec3(.23,.012,.049),5.,0.);
 }
 box(vec3(0,1.21,0),vec3(2.15,.021,.037),4.,0.);
 box(vec3(.96,1.32,0),vec3(.028,.45,.022),4.,0.);
 box(vec3(.96,1.81,-.18),vec3(.051,.057,.063),5.,0.);
 beam(vec3(.96,1.31,-.18),vec3(.96,1.83,-.18),.022,4.);
 for(int j=0;j<5;j++){
  float k=float(j);
  box(vec3(-1.71+.136*k,1.085,.22),vec3(.044,.131,.39),4.,0.);
  box(vec3(2.28,1.01+.036*k,-.36),vec3(.071,.021,.071),4.,0.);
  box(vec3(-1.16+.59*k,-1.22,-.32),vec3(.041,.11,.24),4.,0.);
 }
 for(int j=0;j<10;j++){
  float a=float(j)*.1,b=a+.1;
  vec3 A=vec3(-1.85+2.*a,1.13+1.13*a*a,-.41);
  vec3 C=vec3(-1.85+2.*b,1.13+1.13*b*b,-.41);
  beam(A,C,.022,4.);
 }
 box(vec3(0,1.07,0),vec3(.78,.116,.48),4.,0.);
 for(int i=-1;i<=1;i+=2){
  float s=float(i);
  box(vec3(2.465*s,-.51,-.57),vec3(.041,.062,.092),5.,0.);
  box(vec3(2.31*s,1.03,-.77),vec3(.063,.054,.058),5.,0.);
  box(vec3(.69*s,2.33+.14*s,0),vec3(.23,.117,.31),4.,0.);
 }
 O.y-=.202*O.x;D.y-=.202*D.x;I=1./D;
 box(vec3(0,2.22,0),vec3(1.02,.069,.24),4.,0.);
 beam(vec3(-.76,2.28,.18),vec3(-.39,2.84,.84),.034,4.);
 beam(vec3(.49,2.28,.18),vec3(-.39,2.84,.84),.034,4.);
 box(vec3(-.39,2.84,.84),vec3(.184,.033,.37),4.,0.);
 for(int i=0;i<6;i++){
  float axle=.38*float(i)-.95;
  beam(vec3(axle,2.43,-.4),vec3(axle,2.43,.4),.094,4.);
  box(vec3(axle,2.39,-.41),vec3(.053,.111,.026),4.,0.);
  box(vec3(axle,2.43,-.45),vec3(.029,.029,.018),6.,0.);
 }
 if(depth<worldDepth)c=max(vec3(.002),cabin())+sky*.0025;
 float id=mat;
 vec3 beacon=axis-X*2.48-Y*.51-Z*.55-ro;
 c+=(1.+1.6*pow(max(sin(filmTime*4.),0.),8.))*vec3(1.27,.32,.044)*exp(-length(cross(beacon,rd))*6.5);
 
 for(int i=0;i<5;i++){
  float s=float(i);
  float l=((s-1.)*.38-O.z)/D.z;
  float gap=abs(O.y+D.y*l-2.35-.23*step(1.5,s)-.245*step(2.5,s));
  float px=l/iResolution.y;
  float w=s<2.5?.022:.009;
  float m=1.-smoothstep(w-.68*px,w+.68*px,gap);
  if(l>.0&&l<depth){c=mix(c,vec3(.008,.014,.017),m);id=mix(id,4.,m);}
 }
 c*=1.-.27*dot(uv,uv);
 c=pow(clamp(c/(.77+c),0.,1.),vec3(.49))+.024*(hash(fragCoord)-.5);
 if(iDebug==1)c=vec3(sqrt(depth/480.));
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
