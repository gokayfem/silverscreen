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

float n(vec2 p){
 vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),f.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),f.x),f.y);
}
float sq(float x){return x*x;}
float pit(vec2 p,float size){
 p=p/size+.5;
 vec2 k=floor(p);
 float r=.14+.19*siteHash(k+3.);
 float d=length(fract(p)-.38-.24*vec2(siteHash(k),siteHash(k-4.)))/r;
 return size*r*(.105*exp(-sq((d-1.)*5.))-.29*(1.-smoothstep(.32,1.,d)));
}
const vec2 base=vec2(-3.8,13.);
float height(vec2 p){
 float mask=smoothstep(1.8,4.,length(p-base));
 vec2 q=p+iSeed*.13;
 float h=.46*(n(q*.21)-.5)+.13*(n(q*1.1)-.5)+.047*(n(q*4.)-.5);
 vec2 w=p+.37*(vec2(n(q*.66),n(q*.78))-.5);
 float d=length(w-vec2(5.7,17.))/6.7;
 h+=.84*exp(-sq((d-1.)*5.))-2.*(1.-smoothstep(.22,1.,d));
 h+=pit(w+vec2(2,4),12.)+pit(p-2.,3.8)+pit(q,1.15);
 if(p.y>26.){
 float a=0.,b=1.;
 vec2 u=q*.038;
 for(int j=0;j<7;j++){a+=b*abs(n(u)-.5);u=mat2(1.6,-1.27,1.27,1.6)*u;b*=.52;}
 h+=smoothstep(26.,76.,p.y)*(21.*a-3.)+smoothstep(26.,48.,p.y)*pit(w,43.);
 }
 return mask*h+.095*pow(n(q*6.),8.)+.24*pow(n(q*1.7),15.);
}
float rod(vec3 p,vec3 a,vec3 b,float r){
 vec3 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-r;
}
float boxD(vec3 p,vec3 b){vec3 v=abs(p)-b;return min(max(v.x,max(v.y,v.z)),0.)+length(max(v,0.));}
vec2 ship(vec3 p){
 p.xz=mat2(.91,.414,-.414,.91)*p.xz;
 vec3 q=vec3(abs(p.x),p.y,abs(p.z));
 float gold=boxD(p-vec3(0,1.44,0),vec3(.94,.43,.76))-.04;
 gold=min(gold,boxD(p-vec3(.38,2.06,.22),vec3(.36,.19,.33)));
 float steel=rod(q,vec3(.7,1.54,.55),vec3(1.74,.06,1.41),.043);
 steel=min(steel,rod(q,vec3(.3,1.,.68),vec3(1.53,.36,1.24),.024));
 steel=min(steel,rod(q,vec3(.92,1.19,.13),vec3(1.53,.36,1.24),.024));
 steel=min(steel,max(length(q.xz-vec2(1.74,1.41))-.24,abs(q.y-.042)-.044));
 steel=min(steel,boxD(p-vec3(0,1.92,0),vec3(1.06,.045,.91)));
 steel=min(steel,rod(p,vec3(-.61,1.9,.4),vec3(-.61,3.94,.4),.022));
 steel=min(steel,boxD(p-vec3(-.61,3.54,.4),vec3(.25,.11,.11)));
 steel=min(steel,rod(p,vec3(.43,2.,0),vec3(.43,2.66,0),.057));
 vec3 t=p-vec3(.43,2.71,0);
 vec3 axis=normalize(vec3(.61,.71,-.37));
 float y=dot(t,axis),r=length(t-axis*y);
 steel=min(steel,max(r-.56,abs(y-.55*r*r)-.021));
 steel=min(steel,rod(t,vec3(0),axis*.43,.023));
 float dark=boxD(vec3(abs(p.x)-1.83,p.y-1.88,p.z),vec3(.8,.034,.58));
 dark=min(dark,max(length(q.xz)-.39+.25*(q.y-.61),abs(q.y-.83)-.23));
 dark=min(dark,boxD(q-vec3(.81,1.45,.61),vec3(.19,.46,.21)));
 return dark<min(gold,steel)?vec2(dark,3.):gold<steel?vec2(gold,2.):vec2(steel,1.);
}
vec2 castShip(vec3 o,vec3 d,float limit,float tol){
 o.xz-=base;
 float a=dot(vec3(0,1.9,0)-o,d);
 if(length(o+a*d-vec3(0,1.9,0))>3.||a< -3.)return vec2(limit,0);
 float s=max(.001,a-3.);
 for(int i=0;i<88;i++){
 if(s>min(limit,a+3.))break;
 vec2 hit=ship(o+s*d);
 if(hit.x<tol)return vec2(s,hit.y);
 s+=hit.x*.94;
 }
 return vec2(limit,0);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 o,aim;
 if(shotIndex==0){ o=vec3(1.7-2.7*uShot,1.4+.9*uShot,-2.+2.*uShot);aim=vec3(-.025,.02,1); }
 else if(shotIndex==1){o=vec3(-7.+2.*uShot,.82+.75*uShot,4.);aim=vec3((base.x-o.x)/9.,.068-.05*uShot,1.);}
 else if(shotIndex==2){o=vec3(-3.,1.5,2.+2.*uShot);aim=vec3(.24+.063*uShot,.114+.05*uShot,1.);}
 else {o=vec3(-2.+3.*uShot,1.8+1.55*uShot,2.-4.*uShot);aim=vec3(.067-.087*uShot,.008-.047*uShot,1);}
 vec3 d=normalize(aim*1.44+vec3(uv,0.));
 float contact=smoothstep(16.,25.,filmTime);
 
 vec3 L=normalize(vec3(.302,.168,1.));
 float px=1./(1.44*iResolution.y);
 float s=1.;
 for(int i=0;i<159;i++){
 vec3 p=o+d*s;
 float h=p.y-height(p.xz);
 if(h<.0009*s||s>190.)break;
 s+=max(s*.002,h*(s<26.?.54:.34));
 }
 vec2 hit=castShip(o,d,s,.003);
 s=hit.x;
 vec3 p=o+d*s;
 vec2 v=d.xy-d.z*L.xy/L.z;
 float rad=length(d-L),x=rad-.064;
 vec2 az=v/max(.00001,length(v));
 float streak=.47+n(az*8.+rad*5.)*.5+.26*n(az*51.+rad*7.)+.12*n(az*153.);
 vec3 ice=vec3(.78,.88,1.);
 vec3 glow=ice*.118*exp(-rad*5.);
 vec3 c=vec3(.0012);
 if(s>=190.|| (hit.y==0.&&p.y-height(p.xz)>.002*s)){
 float f=max(0.,x);
 float rays=streak*streak*exp(-f*17./streak);
 c+=smoothstep(-px,px,x)*(ice*(.59*rays+1.6*exp(-f*122.))+vec3(2.,1.46,1.)*exp(-f*643.));
 // First photosphere peeking around the limb.
 float bead=length(d-normalize(L+vec3(-.054,-.034,.022)));
 c+=vec3(1.,.77,.51)*contact*(14.*exp(-bead*125.)+1.3*exp(-bead*19.));
 c+=ice*.145*exp(-abs(x)*145.);
 c+=vec3(1,.73,.47)*1.7*exp(-length(v-vec2(-.054,-.035))*153.);
 }else{
 float e=max(.003,s*px*.76);
 vec3 X=vec3(e,0,0),Z=X.zyx,Y=X.yxz,N;
 float sh=1.,ao=1.;
 vec3 albedo=vec3(.94,.96,1.);
 float spec=.0;
 if(hit.y==0.){
 N=normalize(vec3(height((p-X).xz)-height((p+X).xz),2.*e,height((p-Z).xz)-height((p+Z).xz)));
 vec3 m=weatherRock(N,p,.145,e,.87);
 float g=grains(p.xz*.048,e*.048).g;
 albedo*=clamp(.22+.92*m.g+.54*g,.28,1.6)*(.77+.4*n(p.xz*.58));
 float stepD=e*2.7;
 for(int i=0;i<23;i++){
 vec3 q=p+L*stepD;
 float dif=q.y-height(q.xz);
 sh=min(sh,clamp(12.*(dif+e*.67)/stepD,0.,1.));
 stepD*=1.37;
 }
 if(castShip(p,L,36.,.011).y>0.)sh=0.;
 ao=(1.-.8*exp(-.64*dot(p.xz-base,p.xz-base)))*(.52+.48*N.y);
 }else{
 vec3 q=p;q.xz-=base;
 N=normalize(vec3(ship(q+X).x-ship(q-X).x,ship(q+Y).x-ship(q-Y).x,ship(q+Z).x-ship(q-Z).x));
 if(hit.y==2.){
 albedo=vec3(1.4,.59,.128);
 weatherRock(N,q,.52,e,3.);
 }else if(hit.y==3.)albedo=vec3(.072,.105,.18);
 else albedo=vec3(1.22);
 sh=castShip(p+N*.023,L,6.,.003).y>0.?0.:1.;
 ao=.52+.48*smoothstep(.1,1.8,p.y);
 spec=pow(max(0.,dot(reflect(d,N),L)),19.)*5.*sh+.48*pow(1.-abs(dot(d,N)),4.)+.26*max(0.,-reflect(d,N).y);
 }
 c=albedo*(ice*(.029+.056*max(0.,dot(N,normalize(vec3(-.53,.7,-.48)))))*ao+vec3(1.,.942,.86)*(.26+1.6*contact)*(.91*max(0.,dot(N,L))*sh+spec));
 c=mix(c,ice*.15,.34*smoothstep(22.,146.,s));
 if(iDebug==1)c=.5+.5*N;
 if(iDebug==2)c=vec3(sh);
 }
 c+=glow*(.43+.065*hazeGain); // optical glare only, no lunar atmosphere
 c*=1.-.16*dot(uv,uv);
 color=vec4(pow(max(vec3(0),1.-exp(-c*1.16)),vec3(.49))+.014*(siteHash(fragCoord)-.5),1.);
}
