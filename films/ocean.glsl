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

// A Sea of Stars. World Y is up. Sphere and ring plane share a tilted axis.
float hash(vec2 x){
 vec3 q=fract(x.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 u=fract(p),i=floor(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float fb(vec2 p){
 float a=.51,s=0.;
 for(int i=0;i<6;i++){s+=a*n(p);p=mat2(1.64,1.27,-1.27,1.64)*p+7.32;a*=.50;}
 return s;
}
float sat(float a){return clamp(a,0.,1.);}
const vec3 sun=vec3(-.869,.402,-.288);
const vec3 gold=vec3(1.,.514,.212);
const vec3 blue=vec3(.114,.361,.678);
const vec3 center=vec3(1.20,.754,5.45);
vec3 axis=normalize(vec3(-.292,1.,.025));
float ring(vec3 v,float footprint){
 float d=length(v);
 float w=clamp(footprint*.5,.004,.115);
 float b=.42+.23*(n(vec2(d*12.,4.))-.5)
  +.37*(n(vec2(d*44.,2.))-.5)/(1.+w*58.)
  +.24*(n(vec2(d*160.,5.))-.5)/(1.+w*250.);
 return (smoothstep(1.79,2.21,d)*(1.-smoothstep(2.86,3.65,d))*(.42+.58*b)
  +.16*smoothstep(3.69-w,3.7+w,d)*(1.-smoothstep(3.82-w,3.86+w,d)))
  *(1.-.86*(1.-smoothstep(.038-w,.054+w,abs(d-2.76)))*min(1.,.052/w))
  *(1.-.64*(1.-smoothstep(.001-w,.015+w,abs(d-3.1)))*min(1.,.011/w));
}
vec3 sky(vec3 rd){
 vec2 p=rd.xy/rd.z;
 float t=iTime;
 float f=fb(p*vec2(5.,8.));
 float m=abs(p.y+.64*p.x-.11+.19*(f-.5));
 vec3 c=vec3(.003,.009,.024)+vec3(.023,.052,.11)*f*f;
 c+=vec3(.05,.092,.16)*pow(f,3.)*exp(-m*12.);
 for(int i=0;i<3;i++){
  vec2 u=p*(185.+float(i)*146.);
  float k=hash(floor(u)+3.);float r=length(fract(u)-.5);
  c+=vec3(.66,.82,1.)*smoothstep(.984,1.,k)*exp(-r*(15.+9.*float(i)))*(.4+1.3*hash(floor(u)));
 }
 float proj=dot(rd,center);
 vec3 closest=proj*rd-center;
 float d=length(closest),r=1.40;
 float h=dot(axis,center)/dot(axis,rd);
 vec3 v=rd*h-center;
 float hit=90.;
 float edge=max(0.,d-r);
 float rim=sat(dot(normalize(closest),sun)+.28);
 c+=blue*rim*(.15*exp(-edge*8.)+.7*exp(-edge*64.));
 if(d<r){
  hit=proj-sqrt(r*r-d*d);
  vec3 N=(rd*hit-center)/r;
  float y=dot(N,axis);
  vec2 a=vec2(dot(N,normalize(cross(axis,vec3(0.,0.,1.)))),y);
  vec2 vtx=(a-vec2(-.27,-.26))*vec2(.49,1.);
  float ang=2.9*exp(-dot(vtx,vtx)*76.);
  vec2 drift=a;
  a+=(mat2(cos(ang),sin(ang),-sin(ang),cos(ang))*vtx-vtx)*vec2(1.52,.84);
  y=a.y;
  // Shear smears small cloud cells along the jets. Broad belts persist
  // through the vortex while high cirrus crosses its eye.
  float shear=fb(a*vec2(10.,19.));
  float eddy=fb(a*vec2(17.,47.)+vec2(shear*3.,shear*1.6));
  float zone=y+.023*(eddy-.5)+.029*(shear-.5)+.008*sin(a.x*8.+y*19.);
  float band=fb(vec2(a.x*2.3,zone*18.))*.66+.23*n(vec2(1.,zone*97.))+.11*eddy;
  vec3 pigment=mix(vec3(.092,.102,.186),vec3(.95,.618,.393),smoothstep(.22,.72,band));
  float cloud=fb(drift*vec2(36.,69.)+vec2(eddy*2.,shear*3.));
  pigment=mix(pigment,vec3(1.,.871,.702),.36*smoothstep(.39,.81,cloud));
  pigment*=.88+.23*eddy;
  float l=dot(sun,N);
  float k=-dot(N*r,axis)/dot(sun,axis);
  float shadow=k>0.?ring(N*r+sun*k,.024):0.;
  float phase=.5*(l+sqrt(l*l+.009));
  c=pigment*(vec3(1.52,1.24,.97)*phase*(1.-shadow*.87)+vec3(.016,.029,.079)*(.24+.48*N.y*N.y));
  c+=blue*(.033+.87*rim)*exp(-abs(d-r)*43.);
  c+=vec3(.35,.44,.54)*rim*pow(1.-abs(dot(rd,N)),2.);
 }
 if(h>0.&&h<hit){
  float light=dot(v,sun)>0.?1.:smoothstep(1.41,1.54,length(cross(v,sun)));
  // Project the pixel cone onto the tilted ring plane.
  vec3 radial=normalize(v);
  float width=h*length(radial-axis*dot(rd,radial)/dot(axis,rd))/(1.30*iResolution.y);
  float k=ring(v,width);
  vec3 rock=mix(vec3(.032,.069,.103),vec3(.48,.422,.386),light);
  c=mix(c,rock*(.23+.77*k),sat(k*1.18));
 }
 float orange=exp(-pow(abs(p.x+.377)*2.65,1.5));
 vec3 air=mix(vec3(.055,.178,.33),gold*1.04,orange);
 float clouds=fb(p*vec2(6.,53.)+vec2(.014*t,0.));
 float haze=exp(-max(.0,p.y)*10.)*(.31+clouds*.87);
 c=mix(c,air,sat(haze));
 c+=air*.51*smoothstep(.53,.75,clouds)*exp(-max(.0,p.y)*9.);
 c+=vec3(1.4,.63,.29)*exp(-length(p-vec2(-.375,.01))*17.);
 return c;
}
// Crags and sea stacks. Each stack has a distinct amount of erosion.
float land(vec3 a){
 vec2 p=a.xz;
 float d=length((p-vec2(-11.4,15.))*vec2(1.1,.54))-3.9+.52*a.y;
 d=min(d,length((p-vec2(15.3,21.))*vec2(.76,.51))-3.72+.30*a.y);
 d=min(d,length((p-vec2(-6.3,22.))*vec2(1.36,.9))-1.13+.21*a.y);
 d=min(d,length((p-vec2(-8.5,24.))*vec2(1.,1.1))-1.3+.43*a.y);
 d=min(d,length((p-vec2(6.7,18.))*vec2(1.6,1.2))-1.35+.61*a.y);
 if(revised()){
  float shelf=length((p-vec2(-5.74,10.8))*vec2(1.14,.7))-1.14+1.39*a.y;
  float spur=length((p-vec2(5.62,11.58))*vec2(.88,1.23))-.93+1.26*a.y;
  float reef=length((p-vec2(4.68,12.33))*vec2(.77,1.59))-.54+.86*a.y;
  d=min(d,min(shelf,min(reef,spur)));
 }
if(d>1.72)return d-1.36;
 float erosion=fb(p*1.22+a.y*vec2(.223,.09));
 float bedding=a.y+dot(p,vec2(.14,-.084))+.095*erosion;
 float ledge=n(vec2(bedding*4.,6.));
 float joint=abs(n(p*vec2(3.2,1.91)+a.y*vec2(.23,-.17))-.5);
 if(revised()){
  float faults=n(vec2(p.x*1.68-.13*a.y,p.y*1.81+.19*a.y));
  d+=smoothstep(8.7,10.5,abs(p.x))*(.34*(faults-.53)+.13*(ledge-.48)+.19*smoothstep(.34,.63,erosion)*smoothstep(.11,.72,a.y));
 }
return d+.79*(erosion-.47)+.19*ledge-.48*joint+.11+.53*pow(max(.0,a.y-2.2+.59*sin(p.x*3.)),2.);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 float uShot=shotProgress;
 
 vec3 ro,fw;
 if(shotIndex==0){ro=vec3(-.95+1.14*uShot,.86,1.+2.*uShot);fw=vec3(-.12+.15*uShot,.072,1);}
 else if(shotIndex==1){ro=vec3(.83-.66*uShot,.52,3.+1.85*uShot);fw=vec3(-.19+.14*uShot,-.122+.17*uShot,1);}
 else if(shotIndex==2){ro=vec3(-.67+.87*uShot,1.23,4.);fw=vec3(.063+.14*uShot,.187,1);}
 else {ro=vec3(.29-1.2*uShot,.78+1.35*uShot,3.5-3.*uShot);fw=vec3(.17-.16*uShot,.138-.07*uShot,1);}
 ro.y+=.126*sin(1.42*t);
 fw=normalize(fw);
 
 vec3 R=normalize(cross(vec3(0.,1.,0.),fw));
 vec3 rd=normalize(fw*1.30+uv.x*R+uv.y*cross(fw,R));
 float tw=rd.y<0.?min(180.,-ro.y/rd.y):200.;
 float z=0.;bool solid=false;
 for(int i=0;i<88;i++){
  if(z>min(tw,36.))break;
  float d=land(ro+rd*z);
  if(d<.001*z){solid=true;break;}
  z+=.72*d;
 }
 vec3 c;float id=0.;
 if(solid){
  id=1.;
  vec3 p=ro+rd*z;
  vec2 e=vec2(.001*z,0.);
  vec3 N=normalize(vec3(land(p+e.xyy)-land(p-e.xyy),land(p+e.yxy)-land(p-e.yxy),land(p+e.yyx)-land(p-e.yyx)));
  float occ=sat(land(p+N*.59)*1.64)*(.53+.47*sat(land(p+N*.15)*6.5));
  vec3 L=normalize(vec3(-.52,.13,1.));
  vec2 wall=vec2(dot(p.xz,vec2(.81,.59)),p.y+dot(p.xz,vec2(.14,-.084)));
  float detail=fb(wall*vec2(9.,14.)+p.z*.37);
  float seam=n(vec2(wall.x*.8,wall.y*8.+detail*.82));
  float runoff=fb(wall*vec2(13.,1.7)+detail*.45);
  float wet=1.-smoothstep(.02,.57,p.y+.36*(runoff-.5));
  vec3 basalt=mix(vec3(.48,.59,.66),vec3(1.34,1.07,.86),smoothstep(.27,.75,seam));
  basalt*=(.42+1.11*detail)*(.6+.83*runoff)*(1.-.58*wet);
  if(revised()){
 vec3 m=weatherRock(N,p*vec3(1.,1.6,1.),.44,z/iResolution.y,.79);
 basalt*=max(.23,1.+1.28*(m.r-.47)-.84*m.g+.45*(m.b-.51));
 wet=clamp(wet+.26*m.g-.18*(m.r-.5),0.,1.);
 }
float lit=max(dot(N,L),0.);
  float shadow=sat(land(p+L*.57+N*.055)*4.);
  vec3 bounce=vec3(.011,.026,.046)*(.74+.52*N.y-.27*N.z);
  c=basalt*(bounce+gold*lit*lit*.41*shadow)*(.17+.83*occ);
  c+=vec3(.042,.084,.129)*pow(max(0.,N.y),3.)*detail*occ;
  c+=wet*vec3(.037,.073,.11)*pow(sat(reflect(rd,N).y),3.)*occ;
  c+=gold*.23*wet*pow(sat(dot(reflect(rd,N),L)),21.)*shadow;
  c*=.43+.57*smoothstep(.01,.27,p.y+.1*(detail-.5));
  c+=vec3(.012,.041,.072)*pow(z*.04,2.);
  c+=gold*.25*exp(-abs(rd.x+.36)*17.)*smoothstep(9.,23.,z);
 }else if(rd.y<0.){
  id=2.;
  float f=min(tw,136.);
  vec3 sea=vec3(0.);
  vec2 surface;
  for(int i=0;i<5;i++){
   surface=(ro+rd*f).xz*2.1-sea.xz;
   sea=offsetSea(surface,max(.003,2.*f/iResolution.y));
   f=min(146.,mix(f,(sea.y*.31-ro.y)/rd.y,.52));
  }
  vec3 p=ro+rd*f;
  float variance;
  float distant=smoothstep(7.,42.,tw);
  vec3 N=seaNormal(surface,max(.003,f*(3.+6.*distant)/iResolution.y),variance);
  N=normalize(mix(vec3(0.,1.,0.),N,.42*(1.-.72*distant)));
  vec3 s=vec3(sea.y,N.x,N.z);
  vec3 rr=reflect(rd,N);rr.y=abs(rr.y);
  vec3 ref=sky(rr);
  float fresnel=.042+.958*pow(1.-sat(mix(dot(-rd,N),-rd.y,.47*distant)),5.);
  ref/=1.+.64*ref;
  c=mix(vec3(.006,.018,.032),ref,.075+.68*fresnel);
  float occl=1.;
  float travel=.1;
  for(int j=0;j<18;j++){
   float gap=land(p+rr*travel);
   occl=min(occl,sat(9.*gap/travel));
   travel+=max(.024,.72*gap);
   if(occl<.01||travel>25.)break;
  }
  c*=.084+.916*occl;
  float shore=land(p);
  c+=vec3(.005,.016,.029)*(1.-occl);
  c+=gold*.78*exp(-length(rr.xy/rr.z-vec2(-.375,.012))*35.)*occl;
  if(shore<2.){
   float foam=fb(3.7*p.xz+vec2(t*.32,-.19*t)-sea.xz*.58);
   float wash=.44+.27*sin(t*1.6+foam*5.+p.x*.59)+.28*sea.y;
   float crest=1.-smoothstep(.018,.31,abs(shore-wash));
   float bubbles=n(surface*6.7+foam*3.);
   float lace=smoothstep(.29,.65,foam+.22*(bubbles-.5));
   float froth=lace*(.74*crest+.84*exp(-abs(shore)*2.6));
   froth+=.21*exp(-abs(shore)*7.);
   c*=.24+.76*smoothstep(.0,1.37,shore);
   c+=vec3(.24,.35,.44)*froth*(.52+.48*occl);
  }
  c=mix(c,sky(normalize(vec3(rd.x,-rd.y+.014*s.z,rd.z))),.29*distant+.58*smoothstep(24.,84.,tw));
  z=f;
 }else{
  c=sky(rd);z=200.;
 }
 // A moonlet transits the dim rim of the planet.
 vec2 m=rd.xy/rd.z-vec2(-.21+.019*filmTime,.19+.0034*filmTime);
 float moon=length(m)/.022;
 if(moon<1.&&id==0.){
  vec3 mn=vec3(m/.022,-sqrt(1.-moon*moon));
  vec3 rock=vec3(.029,.048,.075)+vec3(.59,.43,.31)*max(dot(mn,normalize(vec3(-.94,.27,.56))),0.)*(.41+.74*fb(m*230.));
  c=mix(c,rock,1.-smoothstep(.95,1.,moon));
 }
 c*=1.1-.145*dot(uv,uv);
 c=pow(max(vec3(0.),1.-exp(-c*1.48)),vec3(.484));
 if(iDebug==1)c=vec3(z*.022);
 if(iDebug==2)c=vec3(.12,.28,.51)*id;
 color=vec4(c+.014*(hash(fragCoord)-.5),1.);
}


