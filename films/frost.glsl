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
// Kilometres. Steep buttresses run down to a sinuous U-shaped trough.
float heightF(vec2 p,int lod){
 vec2 v=p-vec2(1.25,6.8);
 float h=4.28-max(length(v)*.73,max(-v.x*.88-.44*v.y,.96*v.x-.36*v.y));
 h=max(h,3.79-length((v-vec2(1.77,.79))*vec2(.65,.96)));
 float trough=abs(p.x+1.61-.88*sin(.68*p.y));
 float apron=.32+min(2.02,.53*trough)+.42*sin(p.y*1.86+sin(p.x));
 apron-=1.72*(1.-smoothstep(3.,6.9,p.y));
 float nearRidge=2.12-abs(p.y-2.66+.62*p.x)*.86-.75*abs(p.x-1.14);
 float back=2.17+.84*sin(p.x*.97+p.y*.87)+.46*cos(.61*p.x-1.01*p.y);
 h=max(max(nearRidge,apron),max(h,back-1.21*max(0.,10.-p.y)));
 vec2 q=p*vec2(.78,.59)+4.31+.082*sin(p.yx*4.4+p.xy*1.85);
 float a=.56,w=1.,s=0.;
 for(int i=0;i<11;i++){
  if(i>=lod)break;
  float b=1.-abs(n(q)*2.-1.);
  s+=a*w*(b-.645);
  w=.36+.64*sat(1.64*b);
  q=R*q*2.087+7.68;
  a*=.509;
 }
 return h+s*mix(.22,1.,smoothstep(.23,1.9,h));
}
vec3 normalF(vec2 u,float d,int lod){
 vec2 e=vec2(d,0.);
 return normalize(vec3(heightF(u-e.xy,lod)-heightF(u+e.xy,lod),2.*d,heightF(u-e.yx,lod)-heightF(u+e.yx,lod)));
}
// Interpolate two noise slices to retain parallax within the cloud layer.
float cloudNoise(vec3 p){
 vec2 q=p.xz+floor(p.y)*vec2(17.,41.);
 float f=fract(p.y);
 return mix(n(q),n(q+vec2(17.,41.)),f*f*(3.-2.*f));
}
float billow(vec3 p,int bands){
 float a=.514,v=0.;
 for(int k=0;k<5;k++){
  if(k>=bands)break;
  v+=a*cloudNoise(p);
  p.xz=R*p.xz;
  p=p*2.19+11.3;
  a*=.498;
 }
 // Replace unresolved bands by their mean on the light ray.
 return v+max(0.,a-.0157);
}
float density(vec3 p,int bands){
 float v=billow(p*vec3(2.45,3.3,2.45),bands);
 return .48+v*.92-.62*p.y-.14*abs(p.x+1.91-.78*sin(.84*p.z));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 vec2 weather=fract(iSeed*vec2(.618034,.414214))*16.;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.22+.96*travel,2.18+.71*travel,-.84+1.06*travel);
  bearing=vec2(.21-.12*travel,-.22+.23*travel);
 }
 else if(shotIndex==1){
  ro=vec3(1.88-1.09*travel,2.55+.39*travel,.32+.98*travel);
  bearing=vec2(-.21+.13*travel,-.18+.25*travel);
 }
 else if(shotIndex==2){
  ro=vec3(-.35+.86*travel,3.24+.59*travel,1.48+.37*travel);
  bearing=vec2(.31-.21*travel,.21-.11*travel);
 }
 else {
  ro=vec3(.6+.9*travel,3.66-.49*travel,.71-1.74*travel);
  bearing=vec2(.02-.11*travel,.03-.11*travel);
 }
 vec3 rd=normalize(vec3(uv+bearing,1.21));
 vec3 sun=normalize(vec3(-.96,.13+.26*smoothstep(8.,27.,filmTime),.47));
 float glow=pow(sat(dot(rd,sun)),4.);
 vec3 haze=vec3(.55,.657,.84)+vec3(.48,.218,.045)*glow;
 float sky=fb(rd.xy*vec2(3.,15.)+vec2(.009*t,2.)+weather);
 vec3 c=mix(vec3(1.,.762,.594),vec3(.127,.312,.553),smoothstep(-.086,.32,rd.y));
 c+=smoothstep(.42,.78,sky)*vec3(.34,.238,.16)*smoothstep(.012,.19,rd.y);
 c+=vec3(.56,.295,.082)*glow;
 float depth=1.,id=0.;
 float dist=.29;
 for(int i=0;i<142;i++){
  vec3 a=ro+dist*rd;
  if(dist>26.||a.y>5.1)break;
  float d=a.y-heightF(a.xz,8);
  if(d<.00045*dist){
   for(int j=0;j<4;j++){
    dist+=(a.y-heightF(a.xz,10))*.337;
    a=ro+dist*rd;
   }
   vec2 u=a.xz;
   float eps=max(.00042,1.24*dist/iResolution.y);
   vec3 N=normalF(u,eps,11);
   vec3 slope=normalF(u,.023,7);
   vec3 rockMap=vec3(.5,0.,.5);
 if(revised())rockMap=weatherRock(N,a,1.46,eps,.88);
float shadow=1.,occ=0.;
   float l=.012;
   for(int j=0;j<21;j++){
    float diff=a.y+l*sun.y-heightF(u+sun.xz*l,7);
    shadow=min(shadow,smoothstep(-.041,.041,(diff+.006+.24*eps)/l));
    occ=max(occ,-diff/l);
    l*=1.38;
   }
   // Dipping beds intersect the cliff in world space. A slower fold
   // changes their pitch while fine fractures break up each outcrop.
   float fold=n(2.8*u+weather);
   float bed=a.y+.31*a.x-.13*a.z+.113*fold+.014*n(17.*u);
   float strike=dot(u,vec2(.91,.41));
   // Fade subpixel bedding to its mean, especially at grazing angles.
   float footprint=eps/max(.55,abs(dot(rd,slope)));
   vec2 layer=vec2(9.*strike,38.*bed)+weather;
   float strata=.5,bandWeight=.51,freq=32.;
   for(int k=0;k<4;k++){
    float filterWeight=1.-smoothstep(.38,1.45,footprint*freq);
    strata+=bandWeight*filterWeight*(n(layer)-.5);
    layer=R*layer*2.11+14.75;
    freq*=2.11;
    bandWeight*=.5;
   }
   float detail=1.-smoothstep(.004,.018,footprint);
   float seam=n(vec2(18.*strike,76.*bed+1.7*strata)+weather);
   float ledge=detail*smoothstep(.63,.86,seam);
   float fracture=n(vec2(33.*strike-4.*bed,5.*bed)+weather);
   float joints=(1.-smoothstep(.008,.03,footprint))*smoothstep(.67,.87,fracture);
   float rock=(.023+.172*strata*strata)*(1.-.37*ledge)*(1.-.36*joints);
   vec3 stone=rock*mix(vec3(.79,.847,.93),vec3(1.05,.888,.73),fold);

   // Westerly wind scours exposed ribs and packs snow into their lee.
   vec2 wind=vec2(.954,.3);
   vec2 drift=vec2(dot(u,wind),dot(u,vec2(-wind.y,wind.x)));
   float flutes=n(drift*vec2(7.,43.)+fold*3.+weather);
   float shelter=dot(slope.xz,wind);
   float cover=.64*slope.y+.36*N.y+(a.y-2.43)*.126;
   cover+=.062*shelter+.232*(strata-.5)+.166*(flutes-.5)+.052*ledge;
   // Snow catches on upward-facing steps along the exposed rock margin.
   float shelf=smoothstep(.02,.31,N.y-slope.y);
   cover+=shelf*(.043+.057*ledge)+.03*joints*sat(shelter);
   float snow=smoothstep(.588,.75,cover);
   if(revised()){
   stone*=clamp(.88+1.28*(rockMap.r-.42)-.71*rockMap.g+.43*(rockMap.b-.5),.31,1.49);
   snow=smoothstep(.53,.79,cover+.32*(rockMap.r-.48)-.091*rockMap.g+.056*(rockMap.b-.5));
 }
float lip=4.*snow*(1.-snow)*shelf;
   vec3 albedo=mix(stone,vec3(.85,.931,1.)*(.947+.106*flutes),snow);
   vec3 surface=normalize(mix(N,slope,.29*snow*snow)+vec3(0.,.16*lip,0.));
   float openness=1.-.61*sat(occ);
   float ambient=(.17+.24*slope.y+.14*surface.y-.105*slope.z)*openness;
   vec3 light=vec3(.255,.438,.85)*ambient;
   // The illuminated snowfield below returns warm light into cliff faces.
   float bounce=(1.-.68*surface.y)*sat(.52-.46*slope.x)*openness;
   light+=vec3(.186,.118,.092)*bounce*(.54+.46*snow);
   float diffuse=max(dot(surface,sun),0.);
   float wrap=sat((dot(surface,sun)+.23)/.23);
   light+=vec3(2.69,1.162,.539)*shadow*(diffuse+.065*snow*wrap);
   c=sqrt(albedo*light);
   float fog=1.-exp(-.034*dist*exp(-.79*(a.y-2.)));
   float horizon=max(0.,dist-7.2);
   fog=1.-(1.-fog)*exp(-.137*horizon*smoothstep(0.,3.,horizon));
   c=mix(c,haze,fog);
   id=1.+snow;depth=dist*.04;
   break;
  }
  dist+=max(.00056*dist,.337*d);
 }
 // Wind-driven inversion confined below the high passes
 if(rd.y<-.037){
  float nearD=(ro.y-1.98)/-rd.y,farD=min(dist,(ro.y-.72)/-rd.y);
  if(farD>nearD){
   float stepSize=.075;
   vec3 sum=vec3(0.);
   float transmission=1.;
   for(int k=0;k<69;k++){
    float s=nearD+float(k)*stepSize;
    if(s>=farD)break;
    float ds=min(stepSize,farD-s);
    vec3 p=ro+rd*(s+(.18+.64*hashF(fragCoord))*ds);
    p.xz+=.19*weather-vec2(.028*t,0.);
    float d=density(p,5);
    if(d>0.){
     float a=1.-exp(-d*ds*19.);
     float closeD=density(p+.126*sun,3);
     float farDensity=density(p+.365*sun,2);
     float optical=2.2*d+4.6*max(0.,closeD)+5.2*max(0.,farDensity);
     float sunlit=exp(-optical)*sat(.53+3.4*(d-closeD));
     vec3 l=mix(vec3(.383,.49,.673),vec3(1.29,1.078,.842),sunlit);
     sum+=transmission*a*l;
     transmission*=1.-a;
     if(transmission<.013)break;
    }
   }
   c=sum+transmission*c;
  }
 }
 // A thin, wind-sheared plume drawn from the summit crest.
 vec3 crest=ro+rd*((6.8-ro.z)/rd.z)-vec3(1.25,4.28,6.8);
 if(abs(crest.y)<.61 && abs(crest.x)<2.){
  float gust=smoothstep(13.,16.,filmTime-2.*crest.x)*(1.-smoothstep(17.,21.,filmTime-2.*crest.x));
  vec2 advect=crest.xy-vec2(.21*t+.58*smoothstep(13.,21.,filmTime),.09*gust);
  float f=fb(advect*vec2(4.8,18.)+weather);
  float width=.038+.116*gust+.18*abs(crest.x);
  float plume=exp(-abs(crest.y+.044+.092*crest.x+.14*(f-.5))/width);
  plume*=smoothstep(-.08,.17,crest.x)*(1.-smoothstep(.09,1.45,crest.x));
  float lift=crest.y-.066-.062*crest.x+.121*crest.x*crest.x;
  float wisps=n(vec2(3.1*advect.x,32.*lift+2.*f)+weather);
  float veil=exp(-abs(lift+.115*(f-.5))/(.024+.072*abs(crest.x)));
  veil*=smoothstep(-.05,.16,crest.x)*(1.-smoothstep(.24,1.36,crest.x));
  float scatter=(.39+1.64*gust)*plume*smoothstep(.21,.78,f)+.41*veil*wisps;
  c=mix(c,vec3(1.23,1.12,.997),sat(scatter)*smoothstep(5.3,6.8,dist));
 }

 c+=glow*vec3(.19,.091,.038);
 c*=1.08-.153*dot(uv,uv);
 c-=.49*max(vec3(0.),c-.84);
 c+=.021*(hashF(fragCoord)-.5);
 if(iDebug==1)c=vec3(depth);
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
