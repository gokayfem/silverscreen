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



float marshN(vec2 p){

 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);

 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),f.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),f.x),f.y);

}

float marshTex(vec2 p,float px){

 return textureLod(geology,p,clamp(log2(max(1.,px*1024.)),0.,8.)).r;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 float t=iTime-4.;

 // Drop to the reflection for a pair of expanding wakes, then rise into the shafts.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 eye=shotIndex==0?vec3(-.9+1.2*beat,1.65-.54*beat,-2.+3.*beat):
 shotIndex==1?vec3(-2.+1.9*beat,.81,1.+1.7*beat):
 shotIndex==2?vec3(1.+.83*beat,.65+.59*beat,2.+1.3*beat):
 vec3(.8-1.7*beat,1.6+.8*beat,.6-2.8*beat);
 vec3 aim=shotIndex==1?vec3(.8,.25,6.5):shotIndex==2?vec3(4.,1.+2.*beat,12.):vec3(.3,2.8,15.);
 vec3 look=normalize(aim-eye),side=normalize(cross(vec3(0,1,0),look));
 vec3 ray=normalize(look*1.14+side*uv.x+cross(look,side)*uv.y);
 float wt=eye.y/max(.0001,-ray.y);

 vec3 w=eye+ray*wt;

 float variance=0.;

 vec3 bounce=ray;

 if(wt<90.){

  vec3 normal=seaNormal(w.xz*2.,wt*1.7/iResolution.y,variance);

  normal=normalize(vec3(.088*normal.x,1.,.088*normal.z));

  for(int j=0;j<2;j++){
   vec2 delta=w.xz-vec2(.76,6.62)-float(j)*vec2(.86,1.71);
   float age=filmTime-8.5-6.4*float(j);
   float ring=length(delta)-age*.63;
   normal.xz+=delta/max(.04,length(delta))*.12*sin(19.*ring)*exp(-3.4*abs(ring)-.26*abs(age))*smoothstep(0.,.35,age);
  }
  bounce=reflect(ray,normalize(normal));

  bounce.y=max(.0001,bounce.y);

 }

 vec3 light=vec3(1.,.68,.31);

 vec3 col=vec3(.62,.69,.56)+light*1.8*exp(-4.*length(bounce.xy/bounce.z-vec2(.39,.23)));

 float farZ=78.;

 float depth=78.;

 for(int j=17;j>=0;j--){

  float k=float(j);

  float z=5.3+3.4*k+.028*k*k+.27*sin(ray.x*9.+k*5.)+.22*marshN(vec2(ray.x*29.,k));

  bool wet=w.z<z;

  vec3 p=wet?w+bounce*((z-w.z)/bounce.z):eye+ray*((z-eye.z)/ray.z);

  float px=(z-eye.z)/iResolution.y;

  float cell=floor((p.x+5.)/10.+siteHash(vec2(k,8.)));

  vec2 id=vec2(cell+iSeed*.031,k);

  float h=siteHash(id+12.);

  float x=(cell-siteHash(vec2(k,8.)))*10.+(h-.5)*3.;

  float s=.45+.64*siteHash(id+2.);

  if(j<4){

   x=j==0?-4.25:j==1?6.53:j==2?-3.84:1.07;

   s=j==0?1.47:j==1?1.27:j==2?.88:.72;

  }

  vec2 a=vec2(p.x-x,p.y)/s;

  float e=px/s;

  float y=max(0.,a.y);

  float u=a.x-.15*sin(y*.98+h*13.)-.13*(h-.5)*y;

  float r=abs(u);

  float g=marshTex(a*vec2(.41,.077),e*.3);

  float low=exp(-1.47*y);

  float rad=.43+.19*h+.12*sin(y*1.21+h*16.)+.28*(g-.5)+1.19*low+.45*exp(-.64*y);

  float bh=2.12+h*2.37+.47*r+.32*sin(2.45*r+h*19.)+.34*(marshTex(a*.16,e*.16)-.5);

  float limb=abs(y-bh)-.32*exp(-.47*r)+.025*r;

  float root=abs(y-(1.6-.64*r+.19*sin(6.*r+h*28.)))-.24+.05*r;

  float node=floor(a.x*1.38+h);

  float knob=siteHash(vec2(node,h+19.));

  float rib=fract(a.x*1.38+h)-.33-.28*knob+.042*sin(7.*y+node*16.);

  float knee=length(vec2(rib,y*(.48+.71*knob)))-.168+.057*sin(9.*a.x)+.081*max(0.,r-1.77)+.11*(g-.5);

  root+=.177*(g-.5)+.034*sin(23.*u+y*5.);

  rad+=.06*(marshTex(a*vec2(2.,.34),e*1.72)-.5);

  float furrow=marshTex(vec2(a.x*1.7+1.9*g,a.y*.51),e*1.4);

  root+=.12*(furrow-.54);

  if(abs(a.y)<.13)rad+=.063*sin(18.*a.x+z)*exp(-23.*y);

  float d=min(min(r-rad,limb),min(root,knee));

  float wood=1.-smoothstep(-e,e,d);

  float sun=exp(-abs(p.x/z-.43)*2.5);

  float b=marshTex(vec2(u/(.6+low)+.22*g,y*.15)*1.9,e*1.34);

  float edge=pow(clamp(r/rad,0.,1.),4.)*smoothstep(-.3,.65,u*sign(.47*z-x));

  float dap=smoothstep(.36,.71,marshTex(p.xy*.119+k,px*.119));

  vec3 bark=mix(vec3(.057,.037,.026),vec3(.12,.15,.066),smoothstep(.43,.64,g));

  bark*= (.26+2.8*b*b)*(.31+smoothstep(.01,.65,y))*(.71+light*(.5+4.1*edge)*dap);

  bark*=.71+.54*furrow+.29*smoothstep(.21,.74,y);

  bark+=light*vec3(.081,.047,.02)*dap*exp(-abs(d)*21.)*smoothstep(.0,.28,y);

  // Long festoons separate into fine trailing fibres.

  float below=bh-y;

  float thread=a.x+.064*sin(3.*y+2.*h+iTime*.32)+.034*g;

  float curtain=marshN(vec2(thread*2.7,k))*2.1+marshN(vec2(thread*13.,k))-.73;

  float fibre=marshTex(vec2(thread*2.33,y*.203),e*1.65);

  float moss=smoothstep(.35,.63,fibre+.17*(curtain-below))*smoothstep(-.04,.08,below)*smoothstep(-.18,.05,curtain-below)*(1.-smoothstep(2.8,3.95,r));

  vec4 leaves=stand(deciduous,vec2(.5+a.x*.083,(y+.63)/10.4),floor(h*8.),e*.095);

  vec4 brush=stand(deciduous,vec2(.5+a.x*.232,y*.39),floor(fract(h*27.)*8.),e*.32);

  float bush=brush.a*smoothstep(.1,.67,h);

  vec3 green=vec3(.167,.207,.064)*(.27+dap*2.8)*(.52+leaves.g);

  col=mix(col,green,leaves.a);

  col=mix(col,vec3(.31,.342,.19)*(.34+dap)*fibre,moss);

  col=mix(col,bark,wood);

  col=mix(col,green*.65,bush);

  float alpha=max(max(wood,moss),max(leaves.a,bush));

  if(alpha>.5)depth=z;

  // Integrate strips of sunlight through the lower canopy.

  float lane=p.x+3.9*smoothstep(11.,25.,filmTime)-1.22*p.y-.16*z;

  float shaft=marshN(vec2(lane*.52,z*.043))+.26*marshN(vec2(lane*3.,z*.06));

  vec3 haze=vec3(.174,.267,.248)+light*(.34+2.9*sun*sun)*smoothstep(.24,.91,shaft);

  col=mix(col,haze,1.-exp(-.044*(farZ-z)*(.78+.46*exp(-y))));

 float airBand=airPocket(p,.29,2.55);

  float ext=(.007+.066*exp(-1.34*max(p.y-.22,0.)))*(.25+airBand*1.65);

  vec3 vapor=vec3(.152,.26,.239)+light*(.13+1.39*sun*sun)*smoothstep(.21,.84,shaft);

  col=mix(col,vapor,1.-exp(-ext*hazeGain*(farZ-z)));

  farZ=z;

 }

 if(depth>w.z){

  float fr=pow(1.+ray.y,4.);

  col=mix(vec3(.011,.034,.026),col,.23+.66*fr);

  float pollen=marshTex(w.xz*1.44,wt/iResolution.y);

  col+=vec3(.28,.26,.11)*smoothstep(.71,.84,pollen)*smoothstep(.53,.68,marshTex(w.xz*.11,.11*wt/iResolution.y));

 }

 col+=light*.16*exp(-6.*length(ray.xy/ray.z-vec2(.44,.25)));

 col*=1.-.18*dot(uv,uv);

 col=1.-exp(-1.38*max(col-.023,0.));

 if(iDebug==1)col=vec3(depth/78.);

 color=vec4(pow(col,vec3(.82)),1.);

}

