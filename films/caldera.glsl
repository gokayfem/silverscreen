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

// The fracture field and vent are anchored in world space
const vec2 cone=vec2(2.4,20.);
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
 for(int i=0;i<6;i++){s+=a*n(p);p=mat2(1.72,1.21,-1.21,1.72)*p+7.13;a*=.51;}
 return s;
}
float vol(vec3 p){
 vec3 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 vec2 a=i.xy+i.z*vec2(19.,73.);
 return mix(n(a+fract(p.xy)),n(a+vec2(19.,73.)+fract(p.xy)),u.z);
}
float smoke(vec3 p){
 float v=0.,k=.53;
 for(int i=0;i<5;i++){v+=k*vol(p);p=p.yzx*2.07+vec3(17.,3.,7.);k*=.51;}
 return v;
}
vec2 channel(vec2 p){
 vec2 q=p-cone;
 float w=smoothstep(0.,9.,-q.y);
 float x=q.x+.12*(-q.y)+w*(1.03*sin(p.y*1.08)+1.54*sin(p.y*.47)+.38*sin(p.y*2.3));
 vec4 s=vec4(x,x+q.y*.258+.49*w*sin(1.18*p.y),
             x-q.y*.287+w*(1.31*sin(.7*p.y)-1.3),x+.39*(p.y-5.)+.27*sin(p.y*1.51));
 vec4 b=abs(s)-vec4(.18,.056,.094,.059);
 vec2 left=b.x<b.y?vec2(b.x,s.x):vec2(b.y,s.y);
 vec2 right=b.z<b.w?vec2(b.z,s.z):vec2(b.w,s.w);
 return left.x<right.x?left:right;
}
float flow(vec2 p){
 return channel(p).x+.45*(fb(p*1.74)-.51)+max(p.y-cone.y,0.);
}
// F2-F1 opens fine incandescent seams between rafts of chilled basalt.
vec2 clinker(vec2 p){
 vec2 cell=floor(p),local=fract(p);
 vec2 best=vec2(9.);
 float age=0.;
 for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
  vec2 k=vec2(i,j),seed=k+cell;
  vec2 r=k+.12+.76*vec2(hash(seed),hash(seed+41.))-local;
  float dist=dot(r,r);
  if(dist<best.x){
   best=vec2(dist,best.x);
   age=hash(seed+13.);
  }else best.y=min(best.y,dist);
 }
 return vec2(sqrt(best.y)-sqrt(best.x),age);
}
float ground(vec2 p){
 vec2 q=p-cone;
 float r=length(q);
 float d=flow(p);
 float rock=fb(p*1.21)-.5;
 float foothill=.45*n(p*.52)+.71*n(p*.19);
 float h=5.76*pow(max(0.,1.-r*.074),1.87);
 h-=max(0.,.81-r)*1.84;
 h+=smoothstep(2.,9.,r)*(.61*foothill-.31);
 h+=smoothstep(4.6,15.,abs(q.x))*(.58+2.47*fb(p*.31));
 h+=smoothstep(22.,40.,p.y)*(.23+3.51*fb(p*.14));
 h-=max(0.,length(p)-39.)*.36;
 h+=smoothstep(-.025,.63,d)*(.154+.64*rock+.18*(n(p*4.)-.5));
 h+=smoothstep(.46,1.89,d)*(.17+.92*(fb(p*.94)-.51));
 return h+.049*rock;
}
vec3 heat(float h){
 return vec3(2.6, .294,.013)*h+vec3(1.82,.72,.068)*h*h+vec3(.19,.27,.14)*pow(h,4.);
}
vec3 film(vec3 a){
 return pow(clamp((a*(2.51*a+.03))/(a*(2.43*a+.59)+.14),0.,1.),vec3(.45455));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 float grain=hash(fragCoord);
 // Continue the wind and plume while keeping the camera above the valley.
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.14+.67*travel,1.61-.34*travel,-2.+3.8*travel);
  bearing=vec2(.16-.13*travel,.12-.18*travel);
 }
 else if(shotIndex==1){
  ro=vec3(-.47+.74*travel,1.1-.07*travel,1.+2.*travel);
  bearing=vec2(-.04+.17*travel,-.25+.24*travel);
 }
 else if(shotIndex==2){
  ro=vec3(.39-.67*travel,1.3+.38*travel,2.9+.44*travel);
  bearing=vec2(.09+.1*travel,.19+.11*travel);
 }
 else {
  ro=vec3(-.29-.82*travel,1.57+.96*travel,2.-4.*travel);
  bearing=vec2(.17-.12*travel,.16-.21*travel);
 }
 float eruption=smoothstep(13.,16.5,filmTime)*(1.-smoothstep(17.,22.,filmTime));
 vec3 rd=normalize(vec3(uv+bearing,1.09));
 vec3 vent=vec3(cone.x,5.07,cone.y);
 float clouds=fb(rd.xz/max(.054,rd.y+.136)*1.42+vec2(.014*t,9.));
 vec3 haze=vec3(.115,.164,.26);
 vec3 c=mix(haze,vec3(.012,.025,.067),smoothstep(0.,.39,rd.y));
 c*=.39+1.26*clouds;
 float z=.044,id=0.;
 for(int i=0;i<156;i++){
  vec3 a=ro+z*rd;
  if(z>60.||a.y>7.4)break;
  float gap=a.y-ground(a.xz);
  if(gap<.00069*z||i==155){
   vec2 u=a.xz;
   vec2 e=vec2(max(.0013,z*1.04/iResolution.y),0.);
   vec2 hi=vec2(ground(u+e),ground(u+e.yx));
   vec2 lo=vec2(ground(u-e),ground(u-e.yx));
   vec2 g=hi-lo;
   // The normal stencil also distinguishes exposed edges from sheltered pits.
   float relief=clamp((4.*(a.y-gap)-dot(hi+lo,vec2(1.)))/e.x,-1.,1.);
   vec2 detail=vec2(18.73,-29.81)*fract(iSeed*.618034);
   vec2 rockUV=mat2(.89,.45,-.45,.89)*u+detail;
   float vein=n(rockUV*vec2(2.8,6.3));
   vec2 grit=rockUV*vec2(11.,16.);
   float rough=.29*vein+.39*n(grit)+.21*n(2.13*grit.yx)+.11*n(4.27*grit);
   float nearRock=1.-smoothstep(7.,21.,z);
   float d=flow(u)+nearRock*(.117*(rough-.5)+.058*(vein-.5));
   float wear=smoothstep(.0,.37,d);
   vec2 chips=vec2(fb(17.*(u+e)+detail)-fb(17.*(u-e)+detail),fb(17.*(u+e.yx)+detail)-fb(17.*(u-e.yx)+detail));
   g+=(.013+.043*wear+.026*nearRock*vein)*chips;
   vec3 N=normalize(vec3(-g.x,2.*e.x,-g.y));
   vec3 crustMap=vec3(.5,0.,.5);
 if(revised()){
 crustMap=weatherRock(N,a,.79,e.x,.91*wear);
 rough=clamp(rough+.52*(crustMap.r-.49)-.21*crustMap.g,0.,1.);
 }
float lava=1.-smoothstep(-e.x,e.x,d);
   id=1.+lava;
   vec3 L=vent+vec3(0,1.1,0)-a;
   float facing=dot(N,normalize(L));
   float oxide=smoothstep(.52,.84,vein+.31*(rough-.5))*nearRock;
   c=mix(vec3(.026,.038,.071),vec3(.058,.045,.046),oxide)*(.11+.84*N.y)*(.21+rough);
   c+=vec3(.011,.016,.024)*pow(max(dot(reflect(rd,N),normalize(vec3(-.79,.37,.81))),0.),14.);
   c+=vec3(.39,.063,.012)*max(0.,facing)/(1.+.086*dot(L,L));
   float side=channel(u).y;
   // Cross-channel direction follows the bend, so only exposed facets catch firelight.
   float bend=clamp((channel(u+vec2(0.,.018)).y-side)/.018,-3.,3.);
   vec2 inward=-sign(side)*normalize(vec2(1.,bend));
   vec3 toFire=normalize(vec3(inward.x,-.23*wear,inward.y));
   float bounce=max(0.,dot(N,toFire));
   float glint=pow(max(0.,dot(reflect(rd,N),toFire)),12.);
   float proximity=exp(-max(d,0.)*4.8);
   c*=.64+.56*smoothstep(.29,.68,rough);
   c+=vec3(.88,.125,.012)*proximity*(.063+.94*bounce)*(.31+rough);
   c+=vec3(1.18,.35,.056)*proximity*(.045*proximity+glint)*(.25+rough);
   c*=1.+nearRock*(.43*relief+.24*(vein-.5));
   if(revised()){
 c*=max(.21,1.+.72*(crustMap.r-.45)-.81*crustMap.g);
 c+=vec3(1.17,.18,.014)*crustMap.g*exp(-max(.0,d)*10.)*nearRock;
 }
if(lava>0.){
    // Slow margins drag the skin into folds. Bound shear so it never winds up.
    float core=smoothstep(-.024,.143,-d);
    vec2 f=vec2(side,u.y+.235*t-.12*(1.-core));
    float fold=fb(f*vec2(6.,3.));
    vec2 p=f*vec2(10.3,7.2)+vec2(.83*fold,1.52*fold+.43*rough)+detail;
    vec2 plate=clinker(p);
    float aa=min(.29,6.*e.x);
    float crack=1.-smoothstep(.025,.116+aa,plate.x);
    float chill=.54*plate.y+.46*fold+.19*(.5-core)+nearRock*(.079+.23*(rough-.5));
    float skin=smoothstep(.39-aa*.36,.58+aa*.36,chill);
    float fissure=crack*smoothstep(.24,.58,fold)*(1.-aa*2.);
    float molten=mix(.52+.75*fold,.004+.037*fold,skin*(1.-fissure));
    float front=filmTime-17.-.47*(cone.y-u.y);
    molten*=(.52+.62*core)*( .76+1.4*exp(-.38*front*front));
    c=mix(c,c*.18+heat(molten),lava);
   }
   float scatter=exp(-max(a.y,0.)*.55)*fb(u*.21+vec2(-.058*t,0.));
   vec3 fog=mix(haze*.82,vec3(.192,.079,.089),exp(-abs(d)*1.36));
   c=mix(c,fog,1.-exp(-z*(.008+.033*scatter+.014*smoothstep(19.,38.,z))));
   c=mix(c,haze*(.39+1.26*clouds),smoothstep(46.,60.,z));
   break;
  }
  z+=max(.00079*z,gap*.364);
 }
 float endZ=id==0.?60.:z;
 // Turbulent ash entrained by the vent and illuminated from within
 float center=(vent.z-ro.z)/rd.z;
 vec3 ray=ro+rd*center-vent;
 if(ray.y>-.87&&abs(ray.x)<25.){
  float trans=1.;
  vec3 scattering=vec3(0.);
  for(int j=0;j<51;j++){
   float s=center-5.1+(float(j)+.59*grain+.21)*.196;
   if(s>endZ||trans<.023)break;
   vec3 q=ro+s*rd-vent;
   float y=max(q.y,0.);
   vec3 b=q;
   b.x+=.138*y*y;
   float radius=length(b.xz);
   float width=(.45+.67*y)*(1.+.56*eruption);
   if(radius>width*1.83||q.y<-.41)continue;
   vec3 seed=(mix(q,b,.34)-vec3(-.56*t,1.12*t,0.))*1.29;
   vec3 eddy=vec3(vol(seed*.65+13.),vol(seed.zxy*.92+34.),vol(seed.yxz*.77+24.))-.5;
   float a=smoke(seed+1.31*eddy);
   float ash=smoke(seed*.67+vec3(.32,-.66,.1)+eddy);
   float dens=sat(.33+4.05*(a-.46)-.65*radius/width)*(1.-smoothstep(1.1,1.83,radius/width));
   // Estimate light extinction through the plume using the coarse ash field.
   float soot=smoothstep(.32,.69,ash);
   float alpha=1.-exp(-dens*(.59+.84*soot));
   float shadow=exp(-(.24+1.82*soot)*(.32+dens)*min(y*.49+radius*.37,2.));
   float h=(.73+.88*a)*exp(-y*.65-radius*.99)*(.31+1.14*shadow);
   h+=1.53*smoothstep(.37,.69,a-.31*eddy.y)*exp(-radius*1.94-y*.59)*(.43+.72*shadow);
   float rim=smoothstep(.25,1.33,radius/width+.67*eddy.x);
   vec3 light=heat(h*(1.02+2.8*eruption))+vec3(.057,.082,.146)*(.15+.76*rim)*exp(-1.8*soot-.78*dens);
   scattering+=trans*alpha*light;
   trans*=1.-alpha;
  }
  c=c*trans+scattering;
  float burst=length(ray.xy*vec2(1.,.78));
  c+=vec3(1.24,.192,.013)*exp(-1.34*burst)*smoothstep(-.94,.21,ray.y)*(.36+.64*trans);
  // Ballistic ejecta
  if(abs(ray.x)<4.){
   for(int j=0;j<108;j++){
    float k=float(j);
    float age=fract(t*.37+hash(vec2(k,3.)));
    vec3 v=vec3(hash(vec2(k,9.))-.5,hash(vec2(k,8.)),hash(vec2(k,10.))-.5);
    vec3 q=vent+vec3(6.*v.x,4.+(6.4+5.2*eruption)*v.y,5.*v.z)*age-vec3(0,14.,0)*age*age;
    float depth=dot(q-ro,rd);
    vec3 b=q-ro-rd*depth;
    float size=.011+.023*hash(vec2(k,24.));
    if(depth<endZ)c+=heat(.78+1.08*eruption)*exp(-dot(b,b)/(size*size))*exp(-age*1.52)
                    *mix(trans,1.,smoothstep(-.65,.74,center-depth));
   }
  }
 }
 c=film(c*(1.17-.31*dot(uv,uv)))+.023*(grain-.5);
 if(iDebug==1)c=vec3(sqrt(endZ/60.));
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
