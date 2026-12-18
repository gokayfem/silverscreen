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



// Polvaccio

float qh(vec2 p){return siteHash(p+iSeed*.71);}

float qn(vec2 p){vec2 a=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(qh(a),qh(a+vec2(1,0)),u.x),mix(qh(a+vec2(0,1)),qh(a+1.),u.x),u.y);}

float qf(vec2 p){float v=0.,a=.52;for(int j=0;j<6;j++){v+=a*qn(p);p=mat2(1.69,1.21,-1.21,1.69)*p+32.;a*=.49;}return v;}

mat2 qr(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}

vec3 O,D,N,localP,bounds;

float T,id,rnd,ao,shadow;

bool lighting;

void stone(vec3 center,vec3 size,float angle,float kind,float r){

 vec3 o=O-center,d=D;

 mat2 R=qr(angle);o.xz=R*o.xz;d.xz=R*d.xz;

  mat2 tilt=qr(kind==6.?r*2.-1.:kind==7.?r:0.);

 o.xy=tilt*o.xy;d.xy=tilt*d.xy;

 vec3 b=size*.5;

 vec3 inv=1./d,l=-o*inv-abs(inv)*b,u=-o*inv+abs(inv)*b;

 float t=max(max(l.x,l.y),l.z),e=min(min(u.x,u.y),u.z);

  vec3 face=-sign(d)*step(vec3(t),l);

 if(kind==8.||kind==9.){

  float a=dot(d.xy,d.xy),h=dot(o.xy,d.xy),k=h*h-a*(dot(o.xy,o.xy)-b.x*b.x);

  if(k<0.)return;

  t=max(l.z,(-h-sqrt(k))/a);

  e=min(u.z,(-h+sqrt(k))/a);

  face=t==l.z?vec3(0.,0.,-sign(d.z)):vec3(normalize(o.xy+d.xy*t),0.);

 }

 if(kind==6.&&t<e){

  for(int j=0;j<4;j++){

   vec3 norm=vec3(j%2==0?1.:-1.,1.2,j<2?-1.:1.);

   float den=dot(norm,d),tt=(b.x*1.23-dot(norm,o))/den;

   if(den<0.&&tt>t){t=tt;face=normalize(norm);}

   if(den>0.)e=min(e,tt);

  }

 }

 if(lighting){

 vec3 a=abs(o)-b;

 float dist=length(max(a,0.));

 if(dist>.015)ao=min(ao,dist/(dist+min(.78,.32*size.y)));

 if(t>.002&&e>0.)shadow=min(shadow,smoothstep(-.012,.012,(t-e)/max(.01,t)));

 }else if(t>.001&&t<e&&t<T){

 T=t;N=face;N.xy=N.xy*tilt;N.xz=N.xz*R;

 localP=o+t*d;bounds=b;id=kind;rnd=r;

 }

}

void block(float x,float z,float w,float h,float depth,float r){stone(vec3(x,h*.5-.1,z),vec3(w,h+.2,depth),0.,1.,r);}

void loader(vec3 c){

 vec3 eye=O,ray=D;

 mat2 R=qr(.58);

 O-=c;O.xz=R*O.xz;D.xz=R*D.xz;

 float oldT=T;

 for(int i=0;i<4;i++){

 vec3 p=vec3(i%2==0?-1.85:1.85,1.02,i<2?-1.26:1.26);

 stone(p,vec3(2.08,2.08,.82),0.,8.,.1);

 stone(p,vec3(1.14,1.14,.87),0.,9.,.2);

 stone(p,vec3(.62,.62,.98),0.,9.,.3);}

 stone(vec3(-.2,1.57,0),vec3(5.9,.87,2.15),0.,4.,.4);

 stone(vec3(-2.31,2.18,0),vec3(2.65,.94,2.39),0.,3.,.5);

 stone(vec3(-3.48,1.55,0),vec3(.66,.56,2.54),0.,3.,.4);

 stone(vec3(-.04,2.98,0),vec3(1.75,1.68,1.98),0.,5.,.6);

 stone(vec3(-.04,3.89,0),vec3(2,.18,2.2),0.,3.,.7);

 stone(vec3(-1.65,3.,.7),vec3(.16,1.53,.16),0.,4.,.7);

 stone(vec3(-.04,2.15,0),vec3(2.,.43,2.24),0.,3.,.4);

 for(int j=0;j<3;j++)stone(vec3(float(j)*.84-.89,3.,0.),vec3(.09,1.7,2.04),0.,4.,.2);

 for(int j=0;j<2;j++){

 float z=j==0?-.71:.71;

 stone(vec3(2.68,1.46,z),vec3(3.34,.39,.25),0.,7.,.39);

 stone(vec3(2.42,2.,z),vec3(2.35,.17,.19),0.,7.,.24);

 stone(vec3(3.44,1.42,z),vec3(1.43,.25,.2),0.,7.,1.16);

 stone(vec3(4.61,.68,z*2.34),vec3(1.59,.17,.16),0.,7.,.73);

 stone(vec3(.8,3.47,z*1.8),vec3(.18,.36,.14),0.,4.,.2);

 }

 stone(vec3(4.75,.17,0),vec3(1.88,.27,3.42),0.,4.,.4);

 stone(vec3(4.02,.78,0),vec3(.26,1.44,3.35),0.,7.,-.23);

 for(int j=0;j<7;j++)stone(vec3(5.76,.1,float(j)*.51-1.53),vec3(.37,.17,.18),0.,4.,.2);

 if(T<oldT)N.xz=N.xz*R;

 O=eye;D=ray;

}

