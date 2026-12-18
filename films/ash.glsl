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

// After the Biscuit Fire
float sat(float a){return clamp(a,0.,1.);}
float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),u.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),u.x),u.y);
}
float fb(vec2 p){
 float r=0.,a=.52;
 for(int j=0;j<6;j++){r+=a*n(p);p=mat2(1.7,-1.22,1.22,1.7)*p+5.;a*=.49;}
 return r;
}
float slope(vec2 p){
 return -.24*p.y+.25*p.x+.088*abs(p.x)+2.2*sin(.074*p.x+.046*p.y)+5.1*(n(.041*p+8.)-.5)+.48*n(p*.39)+.14*n(1.54*p);
}
float lightAt(vec2 p){
 p.x-=.43*filmTime;
 return smoothstep(.28,.63,.7*n(p*.146)+.3*n(vec2(p.x*.23+p.y*1.42,p.y*.24)));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.x;
 float time=iTime-4.,seed=iSeed*.35;
 float uShot=shotProgress;
 
 vec3 eye;vec2 look;
 if(shotIndex==0){eye=vec3(-3.+4.*uShot,10.,0.);look=vec2(.12-.17*uShot,-.14);}
 else if(shotIndex==1){eye=vec3(3.-3.*uShot,9.+1.*uShot,1.);look=vec2(.37-.12*uShot,-.21);}
 else if(shotIndex==2){eye=vec3(-1.-4.*uShot,10.,-.2);look=vec2(-.33-.26*uShot,-.068+.16*uShot);}
 else {eye=vec3(-4.+6.*uShot,9.+3.*uShot,-1.);look=vec2(-.36+.37*uShot,-.052-.13*uShot);}
 vec2 ray=uv*1.46+look;
 
 vec2 sky=ray+vec2(seed,.0);
 float glow=(.32+1.1*smoothstep(12.,20.,filmTime))*exp(-2.95*length((ray-vec2(-.79,.142))*vec2(.88,1.3)));
 float vapor=fb(sky*vec2(3.,10.)+vec2(.002*time,0.));
 vec3 air=mix(vec3(.57,.68,.76),vec3(1.33,.96,.61),glow);
 vec3 c=mix(air,vec3(.24,.41,.55),sat(ray.y*2.9))+.36*vapor+glow*vec3(.72,.42,.19);
 for(int j=0;j<5;j++){
  float f=float(j);
  vec2 m=vec2(ray.x*(1.7+f*.54)+eye.x*.002*f+seed*.02,23.*f+4.);
  float ridge=.228-.132*f+.31*(fb(m)-.51)+.068*cos(4.7*ray.x+2.6*f);
  ridge+=(n(m*127.)-.5)*(.003+.002*f);
  float h=ridge-ray.y;
  if(h>0.){
   float rock=fb(m*vec2(4.,1.)-vec2(ray.y*3.,ray.y*13.));
   vec3 fir=vec3(.062,.118,.146)+vec3(.24,.22,.2)*rock*rock;
   fir+=vec3(.47,.4,.34)*smoothstep(.6,.8,rock-h*.82-f*.052);
   c=mix(fir,air+.23*glow,sat(.81-.143*f+.24*fb(vec2(ray.x*5.+ray.y*3.,ray.y*21.+.2*ray.x)+f*7.)+.28*smoothstep(.0,.15,.228-.132*f+.068*cos(4.7*ray.x+2.6*f)-ray.y+.035*(rock-.5))));
  }
 }
 // Traverse the talus before compositing the stands, to keep the foot
 // of every stem buried in the correct fold of the hillside.
 float limit=240.;
 for(int j=0;j<124;j++){
  float t=float(j),d=6.+.265*t+.0128*t*t;
  vec3 hit=eye+vec3(ray,1.)*d;
  vec2 p=hit.xz;
  float ground=slope(p);
  if(hit.y>ground+.56)continue;
  float grit=grains(p*.087,d*.00012).r;
  if(hit.y>ground+.31+.23*grit)continue;
  float lo=d-(.265+.0256*t),hi=d;
  for(int l=0;l<10;l++){
   float mid=.5*(lo+hi);
   vec3 point=eye+vec3(ray,1.)*mid;
   float surf=slope(point.xz)+.31+.23*grains(point.xz*.087,mid*.00012).r;
   if(point.y>surf)lo=mid;else hi=mid;
  }
  d=hi;
  limit=d;
  p=eye.xz+vec2(ray.x,1.)*limit;
  ground=slope(p);
  vec3 pebbles=grains(p*.11,d*.000105);
  grit=pebbles.r;
  vec3 N=normalize(vec3(ground-slope(p+vec2(.38,0)),.38,ground-slope(p+vec2(0,.38))));
  float lambert=sat(dot(N,normalize(vec3(-.85,.39,.45))));
  float meadow=fb(p*.21);
  float shade=.12+.88*lightAt(p*.48);
  vec3 soil=mix(vec3(.135,.154,.079),vec3(.51,.42,.215),meadow);
  soil*=vec3(.39,.51,.61)+vec3(1.55,1.32,.81)*lambert*shade;
  float moss=fb(p*2.6);
  soil*=.12+.8*grit+.68*moss;
  soil=mix(soil,vec3(.102,.147,.058)*(.33+1.75*shade)*(.37+1.3*grit),smoothstep(.42,.69,moss));
  soil*=.53+.86*pebbles.b+.42*(n(p*10.)-.42);
  soil+=vec3(.31,.21,.084)*smoothstep(.61,.79,grit)*shade;
  c=scatterAir(mix(soil,air*.74,1.-exp(-d*.008)),eye,vec3(ray,1.),d,vec3(-.79,.142,1.),vec3(.48,.57,.655),vec3(.41,.262,.134),vec4(3.,7.8,.0095,11.));
  break;
 }
 for(int j=67;j>=0;j--){
  float row=float(j);
  float z=9.+1.61*row+.023*row*row+siteHash(vec2(row,seed+9.))*1.39;
  float d=z-eye.z,px=d*1.46/iResolution.x;
  float pitch=2.81+.032*z;
  if(d>limit+pitch*1.24)continue;
  vec2 p=eye.xy+ray*d;
  float g=slope(vec2(p.x,z));
  if(p.y>g+24.||p.y<g-pitch)continue;
  float fog=1.-exp(-d*(.006+.004*n(vec2(p.x*.066,z*.09))) - .47*smoothstep(48.,135.,d)*smoothstep(.3,.82,n(vec2(p.x*.054+.016*p.y,z*.056))));
  vec3 mist=air*.79+vec3(.42,.26,.13)*glow;
  if(d<82.&&p.y<g+3.26&&p.y>g-2.5){
   for(int m=0;m<10;m++){
    float depth=d-(.18+.0046*d)*(float(m)+.47*siteHash(vec2(row,float(m)))),xx=eye.x+ray.x*depth; if(depth>limit)continue;
    vec2 loc=vec2(xx,eye.z+depth);
    float y=eye.y+ray.y*depth-slope(loc);
    if(y<.19||y>1.41)continue;
    float sun=lightAt(loc*.48);
    float patchiness=n(.41*loc+seed)+.35*n(1.85*loc);
    float u=xx*3.3+siteHash(vec2(row,float(m)));
    vec2 id=vec2(floor(u),row*5.+float(m)+seed);
    float a=siteHash(id),b=siteHash(id+18.);
    float offset=(fract(u)-.25-.5*a)*.304;
    float fleck=n(vec2(offset*86.,y*72.)+a*71.);
    float top=.54+.51*b+.24*patchiness;
    float arch=abs(offset+.028*sin(y*5.+row))*(2.2+b);
    float frond=smoothstep(.26,.66,n(vec2(y*37.+arch*13.,a*49.)));
    float alpha=sat(.5+(top-y-arch*.72+.135*frond)/px)*frond;
    vec3 leaf=mix(vec3(.047,.083,.053),vec3(.47,.41,.11),sun)*(.39+.9*fleck);
    if(patchiness>.864&&a>.28){
     float t=(top+.218-y)/.242;
     float rad=.006;
     if(t<1.&&t>0.){
      rad+=.054*sqrt(t)*fleck;
      leaf=mix(vec3(.298,.093,.139),vec3(.91,.427,.431),sun*fleck+.16*b);
     }
     if(t>0.)alpha=max(alpha,sat(.5+(rad-abs(offset-.047*sin(3.*y+a*11.)))/px)*sat(2.*rad/px));
    }
    c=mix(c,scatterAir(mix(leaf*smoothstep(.18,.77,y),mist,fog),eye,vec3(ray,1.),d,vec3(-.79,.142,1.),vec3(.48,.57,.655),vec3(.41,.262,.134),vec4(3.,7.8,.0095,11.)),alpha);
   }
  }
  for(int k=-1;k<=1;k++){
   vec2 cell=vec2(floor(p.x/pitch)+float(k),row+seed);
   float a=siteHash(cell+13.),b=siteHash(cell+7.),e=siteHash(cell+33.);
   float root=(cell.x+.055+.89*a)*pitch;
   vec2 pos=vec2(root,z);
   float x=p.x-root,y=p.y-slope(pos);
   float cover=n(pos*.061+seed*.1);
   float height=(.63+1.61*e)*pitch*(.46+1.46*cover);
   height*=.51+.49*smoothstep(19.,53.,d);
   bool burnt=b>.862&&d>22.&&mod(row,2.)<1.;
   if(burnt)height=4.+13.*e;
   float sun=lightAt(pos*.48)*.75+.25*smoothstep(.29,.68,.67*n(pos*.054)+.33*n(vec2(pos.x*.094+pos.y*.237,pos.y*.12)));
   if(abs(d-limit)<pitch*1.24){
    vec2 q=eye.xz+vec2(ray.x,1.)*limit-pos;
    float shadow=length(vec2(q.y+.47*q.x,q.x*.135));
    c*=1.-.35*(1.-smoothstep(.57,1.18,abs(d-limit)/pitch))*(1.-smoothstep(.0,.19*height,shadow))*smoothstep(-.36,.21,q.x);
    c*=.72+.28*smoothstep(.0,.17*height,length(q));
   }
   if(y<-.11*height||y>height||abs(x)>.94*pitch)continue;
   if(!burnt){
    bool brush=b<.34||cover<.31;
    float size=brush?min(height*.53,2.6):height;
    float v=y/size+.074;
    float u=x/size/(brush?.93:.438);
    if(abs(u)>.5||v>1.)continue;
    vec4 tree;
    if(brush)tree=stand(deciduous,vec2(.5+u,v),floor(8.*a),px/size);
    else tree=stand(evergreen,vec2(.5+u,v),floor(8.*a),px/size);
    float lit=sat(v*.87-u*.89+.06);
    float exposure=.14+.86*sun;
    vec3 needles=vec3(.023,.051,.048)+tree.rgb*vec3(.39,.49,.41);
    vec3 tips=brush?vec3(.83,.69,.211):vec3(.52,.46,.188);
    needles+=tips*lit*exposure*(.13+1.92*tree.g)*(.64+.53*b);
    needles+=vec3(.72,.51,.19)*pow(lit,4.)*exposure*(.07+.65*tree.g);
    needles*=.33+.76*smoothstep(.01,.82,v);
    c=mix(c,scatterAir(mix(needles,mist,fog),eye,vec3(ray,1.),d,vec3(-.79,.142,1.),vec3(.48,.57,.655),vec3(.41,.262,.134),vec4(3.,7.8,.0095,11.)),tree.a);
    continue;
   }
   float v=y/height;
   x+=y*(a-.49)*.168+.067*sin(y*.68+e*22.)+.021*sin(y*1.79+a*8.);
   float r=(.108+.114*a+.094*e)*(1.-.71*v)*(1.+.68*exp(-2.4*max(0.,y)));
   float grain=n(vec2(x*103.+a*337.,y*1.92));
   r+=.036*(grain-.48);
   float sd=max(abs(x)-r,y-height+.61*(n(vec2(x*39.,a))-.53)+x*.83);
   float bark=1.;
   if(v>.14&&abs(x)<2.16){
    float u=abs(x);
    for(int l=0;l<9;l++){
     vec2 id=vec2(float(l)+sign(x)*84.,e*328.);
     float branch=siteHash(id),bend=siteHash(id+7.);
     float reach=.08+1.89*branch*branch;
     float t=y-height*(.19+.77*siteHash(id+13.))-u*(bend-.38)*1.08+.12*(n(vec2(7.*u,branch))-.5)+u*u*(branch-.74)*.31;
     float twig=abs(t)-(.031+.046*bend)*(1.-.88*u/reach);
     if(u>reach*.44)twig=min(twig,abs(t-(u-reach*.44)*(.76-bend*1.51))-.017);
     float bd=max(twig,u-reach);
     if(bd<sd){sd=bd;bark=0.;}
    }
   }
   if(sd>px)continue;
   float edge=sat(.5-sd/px);
   float silver=smoothstep(.29,.71,.52*grain+.48*n(vec2(x*12.,y*.62)+a*27.)+.17*v);
   float rim=pow(sat(-x/max(.01,r)+.23),2.);
   vec3 wood=vec3(.059,.062,.059)+bark*(vec3(.18,.194,.182)*silver+vec3(.86,.626,.318)*rim*(.23+.75*silver)*(.45+.55*sun));
   wood*=.34+.66*smoothstep(.0,1.55,y);
   c=mix(c,scatterAir(mix(wood,mist,fog),eye,vec3(ray,1.),d,vec3(-.79,.142,1.),vec3(.48,.57,.655),vec3(.41,.262,.134),vec4(3.,7.8,.0095,11.)),edge);
  }
 }
 // A gust carries loosened ash through the backlight.
 float gust=smoothstep(6.,16.,filmTime)*(1.-smoothstep(20.,29.,filmTime));
 for(int j=0;j<3;j++){
  float z=7.+float(j)*5.;
  vec2 q=(eye.xy+ray*(z-eye.z)-vec2(.63,-.28)*filmTime)*.62;
  vec2 cell=floor(q);
  float h=siteHash(cell+z);
  vec2 local=fract(q)-.5-.27*sin(vec2(38.,72.)*h+filmTime*vec2(1.7,.42));
  float radius=length(local*vec2(.65,1.25));
  float aaDust=.62*(z-eye.z)*1.46/iResolution.x;
  float coverage=1.-smoothstep(.009,.016+aaDust,radius);
  c=mix(c,vec3(.116,.081,.044)+glow*vec3(1.39,1.15,.74)*h,coverage*gust*step(.73,h)*.66);
 }
 c*=1.09-.67*dot(uv,uv);
 c-=.71*max(c-.837,vec3(0.));
 c+=.016*(siteHash(fragCoord)-.5);
 color=vec4(c,1.);
}


