// Gate Zero. The datum marks on the flanking caissons measure the missing sea.
float H(vec2 p){vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(H(i),H(i+vec2(1,0)),u.x),mix(H(i+vec2(0,1)),H(i+1.),u.x),u.y);}
float fb(vec2 p){float f=0.,a=.51;for(int i=0;i<6;i++){f+=a*n(p);p=mat2(1.61,1.17,-1.17,1.61)*p+4.8;a*=.51;}return f;}
float sat(float x){return clamp(x,0.,1.);}
float box(vec2 p,vec2 b){vec2 d=abs(p)-b;return length(max(d,0.))+min(max(d.x,d.y),0.);}
const vec3 ice=vec3(.18,.39,.46),sun=vec3(1.,.445,.133),red=vec3(1.,.038,.004);
float aa,k,seed,t,gap;
float mask(float d){return 1.-smoothstep(-aa,aa,d);}
float numeral(vec2 p){
 p.x=mod(p.x+3.,6.)-3.;
 return max(abs(box(p,vec2(1.73,3.09))+.47)-.43,max(1.45-abs(p.y),0.)*.11-abs(p.x));
}
vec3 wall(vec2 a,vec3 N,float d,float idx){
 vec2 p=a;
 if(idx==0.)p.x=abs(p.x)-gap;
 float cell=floor(p.x/7.);
 float h=H(vec2(cell,idx)+seed);
 vec2 panel=vec2(mod(p.x,7.)-3.5,mod(p.y,3.5)-1.75);
 float ridge=abs(panel.x);
 float course=abs(panel.y);
 vec2 uv=vec2(p.x,p.y+.05*n(p*1.4));
 float rust=fb(uv*vec2(.85,.081)+seed);
 float streak=fb(uv*vec2(5.,.27));
 float grain=fb(uv*2.13)+.18*n(p*72.);
 float joint=max(ridge/3.5,course/1.75);
 float chip=n(p*17.);
 vec3 concrete=mix(vec3(.049,.081,.078),vec3(.19,.114,.069),smoothstep(.48,.84,rust*.72+.58*streak));
 concrete*=.48+.77*grain+.21*h;
 concrete*=.42+.58*smoothstep(.0,.036,1.-joint);
 concrete*=.43+.57*smoothstep(.02,.125,length(abs(panel)-vec2(3.1,1.38)));
 concrete*=1.-.43*smoothstep(.83,.92,ridge/3.5);
 float distressed=smoothstep(.28,.61,grain*.53+.47*chip);
 float hazard=max(abs(p.y-4.5)-.32,fract(.96*p.x-.73*p.y)-.53);
 concrete=mix(concrete,vec3(.71,.265,.045),mask(hazard)*distressed);
 float datum=max(abs(mod(p.y,1.)-.5)-.05,abs(panel.x+2.36)-(.49+.39*step(.81,fract(p.y*.2))));
 concrete=mix(concrete,vec3(.65,.717,.644),mask(datum)*distressed);
 if(idx==0.){
  vec2 label=p-vec2(11.2,13.8);
  float stamp=max(numeral(label+vec2(3.,0.)),abs(label.x)-5.74);
  concrete=mix(concrete,vec3(.96,.79,.55),mask(stamp)*distressed);
  float bars=min(abs(p.x-.43)-.24,abs(p.x-1.06)-.088);
  concrete*=1.-.72*mask(bars);
 }
 float wet=1.-smoothstep(1.4,4.7,a.y+.94*rust);
 concrete*=1.-wet*.56;
 float lit=idx==0.?.11:.19+.29*smoothstep(32.,73.,p.x);
 vec3 col=concrete*(ice*lit+sun*.062*smoothstep(4.,29.,p.y));
 col+=ice*.008*(1.+N.z);
 if(idx==0.)col+=sun*.46*exp(-p.x*3.8)*grain;
 vec2 v=vec2(panel.x,mod(a.y,9.)-3.);
 float rail=abs(v.y-.13)-.091;
 float bracket=box(v-vec2(0.,.62),vec2(1.24,.44));
 float recess=box(v-vec2(0.,.82),vec2(1.45,.56));
 col*=1.-.7*mask(min(rail,recess));
 col+=vec3(.047,.062,.086)*mask(bracket)*grain;
 float g=H(vec2(cell+idx,floor(a.y/9.)));
 float lamp=box(v-vec2(-.56,.61),vec2(.31,.071));
 col+=mix(red,sun,step(.36,g))*step(.15,g)*(1.91*mask(lamp)+.19*exp(-length(v-vec2(-.56,.61))*1.92));
 return col;
}
vec3 beyond(vec3 eye,vec3 rd,out float D){
 vec3 c=vec3(.0);
 float z=(75.-eye.z)/max(.001,rd.z);
 vec3 p=eye+z*rd;
 float side=(sign(rd.x)*23.-eye.x)/rd.x;
 float dist=0.;
 float gapD=abs(p.x)-gap;
 if(side>0.&&side<z){
  vec3 a=eye+side*rd;
  aa=max(.009,side*.64/iResolution.y);
  c=wall(a.zy,vec3(-sign(rd.x),0.,0.),side,1.);
  dist=side;
 }else if(gapD>0.){
  aa=max(.009,z*.64/iResolution.y);
  c=wall(p.xy,vec3(0,0,-1),z,0.);
  dist=z;
 }else{
  float mist=fb(p.xy*vec2(.064,.215)+vec2(.031*t,seed));
  c=mix(vec3(2.41,1.55,.78),vec3(.35,.23,.14),smoothstep(4.,49.,p.y));
  c+=sun*1.52*mist;
  for(int j=0;j<5;j++){
   float f=float(j);
   float h=5.+.7*f+6.*H(vec2(f,8.));
   float tower=box(p.xy-vec2(f*2.4-5.1,h*.5),vec2(.58,h*.5));
   c=mix(c,vec3(.79,.411,.182),mask(tower)*.74);
  }
  // The apron and the opening share a waterline at the sill.
  dist=z;
 }
 float atm=1.-exp(-dist*.015);
 c=mix(c,vec3(.036,.069,.077),atm*.71);
 // Flood shadows and leakage along the mouth.
 float angle=abs(rd.x/rd.z+eye.x/(75.-eye.z));
 c+=sun*(.39*exp(-angle*16.)+.047*exp(-angle*4.))*smoothstep(17.,73.,dist);
 c+=sun*.16*exp(-abs(p.y)*.21)*smoothstep(48.,77.,dist);
 // Wire bridges, feed pipes and floodlight galleries at three depths.
 for(int j=0;j<4;j++){
  // Composite from the back so distant galleries cannot punch through foreground steel.
  float f=3.-float(j),pos=27.+13.81*f;
  float l=(pos-eye.z)/rd.z;
  if(l>dist||l<0.)continue;
  vec2 b=eye.xy+l*rd.xy;
  aa=max(.006,l*.58/iResolution.y);
  float x=b.x;
  float sag=b.y-9.42-f*2.13-.0129*(x+4.*sin(f*3.))*(x+4.*sin(f*3.));
  float wire=min(abs(sag)-.058,abs(sag-.34)-.021);
  wire=min(wire,abs(sag-1.4-.07*x)-.031);
  float a=abs(x)-(12.65+.94*f+.79*sign(x)*sin(f*1.74+1.));
  float m=abs(a);
  float caisson=max(-a,max(b.y-40.,-b.y-2.));
  float brace=max(abs(a-.6)-.47,abs(mod(b.y,2.61)-1.3)-.22);
  float shaft=min(abs(a-.27)-.19,abs(a-1.62)-.14);
  float rack=max(-a-1.38,abs(b.y-3.64)-.16);
  float guard=max(-a-1.38,min(abs(b.y-4.41)-.031,max(abs(mod(a,.74)-.37)-.028,abs(b.y-4.)-.38)));
  float material=min(min(caisson,brace),min(shaft,min(rack,guard)));
  float support=max(abs(a+.55)-.81,abs(b.y-3.23-a*.56)-.046);
  float bay=mod(b.y+.44*f,5.2);
  float pipe=a+.26+.09*mod(f,2.);
  float clampD=abs(mod(bay,2.6)-1.32);
  float riser=min(abs(pipe)-.117,max(abs(pipe)-.175,clampD-.09));
  riser=min(riser,max(abs(a+.19)-.29,abs(clampD-.18)-.047));
  float beam=min(min(wire,riser),min(material,support));
  if(beam>aa && a< -2.9)continue;
  vec3 steel=vec3(.002,.005,.006)+ice*.005*f;
  float g=fb(b*vec2(3.,.42)+seed);
  steel+=vec3(.025,.041,.046)*g;
  steel+=sun*.12*exp(-m*4.9)*g;
  steel*=.38+.62*smoothstep(.01,.08,abs(mod(b.y,1.36)-.68));
  float salt=fb(b*vec2(1.7,.18)+seed);
  float grit=n(b*14.7),pits=n(b*37.);
  float tide=b.y+1.14*(g-.5)+.34*grit;
  float oxide=smoothstep(.55,.75,salt*.68+g*.26+.17*grit);
  steel=mix(steel,vec3(.098,.029,.007)*g,oxide);
  steel*=.16+.49*salt+.51*g+.43*grit;
  steel+=vec3(.082,.099,.084)*smoothstep(.73,.92,.37*grit+.31*salt+.32*pits+.19*exp(-abs(tide-1.83)*2.));
  steel*=.33+.67*smoothstep(1.1,1.84,tide);
  // Riveted plates with shadowed seams and an exposed upper bevel.
  vec2 plate=vec2(mod(a+.22,2.6),bay);
  vec2 edge=min(plate,vec2(2.6,5.2)-plate);
  steel*=.19+.81*smoothstep(.025,.16,min(edge.x,edge.y));
  steel+=ice*.064*g*mask(abs(bay-.075)-.021);
  float bolt=length(vec2(edge.x-.123,mod(bay,.52)-.26));
  steel*=1.-.81*mask(bolt-.066);
  steel+=ice*.093*mask(bolt-.029);
  float lintel=mod(b.y+.64,7.);
  float window=box(vec2(mod(a,1.32)-.66,lintel-1.),vec2(.56,.43));
  float glow=H(floor(vec2(a/1.32,(b.y+.64)/7.))+f);
  float panes=mask(window)*smoothstep(.8,1.6,b.y)*step(.97,a)*step(.32,glow);
  steel*=1.-.75*mask(window-.102)*step(.97,a)*step(.32,glow)*smoothstep(.8,1.6,b.y);
  steel=mix(steel,vec3(.0008,.002,.003)+sun*step(.82,glow)*.27*step(.14,fract(a*3.03))*smoothstep(.6,1.46,lintel),panes);
  float ladder=max(abs(a-.68)-.34,min(abs(abs(a-.68)-.31)-.033,abs(mod(b.y,.36)-.18)-.025));
  steel=mix(steel,vec3(.011,.009,.005),mask(ladder));
  float scar=max(abs(b.y-6.1)-.34,fract(a*.87+b.y*.72)-.49);
  steel=mix(steel,sun*.14*g,mask(scar)*smoothstep(.27,.63,salt));
  float level=max(abs(mod(b.y,.51)-.25)-.031,abs(a-1.56)-.25);
  steel+=vec3(.21,.22,.17)*mask(level)*g;
  float deck=box(vec2(a-2.61,lintel-1.61),vec2(1.94,.074));
  steel*=1.-mask(deck)*.92;
  steel+=vec3(.63,.74,.82)*.31*mask(box(vec2(a-2.36,lintel-1.47),vec2(.62,.039)));
  float u=clamp(pipe/.117,-1.,1.);
  vec3 tube=mix(ice*.013,sun*.13,pow(.5-.5*u,3.))+ice*.24*exp(-110.*(u+.42)*(u+.42));
  steel=mix(steel,tube*(.21+grit)*(.35+.65*smoothstep(.07,.14,clampD)),mask(riser));
  steel=mix(steel,vec3(.023,.045,.054),1.-exp(-.006*max(0.,l-17.)));
  c=mix(c,steel,mask(beam));
  vec2 lp=vec2(a+1.29,b.y-4.53);
  c+=red*(.18+1.9*smoothstep(4.,6.,filmTime)*(.5+.5*sin(filmTime*5.+f)))*(2.*mask(box(lp,vec2(.094,.121)))+.29*exp(-length(lp)*2.4));
  if(beam<0.)dist=l;
 }
 D=dist;
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 t=iTime;seed=fract(iSeed*.381966)*53.;k=sin((t-4.)*.182);
 float uShot=shotProgress;
 
 gap=.14+2.46*smoothstep(6.,13.,filmTime)+8.7*smoothstep(14.,28.,filmTime);
 aa=.036;
 vec3 eye,fw;
 if(shotIndex==0){eye=vec3(-8.+4.*uShot,1.74,1.+7.*uShot);fw=vec3(.16-.12*uShot,.143,1);}
 else if(shotIndex==1){eye=vec3(-6.-3.*uShot,2.71,11.+8.*uShot);fw=vec3(-.28+.22*uShot,.24+.07*uShot,1);}
 else if(shotIndex==2){eye=vec3(-7.+5.*uShot,1.22,17.+10.*uShot);fw=vec3(.14-.09*uShot,.017,1);}
 else {eye=vec3(-2.+2.*uShot,1.48+1.41*uShot,26.+14.*uShot);fw=vec3(.058-.058*uShot,.13-.09*uShot,1);}
 eye.y+=.13*sin(1.6*t)+offsetSea(eye.xz,.034).y*.57;
 fw=normalize(fw);
 
 vec3 side=normalize(cross(vec3(0.,1.,0.),fw));
 vec3 rd=normalize(fw*1.22+uv.x*side+uv.y*cross(fw,side));
 float dist;vec3 c=beyond(eye,rd,dist);
 float id=1.;
 if(rd.y<-.001 && eye.y+rd.y*dist<.93){
  float z=-eye.y/rd.y;
  float grazing=smoothstep(9.,49.,z);
  float plane=z;
  vec2 p;vec3 off=vec3(0.);
  for(int i=0;i<6;i++){
   p=eye.xz+rd.xz*z-off.xz;
   // A pixel at grazing incidence spans many metres along the surface.
   off=offsetSea(p,max(.003,z/iResolution.y*(1.+14.*grazing)));
   z=mix(z,plane+off.y*(1.-.74*grazing)/rd.y,.56-.28*grazing);
  }
  // Sample run-up at the structure itself so grazing reflections and the
  // submerged face meet on the same moving contour.
  vec3 foot=eye+dist*rd;
  float shore=offsetSea(foot.xz,max(.055,dist*2./iResolution.y)).y;
  float runup=.69*shore+.048*(n(foot.xz*2.3+t*.32)-.5);
  float depth=mix(runup-foot.y,(dist-z)*(-rd.y),smoothstep(.23,.78,-foot.y));
  float fade=.045+.00165*dist;
  if(depth> -fade){
   z=min(z,dist-.08);
   float var;
   vec3 N=seaNormal(p,max(.002,z/iResolution.y)*(1.85+6.*grazing),var);
   N=normalize(mix(vec3(0.,1.,0.),N,.91-.54*smoothstep(15.,56.,z)));vec3 R=reflect(rd,N);R.y=abs(R.y);
   vec3 hit=eye+rd*z;
   float l;
   vec3 refl=beyond(hit,R,l);
   float f=.024+.976*pow(1.-sat(dot(N,-rd)),5.);
   vec3 body=vec3(.0018,.013,.016)*(1.03+off.y);
   float travel=max(.1,75.-hit.z);
   float penumbra=.22+.027*travel;
   float light=1.-smoothstep(gap-penumbra,gap+penumbra,abs(hit.x+.055*travel));
   float rayX=hit.x+R.x*travel/max(.08,R.z);
   float blur=.44+.051*travel;
   float slit=smoothstep(-blur,blur,gap-rayX)-smoothstep(-blur,blur,-gap-rayX);
   vec3 haze=vec3(.029,.051,.055)+sun*(1.36*slit+.21*exp(-abs(rayX)*.17));
   refl=mix(refl,haze,.77*grazing);
   refl/=1.+.32*refl.r;
   vec3 water=mix(body,refl,f/(1.+var*17.));
   water+=vec3(.013,.034,.032)*smoothstep(.02,.23,off.y);
   water*=.59+.41*light;
   water+=sun*light*(.009+.057*max(0.,N.z+.1));
   float cover=smoothstep(-fade,fade,depth);
   float wallContact=1.-smoothstep(66.,76.,foot.z);
   wallContact=max(wallContact,smoothstep(gap-.4,gap+.55,abs(foot.x)));
   float wash=exp(-abs(depth)*7.8)*wallContact;
   vec2 frothUV=vec2(foot.x+.4*foot.z,depth*3.3)+off.xz;
   float froth=n(frothUV*3.7+vec2(.27*t,-.84*t));
   froth=.65*froth+.35*n(frothUV*12.8-vec2(t*.5,t));
   water*=1.-.39*wash;
   c=mix(c,water,cover);
   c+=(vec3(.083,.137,.14)+sun*.12*light)*wash*smoothstep(.35,.72,froth)*smoothstep(-fade,.018,depth);
   id=2.;dist=mix(dist,z,cover);
  }
 }
 float veil=fb(uv*vec2(3.,11.)+vec2(t*.046,seed));
 // Integrate the illuminated interval of the view ray between the gate shadows.
 float dx=rd.x-.055*rd.z;
 float origin=eye.x+.055*(75.-eye.z);
 float slope=max(.0001,abs(dx));
 float center=-origin*sign(dx)/slope;
 float span=gap/slope;
 float path=max(0.,min(dist,center+span)-max(0.,center-span));
 float dust=n(vec2(rd.y*38.+rd.x*6.+t*.053,rd.x*17.+seed));
 float scatter=exp(-length(vec2(dx,rd.y-.055))*6.);
 c+=sun*path*.0026*scatter*(.21+veil+.46*dust);
 c+=sun*.18*(.31+.86*veil)*exp(-length((uv-vec2(.169,-.034))*vec2(8.,3.6)))*smoothstep(.0,4.,gap);
 c*=1.13-.16*dot(uv,uv);
 c=pow(1.-exp(-max(c,0.)*2.4),vec3(.47));
 if(iDebug==1)c=vec3(dist/100.);
 if(iDebug==2)c=ice*id;
 color=vec4(c+.017*(H(fragCoord)-.5),1.);
}

