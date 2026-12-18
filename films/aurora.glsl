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

// Nightfall Sound. The ocean surface is simulated in metres by AnyWater.
// The sky and shoreline radiance are evaluated again along the reflection ray.
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 u=fract(p),i=floor(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float fb(vec2 p){
 float a=.51,s=0.;
 for(int i=0;i<7;i++){s+=a*n(p);p=mat2(1.64,1.27,-1.27,1.64)*p+7.32;a*=.50;}
 return s;
}
float sat(float x){return clamp(x,0.,1.);}
const vec3 amber=vec3(1.,.357,.078);
const vec3 jade=vec3(.035,1.,.508);
vec3 moon=normalize(vec3(.317,.239,1.));
float clock,seed;
vec3 stars(vec2 a){
 vec3 c=vec3(0.);
 for(int i=0;i<3;i++){
  float j=float(i);
  vec2 p=a*(105.+115.*j);
  vec2 id=floor(p);
  float f=hash(id+seed);
  vec2 v=fract(p)-.18-.64*vec2(hash(id+1.),hash(id+5.));
  float intensity=smoothstep(.957,.999,f);
  float d=dot(v,v);
  c+=mix(vec3(.52,.76,1.),vec3(1.,.79,.55),hash(id+61.))*intensity*(exp(-d*186.)+.054*exp(-d*19.))*(.51-.165*j);
 }
 return c;
}
vec3 aurora(vec2 p){
 vec3 c=vec3(0.);
 // Folded sheets of emission, integrated along the line of sight.
 float t=.043*clock;
 for(int j=0;j<34;j++){
  float z=.72+float(j)*.034;
  float x=p.x*z-.22*(z-1.)+.016*sin(t*3.+z*6.);
  x+=(p.y-.2)*(.042+.095*sin(4.6*x-t));
  float curve=1.17+.21*sin(6.*x+1.4+t)+.14*sin(x*12.-t*1.3)+.064*sin(x*27.+3.+t);
  curve+=.105*(n(vec2(29.*x+seed,z*3.+t))-.5);
  float d=abs(z-curve);
  float h=p.y*z-.17-.057*cos(x*8.+t)-.025*sin(18.*x-1.)-.013*sin(21.*x+6.*z+t);
  float ray=.27+.41*n(vec2(x*56.+t*2.,z*2.+seed))+.32*n(vec2(x*147.+t*5.,seed+z*7.));
  float fold=sin(34.*x+5.*z+t+1.7*sin(18.*x-t));
  h+=.007*fold;
  float curtain=exp(-d*26.)+.105*exp(-d*6.)+.32*exp(-36.*abs(z-curve-.083-.036*fold));
  float edge=smoothstep(-.012,.009,h)*exp(-max(0.,h)*(14.-3.*fold));
  vec3 dye=mix(jade,vec3(.42,.14,.83),smoothstep(.036,.19,h));
  c+=dye*edge*curtain*ray*(.21+.17*sin(x*8.+3.5+t));
 }
 return c;
}
float massif(vec2 v){
 float x=v.x,z=v.y;
 float valley=1.-.87*exp(-.16*(x+.8)*(x+.8));
 float core=max(.0,1.52-.64*abs(z-7.4-.32*x))+.63*max(.0,1.3-.54*abs(z-12.+.26*x));
 float ridge=0.,a=.57;vec2 q=v*.96+vec2(seed*4.,7.);
 for(int i=0;i<7;i++){
  ridge+=a*(1.-abs(2.*n(q)-1.));q=mat2(1.71,1.22,-1.22,1.71)*q+8.49;a*=.475;
 }
 return valley*(.59+ridge)*core-.26;
}
vec3 harbor(vec2 p,float motion,bool reflected){
 vec3 c=vec3(0.);
 for(int i=0;i<3;i++){
  float j=float(i);
  float u=p.x+motion*(.00092-.00018*j);
  float shore=exp(-pow(abs(u+.49)*4.6,2.))+exp(-pow(abs(u-.51)*5.2,2.));
  float density=n(vec2(u*19.+seed,j+2.));
  float f=u*(109.+j*43.)+j*19.56;
  vec2 cell=vec2(floor(f),j)+seed;
  float k=hash(cell);
  float h=.0015+.0032*j+(.008+.009*j)*n(vec2(14.*u,j+4.));
  vec2 d=vec2((fract(f)-.12-.76*hash(cell+43.))/(109.+j*43.),p.y-h-(.004+.002*j)*hash(cell+15.));
  float radius=length(d);
  vec2 twin=d-vec2(.0017,.0002);
  float lamp=exp(-radius*1320.)*2.7+.072*exp(-radius*190.)+step(.62,k)*exp(-length(twin)*1510.);
  // Integrate distant lights over a wider, vertically stretched specular lobe.
  if(reflected){
   float smear=length(d*vec2(440.,121.));
   lamp=(.16+.085*step(.62,k))*exp(-smear);
  }
  float lit=smoothstep(.43,.74,density+.32*hash(cell+32.));
  c+=mix(amber,vec3(.49,.78,1.),step(.82,k))*lamp*shore*lit*(.16+1.48*pow(hash(cell+21.),2.))/(1.+.43*j);
 }
 return c;
}
// A moored trawler. Work lights and cabin are evaluated on both sight lines.
float segment(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;return length(p-a-v*sat(dot(p-a,v)/dot(v,v)));
}
vec3 vessel(vec3 c,vec3 origin,vec3 ray){
 float z=(96.-origin.z)/ray.z;
 if(z<0.)return c;
 vec2 q=origin.xy+ray.xy*z-vec2(-31.+.46*sin(clock*.36),.089*sin(1.61*clock));
 if(abs(q.x)>16.||q.y>16.||q.y<-.3)return c;
 float aa=.59*z/iResolution.y;
 q.y+=.009*sin(1.28*clock)*q.x;
 float gunwale=1.36+.014*q.x*q.x+.26*smoothstep(3.,7.,q.x);
 float hull=max(max(abs(q.x)-6.75-.46*q.y,q.y-gunwale),-q.y-.07);
 float cabin=max(abs(q.x+.75)-2.22-.16*(q.y-2.58),abs(q.y-2.48)-1.21);
 float cap=max(abs(q.x+.75)-2.65,abs(q.y-3.72)-.14);
 float boom=segment(q,vec2(-1.,3.7),vec2(-1.26,10.9))-.077;
 boom=min(boom,segment(q,vec2(-3.46,7.2),vec2(1.24,7.2))-.067);
 boom=min(boom,segment(q,vec2(-6.,1.9),vec2(-5.62,5.63))-.06);
 float wire=min(segment(q,vec2(-5.62,5.63),vec2(-1.22,9.75)),segment(q,vec2(-1.22,9.75),vec2(6.6,2.05)))-.027;
 wire=min(wire,segment(q,vec2(-5.62,5.63),vec2(-2.,2.))-.027);
 // Radar, exhaust stack, aerial, and working boom with suspended tackle.
 float radar=max(abs(q.x+.95)-.62,abs(q.y-8.43)-.14);
 float stack=max(abs(q.x+2.77)-.29,abs(q.y-4.37)-.63);
 boom=min(boom,min(radar,stack));
 boom=min(boom,segment(q,vec2(.85,3.8),vec2(1.04,6.56))-.035);
 boom=min(boom,segment(q,vec2(-5.82,2.),vec2(-4.,5.04))-.087);
 wire=min(wire,segment(q,vec2(-4.,5.04),vec2(-4.,2.35))-.035);
 float freeboard=q.y-gunwale;
 float post=abs(mod(q.x+.48,.96)-.48);
 float rail=max(max(freeboard-.77,-freeboard),max(abs(q.x)-6.84,min(post-.034,abs(freeboard-.73)-.033)));
 float boat=min(min(min(hull,cabin),cap),min(rail,min(boom,wire)));
 float grit=n(q*vec2(8.,1.34));
 float rust=smoothstep(.55,.86,grit+.16*n(17.*q));
 float bow=smoothstep(3.,7.8,q.x);
 float rim=exp(-13.*abs(freeboard));
 vec3 paint=vec3(.002,.009,.016)*(.5+grit+bow*3.)*smoothstep(-.36,1.3,q.y);
 paint=mix(paint,vec3(.052,.009,.004)*(.52+grit),1.-smoothstep(.41,.59,q.y+.08*grit));
 paint+=vec3(.14,.19,.22)*(rim+.33*exp(-15.*abs(freeboard+.44)))*(.44+bow);
 paint=mix(paint,vec3(.053,.017,.007),rust*.68);
 if(hull>0.)paint=vec3(.002,.004,.008)+vec3(.034,.058,.076)*smoothstep(-.06,.04,boom)*step(0.,wire);
 if(cabin<0.&&hull>0.){
  float light=(.36+.64*smoothstep(-.58,-.03,cabin))*smoothstep(3.65,3.93,7.-q.y);
  paint=mix(vec3(.057,.092,.109),vec3(.092,.041,.021),rust)*light;
  float pane=(q.x+.75-.09*(q.y-3.))*1.2+2.5;
  float glass=max(abs(fract(pane)-.5)-.381,max(abs(q.y-2.98)-.366,abs(pane-2.5)-2.47));
  float glow=.16+1.52*hash(vec2(floor(pane),4.));
  glow*=.36+.64*smoothstep(2.61,3.18,q.y);
  paint=mix(paint,amber*glow,1.-smoothstep(-.65*aa,.65*aa,glass));
 }
 if(cap<0.)paint=vec3(.011,.02,.024)+vec3(.15,.23,.28)*smoothstep(3.73,3.87,q.y);
 // Black rubber fenders hung along the near side.
 vec2 tire=vec2(mod(q.x+.34,2.44)-1.22,q.y-1.05);
 if(abs(q.x)<5.&&length(tire)<.43)
  paint=mix(paint,vec3(.002,.004,.006)+vec3(.028,.046,.063)*sat(tire.y*3.),1.-smoothstep(.052,.16,abs(length(tire)-.263)));
 paint+=amber*.21*exp(-1.32*length(q-vec2(-4.95,2.32)));
 c=mix(c,paint,1.-smoothstep(-aa,aa,boat));
 c+=amber*.14*exp(-.95*length(q-vec2(-.66,3.)));
 c+=vec3(.65,.84,1.)*2.8*exp(-5.6*length(q-vec2(1.75,3.66)));
 c+=vec3(1.,.026,.002)*exp(-4.*length(q-vec2(-1.26,10.95)))*(.18+1.3*pow(.5+.5*sin(clock*4.),6.));
 c+=amber*exp(-2.*length(q-vec2(-5.62,5.63)));
 return c;
}
vec3 horizon(vec3 dir,vec3 eye,bool reflected,out float dist){
 vec2 p=dir.xy/max(.1,dir.z);
 p.y=abs(p.y);
 vec3 c=mix(vec3(.002,.005,.025),vec3(.067,.14,.233),exp(-p.y*9.));
 float g=length(dir-moon);
 float waveFront=filmTime-17.8-6.4*p.x;
 float flareSky=.41+.71*smoothstep(11.,17.,filmTime)+2.6*exp(-.32*waveFront*waveFront);
 c+=aurora(p)*flareSky*mix(vec3(.5,.69,1.),vec3(1.31,1.,.87),smoothstep(-2.,1.,waveFront));
 if(!reflected)c+=stars(p)*smoothstep(.01,.23,p.y);
 c+=vec3(.15,.22,.34)*exp(-g*12.);
 c+=vec3(.98,1.,1.25)*(1.-smoothstep(.019,.0205,g))*(.57+.34*fb(p*216.));
 float mist=fb(p*vec2(7.,50.)+vec2(seed+.009*clock,2.));
 c=mix(c,vec3(.083,.127,.2),.47*smoothstep(.47,.78,mist)*exp(-p.y*1.9));
 dist=15000.;
 float s=3.82;
 vec3 view=normalize(vec3(p,1.));
 for(int i=0;i<85;i++){
  vec3 v=eye*.001+s*view;
  if(v.y>3.55||v.z>15.)break;
  float gap=v.y-massif(v.xz);
  if(gap<.0){
   float lo=s-.185,hi=s;
   for(int m=0;m<7;m++){
    float mid=(lo+hi)*.5;
    vec3 sampleP=eye*.001+mid*view;
    if(sampleP.y>massif(sampleP.xz))lo=mid;else hi=mid;
   }
   s=hi;v=eye*.001+view*s;
   dist=s*1000.;
   vec2 e=vec2(.0014*s,0.);
   vec3 N=normalize(vec3(massif(v.xz-e)-massif(v.xz+e),2.*e.x,massif(v.xz-e.yx)-massif(v.xz+e.yx)));
   if(revised()){vec3 geo=weatherRock(N,v,1.24,s/iResolution.y,.66);N.y-=.14*geo.g;}
float snow=smoothstep(.32,.81,N.y*.69+.32*v.y+.26*fb(v.xz*31.)-.37);
   float l=max(dot(N,normalize(vec3(.69,.62,.38))),0.);
   c=mix(vec3(.004,.007,.018),vec3(.145,.209,.303),snow)*(.37+1.02*l);
   c+=vec3(.021,.06,.086)*l*l;
   c+=vec3(.008,.018,.037)*smoothstep(5.,13.,s);
   c+=vec3(.028,.049,.079)*exp(-19.*p.y)*mist;
   break;
  }
  s+=.185;
 }
 // Overlapping dark headlands interrupt the lower snowfields.
 if(p.y<.075){
  float x=p.x+.00072*eye.x;
  float shore=smoothstep(.09,.46,abs(x+.077));
  float h=shore*(.027*n(vec2(x*13.,seed))+.014*n(vec2(x*44.,11.))+.005*n(vec2(x*273.,12.)));
  float forest=1.-smoothstep(h-.001,h+.001,p.y);
  c=mix(c,vec3(.006,.014,.024)*(.67+.65*n(vec2(371.*x,p.y*50.)))+vec3(.007,.012,.019)*mist,forest);
  if(revised()&&shore>.1){
 for(int j=0;j<3;j++){
 float pitch=.0041+.0021*float(j);
 float row=floor(x/pitch+float(j)*.271);
 float f=siteHash(vec2(row,float(j)));
 float cx=(row+.35+.31*f-float(j)*.271)*pitch;
 float foot=shore*(.027*n(vec2(cx*13.,seed))+.014*n(vec2(cx*44.,11.))+.005*n(vec2(cx*273.,12.)));
 float ht=(.007+.012*f)*shore;
 vec4 t0=stand(evergreen,vec2(.5+(x-cx)/(.44*ht),.29+(p.y-foot)/ht),floor(8.*fract(f*13.)),1./(ht*iResolution.y));
 c=mix(c,vec3(.004,.011,.021)+t0.rgb*vec3(.064,.12,.19),t0.a*.94);
 }
 }
c+=harbor(p,eye.x,reflected)*smoothstep(.001,.018,h+.009-p.y);
 }
 c+=vec3(.13,.25,.43)*exp(-g*15.);
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 seed=fract(iSeed*.6180339)*51.;
 clock=iTime;
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 eye; vec2 bearing;
 if(shotIndex==0){
  eye=vec3(-13.+9.*travel,2.87-1.51*travel,-8.+19.*travel);
  bearing=vec2(.05-.26*travel,.14-.13*travel);
 }
 else if(shotIndex==1){
  eye=vec3(-6.-13.*travel,1.52+.69*travel,24.+18.*travel);
  bearing=vec2(-.31+.084*travel,.03+.05*travel);
 }
 else if(shotIndex==2){
  eye=vec3(-21.+7.*travel,2.+.74*travel,44.+5.*travel);
  bearing=vec2(-.24+.39*travel,.07+.19*travel);
 }
 else {
  eye=vec3(-15.+24.*travel,3.11-1.3*travel,45.-46.*travel);
  bearing=vec2(.15-.19*travel,.18-.15*travel);
 }
eye.y+=.095*cos(clock*.54);
 eye.y+=offsetSea(eye.xz,.03).y*.36;
 vec3 fwd=normalize(vec3(bearing,1.));
 vec3 side=normalize(cross(vec3(0.,1.,0.),fwd));
 vec3 ray=normalize(fwd*1.22+uv.x*side+uv.y*cross(fwd,side));
 float d=1.,id=0.;vec3 col;
 if(ray.y>=0.){
  col=horizon(ray,eye,false,d);if(d<14500.)id=1.;
 }else{
  float len=min(6000.,-eye.y/ray.y);
  vec2 uvSea=eye.xz+len*ray.xz;
  vec3 offset=vec3(0.);
  float foot;
  float grazing=smoothstep(.043,.163,-ray.y);
  for(int i=0;i<6;i++){
   foot=max(.002,len/(1.22*iResolution.y));
   uvSea=eye.xz+len*ray.xz-offset.xz;
   offset=offsetSea(uvSea,foot*mix(6.,1.,grazing));
   len=mix(len,min(6000.,(grazing*offset.y-eye.y)/ray.y),.57);
  }
  float variance;
  vec3 N=seaNormal(uvSea,foot*mix(2.4,22.,smoothstep(6.,48.,len)),variance);
  N=normalize(mix(vec3(0.,1.,0.),N,.47*(1.-smoothstep(9.,74.,len))*(.52+.48*grazing)));
  vec3 rr=reflect(ray,N);rr.y=abs(rr.y);
  float dummy;
  vec3 reflected=horizon(rr,eye+min(len,80.)*vec3(ray.x-rr.x,ray.y,ray.z-rr.z),true,dummy);
  float F=.021+.979*pow(1.-sat(dot(-ray,N)),5.);
  vec3 body=vec3(.001,.008,.013)+jade*(.003+.004*sat(offset.y*4.));
  col=mix(body,reflected,F/(1.+variance*13.));
  float spec=length(rr-moon);
  col+=vec3(.41,.62,.86)*exp(-spec*63.)*.42;
  col=mix(col,vec3(.012,.027,.049),.64*smoothstep(86.,450.,len));
  d=len;id=2.;
 }
 if(id==2.&&ray.z>.2){
  vec3 start=eye+d*ray;
  // Evaluate the mooring in projected metres to keep the contact band
  // antialiased even where a pixel spans metres of distant sea.
  vec2 local=eye.xy+ray.xy*((96.-eye.z)/ray.z)-vec2(-31.+.46*sin(clock*.36),0.);
  if(abs(local.x)<19.&&local.y<.4&&local.y>-21.){
   float rough;
   vec3 wn=seaNormal(start.xz,max(.02,d*7.5/iResolution.y),rough);
   vec3 bounced=reflect(ray,normalize(mix(vec3(0,1,0),wn,.24)));
   if(bounced.y>0.&&start.z<96.)
    col=mix(col,vessel(col,start,bounced),.37/(1.+rough*26.));
   float ripple=n(local*vec2(.56,3.9)+vec2(clock*.21,-clock*.86));
   float wave=local.y+.12*(ripple-.5)+.042*sin(local.x*2.+clock*1.7);
   float extent=1.-smoothstep(6.23,7.46,abs(local.x));
   col*=1.-.67*extent*exp(-1.63*abs(wave));
   // Short cross ripples where the swell meets the hull.
   float wash=exp(-3.1*abs(wave+.28))*extent*pow(ripple,2.);
   col+=vec3(.081,.16,.195)*wash*(.54+.46*cos(19.*wave+clock*3.1));
   float spread=1.2+.23*abs(local.y);
   float x=local.x+clamp(wn.x*9.,-1.3,1.3)+1.4*(ripple-.5);
   float glint=.095+1.52*smoothstep(.46,.86,ripple);
   vec3 lamps=amber*(.21*exp(-abs(x+.76)/spread)+.125*exp(-abs(x+5.62)/spread));
   lamps+=vec3(.43,.69,1.)*.085*exp(-abs(x-1.75)/spread);
   col+=lamps*glint*exp(-.33*abs(wave+1.7))*smoothstep(-.02,.48,-wave);
  }
 }
 if(ray.y>-.04&&d*ray.z>96.-eye.z)col=vessel(col,eye,ray);
 col*=1.27-.19*dot(uv,uv);
 col=pow(1.-exp(-2.16*max(col,0.)),vec3(.49));
 if(iDebug==1)col=vec3(log(1.+d)*.10);
 if(iDebug==2)col=vec3(.2,.47,.39)*id;
 color=vec4(col+.012*(hash(fragCoord)-.5),1.);
}