void quarry(){

 for(int j=0;j<8;j++){

 float k=float(j),r=qh(vec2(k,2));

 block(-37.-k*2.1+3.*r,9.+k*1.8,45.,5.1+k*4.55,93.,r);

 block(-25.-k*2.35+4.*r,52.+k*2.6-6.*r,50.,5.6+k*5.25,49.,1.-r);

 block(-9.-k*2.2,72.+k*3.,48.,4.8+k*3.1,40.,r);

 block(19.+k*1.66+8.*r,105.+k*4.6,60.,4.+k*2.55,47.,r);

 block(51.+k*2.-4.*r,34.+k*3.4,62.,4.8+k*3.85,104.,r);

 }

 for(int i=0;i<30;i++){

 float k=float(i),r=qh(vec2(k,6)),s=qh(vec2(k,8));

 float h=1.33+1.7*r;

 stone(vec3((i%2==0?-1.:1.)*(10.+5.*s),h*.49,-13.+k*2.1),vec3(3.+s*2.,h,2.+r),.41*r-.1,2.,s);

 }

 stone(vec3(-7.,1.2,-10.),vec3(5.,2.45,3.),.24,2.,.6);

 stone(vec3(11.,1.4,-9.),vec3(5.,2.85,5.),-.25,2.,.2);

 loader(vec3(3.5,0.,17.)+vec3(.836,0.,-.548)*(-6.+10.*smoothstep(4.,19.,filmTime)));

 for(int i=0;i<159;i++){

 float k=float(i),r=qh(vec2(k,11)),s=qh(vec2(k,13)),w=.035+.64*r*r*r;

 stone(vec3((i%2==0?-1.:1.)*(2.+s*10.),.14*w,-14.+qh(vec2(k,7))*15.),vec3(1.3*w,w*(.4+s),w),s*6.,6.,s);

 }

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.x;

 // The loader crosses the haul lane, brakes and leaves a cloud of marble dust.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);O=shotIndex==0?vec3(-2.+4.*beat,5.7-2.*beat,-24.+8.*beat):
 shotIndex==1?vec3(-4.+4.*beat,1.1+.51*beat,-5.+8.*beat):
 shotIndex==2?vec3(2.+4.*beat,2.53-1.*beat,6.+beat):
 vec3(3.-7.*beat,4.+10.*beat,-7.-15.*beat);
 vec3 subject=vec3(3.5,2.1,17.)+vec3(.836,0.,-.548)*(-6.+10.*smoothstep(4.,19.,filmTime));
 if(shotIndex==0)subject+=vec3(3.,5.-3.*beat,0.);
 if(shotIndex==2)subject+=vec3(1.3,-.6,-.85);
 vec3 axis=normalize(subject-O),side=normalize(cross(vec3(0,1,0),axis));
 D=normalize(axis*.58+side*uv.x+cross(axis,side)*uv.y);
 vec3 v=D,eye=O,L=normalize(vec3(.87,.83,-.38));

 T=500.;id=0.;lighting=false;

 if(D.y<0.){T=min(T,-O.y/D.y);N=vec3(0,1,0);}

 quarry();

 float d=T; if(id==0.)rnd=0.;

 vec3 sky=mix(vec3(.87,.91,.94),vec3(.22,.46,.69),smoothstep(.03,.46,v.y));

 vec3 col=sky;

 if(d>310.){

  for(int i=0;i<3;i++){

   float k=float(i);vec2 a=vec2(5.*v.x+7.*k,v.y*3.);

   float f=qf(a*vec2(1.,.52));

   float m=.15+.32*f-.061*k-v.y;

   if(m>0.)col=mix(vec3(.22,.315,.435),sky,.29-.143*k+.55*qf(a*8.)+.12*f);

  }

 }else{

 vec3 p=O+d*v;

 lighting=true;O=p+N*.009;D=L;shadow=1.;ao=1.;quarry();

 float px=d/(.58*iResolution.x);

 vec3 n=N;

 vec3 rock=weatherRock(n,p+.42*qf(p.xz*.47),.139,px,id==0.?1.3:.58);

 vec2 a=vec2(p.x+p.z*.77,p.y+.26*p.x-.32*p.z);

 vec2 xy=abs(N.y)>.5?p.xz:vec2(abs(N.x)>.5?p.z:p.x,p.y);

 float f=qf(.125*a),g=qf(.83*a);

 float seam=abs(fract(a.y*.18+.9*f+.15*g+.055*rock.r)-.5);

 float vein=exp(-seam*47.)*(.13+.36*g)+.14*exp(-seam*7.);

 vec3 albedo=mix(vec3(.61,.675,.75),vec3(1.,.98,.925),smoothstep(.18,.77,f+.14*rock.r));

 albedo*= (1.-vein)*(.79+.37*rock.r+.11*rnd);

 if(id==0.){

 float gravel=qf(p.xz*7.42);

 float tracks=abs(abs(p.x-4.-sin(p.z*.11)*2.)-1.26);

 albedo=vec3(.56,.53,.49)*(.12+.41*rock.r+.91*gravel+.51*g);

 albedo*=1.-.23*(1.-smoothstep(.23,.56,tracks))*(.6+.4*sin(13.*p.z+abs(p.x)*4.));

 }else{

 vec3 edge=bounds-abs(localP);

 float m=min(min(max(edge.x,edge.y),max(edge.y,edge.z)),max(edge.x,edge.z));

 albedo*=.65+.35*smoothstep(.0,.025+.1*g,m);

 if(id==1.&&N.y<.1){

  float x=xy.x/(5.2+rnd*2.)+rnd*7.;

 float band=qf(xy*vec2(.51,.18)+rnd);

 float cracks=abs(qf(xy*.29+f*.33)-.49);

 float fracture=smoothstep(.41,.66,band+.28*exp(-.66*edge.y));

 float chips=qf(xy*3.1);

 float bore=fract(xy.x*2.42+rnd+chips*.05)-.5;

 float pits=exp(-abs(bore)*13.)*smoothstep(.28,.51,band);

 albedo*=1.-.27*pits-.34*exp(-cracks*121.)*fracture;

 albedo*=mix(vec3(1.),vec3(.73,.635,.53)*(.68+chips*.63),fracture);

 vec3 tangent=vec3(-N.z,0.,N.x);

 n=normalize(n+tangent*(fracture*(chips-.5)*.71+sign(bore)*pits)+vec3(0.,fracture*(g-.53)*.46,0.));

 float cut=abs(fract(x+.003*g)-.5);

 float streak=qf(xy*vec2(1.6,.065));

 albedo*=.8+.17*qh(vec2(floor(x+.5),rnd))+.13*streak;

 albedo*=1.-.45*exp(-cut*240.)-.1*exp(-cut*28.);

 albedo*=1.-.36*smoothstep(.41,.78,streak)*exp(-.13*edge.y);

 albedo*=1.+.044*sin(93.*xy.x)*exp(-px*23.);

 }

  if(id==3.||id==7.||id==9.){

 albedo=vec3(.98,.39,.006)*(.46+.69*rock.r);

 if(id==3.&&rnd==.5&&abs(localP.x)<1.&&abs(localP.y)<.32)albedo*=.18+.23*step(.71,fract(localP.x*6.));

 if(id==9.)albedo*=.52+.41*smoothstep(.31,.49,length(localP.xy));

 }

 if(id==8.){

 float radius=length(localP.xy);

 float groove=fract(4.46*atan(localP.x,localP.y)+abs(localP.z)*1.6);

 albedo=vec3(.026,.022,.018)*(.58+.84*g+.8*smoothstep(.74,.92,radius)*step(.31,groove));

 }

 if(id==4.)albedo=vec3(.042,.042,.044)*(.65+.64*rock.r);

 if(id==5.)albedo=vec3(.042,.099,.125)*(.7+.5*localP.y);

 if(id==6.)albedo*=.5+.7*rnd;

 }

 vec3 fill=vec3(.146,.229,.38)*(.78+.31*n.y-.16*n.z);

 vec3 direct=vec3(1.23,1.075,.885)*shadow*max(0.,dot(n,L));

 if(id>=3.&&id<=6.)albedo*=1.74;

 col=albedo*(fill*(.29+.71*ao)+direct*(.74+.26*ao));

 col=mix(col,vec3(.75,.835,.96),1.-exp(-.00085*max(0.,d-21.)));

 float haze=0.;

 for(int j=0;j<12;j++){

 vec3 b=eye+v*d*(float(j)+qh(fragCoord))*.08333;

 float dust=qf(.082*b.xz-iTime*.025);

 float drift=filmTime-18.;
 vec3 wake=b-vec3(3.-.37*drift,.9+.095*drift,17.);
 haze+=.023*d*dust*dust*exp(-.074*dot(wake.xz,wake.xz)-.34*wake.y*wake.y)*smoothstep(7.,18.,filmTime)*(1.-smoothstep(19.,29.,filmTime));
 float h=b.y+(21.-b.x)*.95;

 haze+=smoothstep(11.,17.,h)*exp(-max(b.y,0.)*.19)*dust*d*.00012;

 }

 col+=vec3(1.,.858,.62)*haze;

 col=scatterAir(col,eye,v,d,L,vec3(.63,.591,.515),vec3(1.45,1.14,.86),vec4(.6,9.5,.0065,11.));

 col=pow(col/(.97+.225*col),vec3(.51));

 }

 col*=1.02-.39*dot(uv,uv);

 color=vec4(col+.011*(qh(fragCoord)-.5),1.);

}





