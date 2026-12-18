// The archive furnace. World-space viewing planes for service gantries.
float H(vec2 p){vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(H(i),H(i+vec2(1,0)),u.x),mix(H(i+vec2(0,1)),H(i+1.),u.x),u.y);}
float fb(vec2 p){float f=0.,a=.51;for(int i=0;i<6;i++){f+=a*n(p);p=mat2(1.61,1.17,-1.17,1.61)*p+4.8;a*=.51;}return f;}
float sat(float x){return clamp(x,0.,1.);}
float box(vec2 p,vec2 b){vec2 d=abs(p)-b;return length(max(d,0.))+min(max(d.x,d.y),0.);}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*sat(dot(p-a,v)/dot(v,v)));}
const vec3 aqua=vec3(.065,.82,.74),warm=vec3(1.,.237,.035),pink=vec3(1.,.226,.136);
float t,aa,seed;
float cover(float d){return 1.-smoothstep(-aa,aa,d);}
vec3 factory(vec2 p,float key,float fog){
 float cell=floor(p.x/6.);
 float x=mod(p.x,6.)-3.;
 float level=mod(p.y,4.);
 float grime=fb(p*vec2(1.5,.42));
 float bay=box(vec2(x,level-2.),vec2(2.6,1.74));
 float rails=abs(level-.31)-.05;
 float strut=abs(abs(x)-2.41)-.14;
 float racks=min(rails,strut);
 float tubes=abs(mod(x,.46)-.23);
 vec3 c=vec3(.009,.024,.029)*(.25+grime+.64*smoothstep(.02,.22,tubes));
 c*=.21+.79*smoothstep(-.022,.018,abs(bay)-.044);
 c+=aqua*.029*cover(racks)*grime;
 c*=.31+.69*step(.044,level);
 vec2 light=vec2(x-1.4,level-.7);
 float d=length(light*vec2(.43,1.));
 float sw=step(.35,H(vec2(cell+key,floor(p.y/4.))));
 c+=warm*sw*(exp(-d*4.)*.21+1.53*cover(box(light,vec2(.32,.048))));
 return c*fog;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 t=iTime;seed=fract(iSeed*.618034)*37.;
 float uShot=shotProgress;
 
 float command=smoothstep(8.,10.,filmTime)-smoothstep(12.,13.,filmTime);
 float plunge=smoothstep(12.,16.,filmTime)-smoothstep(19.,27.,filmTime);
 vec3 ro,aim;
 if(shotIndex==0){ro=vec3(-2.1+2.*uShot,.41,-1.+2.*uShot);aim=vec3(.08-.075*uShot,.037,1);}
 else if(shotIndex==1){ro=vec3(-2.42+1.14*uShot,-.85,4.+1.41*uShot);aim=vec3(-1.,-1.03,10.)-ro;}
 else if(shotIndex==2){ro=vec3(1.1+2.*uShot,.18,2.63);aim=vec3(2.2,1.-2.*plunge,21.)-ro;}
 else {ro=vec3(2.-3.*uShot,.43+.39*uShot,1.-3.*uShot);aim=vec3(-.078+.16*uShot,-.046+.09*uShot,1);}
 vec3 rd=normalize(vec3(uv+1.43*aim.xy/aim.z,1.43));
 
 float depth=48.,id=0.;
 vec2 p=ro.xy+(28.-ro.z)*rd.xy/rd.z;
 aa=15./iResolution.y;
 vec3 c=factory(p,3.,.51)+vec3(.004,.021,.028);
 float shaft=fb(vec2((p.x-.45*p.y)*.34+.017*t,seed+.41));
 c+=aqua*(.014+.08*shaft*shaft)*exp(-.032*abs(p.y));
 vec2 m=ro.xy+(21.-ro.z)*rd.xy/rd.z;
  // The magnetic press holds a cuboid of white-hot metal over the pit.
 vec3 ctr=vec3(2.2,1.51-2.53*plunge+.11*sin(t*.67),21.);
 float r=.62+.17*sin(t*.45);
 mat2 rot=mat2(cos(r),sin(r),-sin(r),cos(r));
 vec3 o=ro-ctr,q=rd;
 o.xz=rot*o.xz;q.xz=rot*q.xz;
 vec3 lightPos=ro+rd*((ctr.z-ro.z)/rd.z)-ctr;
 float halo=length(lightPos.xy*vec2(.83,.76));
 c*=.34;
 // Broken ranks of cooling risers, collars and return lines behind the press
 float bx=mod(p.x+.5,3.3)-1.65;
 float tag=H(vec2(floor((p.x+.5)/3.3),seed));
 float flange=abs(mod(p.y+tag*3.,2.8)-1.4);
 float radius=.16+.28*tag+.077*step(flange,.09);
 float pipeDist=min(abs(bx)-radius,abs(abs(bx)-.63)-.058);
 float pipeLight=exp(-abs(bx+sign(p.x-2.)*radius*.77)*14.);
 float leak=fb(p*vec2(6.,.49));
 vec3 conduit=vec3(.003,.011,.014)+(.22+leak)*pipeLight*(warm*.077+aqua*.015);
 conduit*=.43+.57*smoothstep(.08,.24,flange);
 c=mix(c,conduit,cover(pipeDist));
 c+=warm*.39*exp(-.33*halo)*(.42+.78*shaft+.32*leak);
 c+=vec3(.13,.038,.01)*exp(-.14*abs(m.x-2.))*(1.-smoothstep(-6.,3.,m.y));
 // Project the hot cavity onto the steam and the service surfaces.
 float pulse=.67+2.36*exp(-abs(filmTime-16.1)*.87)+.23*plunge+.042*sin(t*3.7)+.034*sin(t*7.1+seed);
 vec2 delta=lightPos.xy;
 float spread=2.45*(cos(r)+sin(r));
 float radiant=exp(-.143*abs(delta.x)-.078*abs(delta.y))*pulse;
 float plume=n(vec2(m.x*.54+.25*shaft,m.y*.36-t*.22));
 c*=.67+.31*leak;
 c+=vec3(1.,.193,.028)*radiant*(.031+.32*plume*plume)*smoothstep(1.,6.,delta.y);
 c+=warm*.12*radiant*pipeLight*(.21+leak)*smoothstep(.12,.3,flange);
 // Light bends in rising sheets of hot air. Refract the press ray only.
 float sheath=exp(-2.15*abs(abs(delta.x)-spread))*smoothstep(-3.4,-1.6,delta.y);
 sheath+=.53*exp(-1.4*abs(delta.y-3.))*smoothstep(-4.,-2.,-abs(delta.x));
 vec2 column=m*vec2(5.4,2.45)-vec2(.13*t,2.4*t);
 vec2 bend=vec2(n(column+plume),n(column*1.63+seed))-.5;
 vec2 offset=.061*sheath*bend*vec2(1.,.48)/(ctr.z-ro.z);
 q.xz+=rot*vec2(offset.x*rd.z,0.);
 q.y+=offset.y*rd.z;
 float nearest=44.;
 vec3 apparatus=c;
 for(int j=0;j<25;j++){
  float f=float(j);
  float h=floor((f-1.)*.5);
  float s=mod(f,2.)*2.-1.;
  vec3 halfSize=vec3(2.45,2.51,2.45),shift=vec3(0.);
  bool core=j==0;
  if(j>=1&&j<=8){
   halfSize=vec3(2.68,.18,2.68);
   shift=vec3(0.,s*(2.97+.51*floor((f-1.)*.5)),0.);
  }else if(j>=9&&j<=16){
   halfSize=vec3(.32,4.24,.32);
   shift=vec3(2.01*sign(sin(h*1.5708+.53)),s*8.51,2.01*sign(cos(h*1.5708+.53)));
  }else if(j>16){
   halfSize=vec3(.16,1.61,.16);
   shift=vec3(2.56*sign(sin(h*1.5708+.53)),s*1.57,2.56*sign(cos(h*1.5708+.53)));
  }
  vec3 inv=1./q;
  vec3 en=(shift-o)*inv-abs(halfSize*inv),ex=(shift-o)*inv+abs(halfSize*inv);
  float hit=max(en.x,max(en.y,en.z));
  if(hit>=nearest||hit>min(ex.x,min(ex.y,ex.z)))continue;
  nearest=hit;
  vec3 w=o+hit*q-shift;
  vec3 N=-sign(q)*step(vec3(hit),en);
  vec2 u=abs(N.y)>.5?w.xz:(abs(N.x)>.5?w.zy:w.xy);
  float plate=H(floor(u*vec2(2.,5.))+seed);
  vec2 a=abs(fract(u*vec2(2.,5.))-.5);
  float seam=max(a.x,a.y);

  float oxide=fb(u*vec2(4.,1.)+seed);
  float etch=n(u*vec2(7.,14.));
  float lit=.065+.41*abs(N.x)+.51*abs(N.y);
  vec3 steel=vec3(.055,.065,.073)*lit*(.33+oxide)*(.37+.91*plate)*(.48+.81*etch);
  steel*=1.-.56*smoothstep(.4,.49,seam);
  steel+=warm*pow(sat(1.-abs(w.y+shift.y)*.22),3.)*.34*oxide;
  vec3 margin=halfSize-abs(w)+abs(N)*8.;
  float bevel=min(margin.x,min(margin.y,margin.z));
  float fastener=length(vec2(mod(u.x+.23,.46)-.23,abs(u.y)-.093));
  float rust=fb(u*vec2(13.,3.)+f);
  steel=mix(steel,vec3(.115,.039,.015)*lit,smoothstep(.5,.74,rust)*.87);
  steel+=mix(aqua,warm,.66)*.19*exp(-bevel*91.)*(.3+oxide);
  if(j<9&&!core){
   steel*=.36+.64*smoothstep(.02,.067,bevel);
   steel*=.31+.69*smoothstep(.028,.046,fastener);
   steel+=warm*.22*exp(-94.*abs(fastener-.025))*oxide;
   steel+=warm*.29*exp(-abs(u.y+sign(shift.y)*.16)*57.)*(.21+rust);
  }
  if(j>16)steel+=warm*.19*exp(-abs(u.x)*10.)*oxide;
  if(core){
   // Refractory courses. Darker slab rims and a hot, narrow weld on the lip.
   vec2 panel=(u+vec2(2.45,2.51))*vec2(6./4.9,9./5.02);
   vec2 tile=fract(panel);
   vec2 border=min(tile,1.-tile)*vec2(.817,.558);
   float joint=min(border.x,border.y);
   float stock=H(floor(panel)+seed);
   float px=clamp(21./iResolution.y,.008,.061);
   float mortar=smoothstep(.028-px,.028+px,joint);
   float lip=1.-smoothstep(.01,.021+px,abs(tile.y*.558-.065));
   float fissure=fb(u*2.4+fb(u*1.7)+seed);
   float heat=smoothstep(.31,.61,fissure*.69+.31*oxide+.053*sin(t+u.y));
   vec3 shell=mix(vec3(.095,.005,.001),vec3(1.7,.13,.003),heat);
   vec2 crust=u*4.2+1.4*fissure;
   float slag=.57*n(crust)+.29*n(crust*2.03)+.14*n(crust*3.95);
   float scale=smoothstep(.49,.61,.51*slag+.28*oxide+.21*(1.-heat));
   shell*=.48+plate*.56;
   float slots=smoothstep(.25,.49,abs(fract(u.y*5.378+.04*oxide)-.5));
   shell+=vec3(2.08,.51,.071)*slots*(.21+.93*heat);
   shell+=vec3(.72,.26,.049)*lip*heat;
   shell*=.45+.24*etch+.47*abs(N.x);
   shell+=vec3(1.58,.42,.084)*exp(-17.*abs(slag-.49))*heat;
   float pool=smoothstep(.37,.65,.68*fissure+.32*slag+.045*sin(.8*t+u.x));
   steel=mix(shell,vec3(.096,.012,.003)*(.46+etch),scale*.9)*(.56+.55*oxide);
   steel+=vec3(1.85,.7,.115)*pool*pool*pulse*(.58+.42*oxide);
   steel*= (.71+.31*abs(N.x))*(.73+.43*stock);
   steel/=1.+steel*vec3(.14,.43,.53);
   steel*=.16+.84*mortar;
   steel+=vec3(.82,.23,.018)*lip*(.35+.65*pool);
   steel*=.45+.55*smoothstep(.04,.34,bevel);
  }else if(j>16){
   float strap=abs(mod(w.y+shift.y+.43,.86)-.43);
   steel*=.18+.39*rust;
   steel+=warm*.33*exp(-46.*bevel)*rust;
   steel*=.33+.67*smoothstep(.045,.066,strap);
   steel+=warm*.16*exp(-85.*abs(strap-.055));
  }
  if(!core){
   float clearance=abs(w.y+shift.y)-2.51;
   float bounced=exp(-1.25*max(0.,clearance))*(.25+.75*oxide)*pulse;
   steel+=vec3(1.,.21,.025)*bounced*(.033+.42*abs(N.y)+.14*exp(-bevel*65.));
   steel*=.58+.32*rust;
  }
  apparatus=steel;
 }
 if(nearest<43.){
  c=apparatus;depth=nearest;id=2.;
 }
 float gate=box(delta,vec2(spread,2.51));
 float scatter=exp(-1.93*max(0.,gate));
 c+=vec3(1.,.27,.04)*pulse*(.115*scatter+.076*exp(-.49*max(0.,gate)))*(.49+plume);
 c+=vec3(1.,.38,.062)*.17*exp(-2.8*abs(gate))*pulse;
 c+=warm*.039*exp(-.53*max(.0,halo-2.));
 for(int i=0;i<5;i++){
  float j=float(i);
  vec2 uvS=m*vec2(3.,.71)+vec2(sin(t+j),t*(1.17+.4*j));
  float k=H(floor(uvS)+seed+j);
  vec2 s=fract(uvS)-vec2(.18+.64*k,.51);
  float spark=.69*exp(-length(s*vec2(21.,13.)));
  c+=vec3(2.2,.77,.14)*spark*(1.+3.*plunge)*step(.94-.27*plunge,k)*smoothstep(.0,4.,-m.y)*exp(-.22*abs(m.x-2.));
 }

 for(int i=0;i<5;i++){
  float j=float(i);
  vec2 dust=(ro.xy+(24.-j*3.1-ro.z)*rd.xy/rd.z)*.76;
  dust.y-=t*.19;
  dust.x+=.11*sin(dust.y+t*.71+j);
  float r=H(floor(dust)+seed+j);
  vec2 f=fract(dust)-vec2(.21+.61*r,.21+.63*H(floor(dust)+j+7.));
  c+=mix(aqua,pink,smoothstep(-3.,6.,m.x))*(.61*exp(-length(f)*109.)+.043*exp(-length(f)*24.))*smoothstep(.72,.93,r);
 }
 vec2 g=ro.xy+(15.-ro.z)*rd.xy/rd.z;
 aa=7.6/iResolution.y;
 float edge=abs(g.x)-9.;
 float band=abs(g.y-5.66)-.46;
 float pillar=abs(abs(g.x)-8.84)-.52;
 float frame=min(-edge,min(band,pillar));
 float rib=min(abs(g.x+6.35),abs(g.x-7.52));
 frame=min(frame,rib-.071);
 float scratches=fb(g*vec2(5.,.48)+seed);
 c*=.87+.16*scratches;
 c+=aqua*.004*(1.+sin(1.2*g.x))*(.2+scratches);
 if(frame<.12){
  vec3 steel=factory(g+vec2(2.,.7),7.,.51)*(.26+scratches);
  steel+=aqua*.064*exp(-abs(frame)*19.)*scratches;
  steel+=.028*warm*exp(-4.*abs(abs(g.x)-8.23));
  steel+=warm*radiant*(.28+scratches)*(.015+.27*exp(-abs(frame)*67.));
  c=mix(c,steel,cover(frame));depth=15.;id=1.;
 }
 for(int i=0;i<12;i++){
  float j=float(i);
  float s=H(vec2(j,seed));
  float h=g.y-5.58+2.76*s-.032*(g.x+3.)*(g.x+3.)-.25*j;
  float wire=abs(h)-.011-.067*s;
  float facing=1.-smoothstep(-.007,.009,h);
  vec3 braid=vec3(.002,.006,.009)*(.57+scratches);
  braid+=warm*radiant*(.16+scratches)*facing*(.042+.32*exp(-abs(wire)*122.));
  c=mix(c,braid,cover(wire));
 }
 // Service deck. Individual grating braces, railings and two workers.
 vec2 w=ro.xy+(10.-ro.z)*rd.xy/rd.z;
 w.y+=1.64;
 aa=5./iResolution.y;
 float x=mod(w.x+.57,1.14)-.57;
 float beam=abs(w.y+.104)-.098;
 float rail=min(abs(w.y-.55)-.017,abs(w.y-.27)-.01);
 rail=min(rail,max(abs(x)-.018,abs(w.y-.27)-.28));
 float truss=max(abs(w.y+.44)-.26,abs(abs(x)*.91+w.y+.22)-.038);
 beam=min(beam,min(truss,abs(w.y+.73)-.054));
 float wall=min(beam,rail);
 float lines=abs(mod(w.y+.42,.054)-.027)-.009;
 wall=min(wall,max(abs(w.y+.186)-.11,lines));
 float stanchion=abs(mod(w.x+.28,3.42)-1.71);
 wall=min(wall,max(stanchion-.054,abs(w.y+.12)-.71));
 wall=min(wall,max(stanchion-.071,abs(w.y-.636)-.047));
 c+=vec3(.8,.109,.019)*exp(-36.*length(vec2(stanchion,w.y-.671)));
 vec3 metal=vec3(.002,.005,.008)+aqua*.021*exp(-abs(w.y)*13.)+warm*.081*exp(-abs(w.y+.01)*61.)*smoothstep(-2.,3.,w.x);
 float wireY=w.y+.83+.29*(1.-pow(abs(mod(w.x+.28,3.42)-1.71)/1.71,2.));
 wall=min(wall,min(abs(wireY)-.013,abs(wireY+.047+.035*sin(w.x*4.))-.009));
 float bolt=length(vec2(abs(x)-.068,w.y+.099));
 float wear=fb(w*vec2(17.,39.));
 metal*=.52+.81*wear;
 metal+=warm*wear*(.087*exp(-abs(bolt-.023)*165.)+.07*exp(-abs(w.y-.565)*149.)+.04*exp(-abs(beam)*116.));
 metal+=vec3(.062,.027,.004)*step(.5,fract(w.x*4.+w.y*4.))*cover(abs(w.y+.163)-.026)*smoothstep(.38,.65,wear);
 float spill=radiant*(.42+wear);
 float upper=max(exp(-abs(w.y-.565)*146.),exp(-abs(w.y-.282)*161.));
 float footShade=smoothstep(.08,.27,min(abs(w.x+1.37),abs(w.x+.91)));
 metal+=vec3(1.,.275,.048)*spill*(.048*exp(-abs(wall)*73.+min(0.,w.y*1.4))+
      .47*upper+.81*exp(-abs(w.y)*140.)*(.22+.78*footShade)+.081*exp(-abs(w.y+.69)*88.));
 metal+=warm*.16*spill*exp(-abs(x+.013*sign(delta.x))*155.)*step(.0,w.y);
 c=mix(c,metal,cover(wall));
 c+=vec3(1.,.204,.019)*.048*spill*exp(-abs(w.y)*16.)*footShade;
 for(int i=0;i<2;i++){
  vec2 h=w-vec2(-1.37+.46*float(i),0.);
  if(abs(h.x)>.52||abs(h.y-.46)>.55)continue;
  // The spotter leans into a hand signal, the operator carries a radio.
  h.x-=.006*sin(1.92*t+float(i))*smoothstep(.38,.68,h.y);
  float y=h.y;
  if(i==1)h.x+=(.09-.16*command)*y;
  float arm=seg(h,vec2(-.065,.67),vec2(-.128,.523))-.037;
  vec2 glove=i==0?vec2(-.13,.383):vec2(-.087,.442);
  arm=min(arm,seg(h,vec2(-.128,.523),glove)-.029);
  arm=min(arm,length((h-glove)*vec2(1.17,.87))-.037);
  if(i==1){
   arm=min(arm,seg(h,vec2(.05,.677),vec2(.194,.716))-.036);
   arm=min(arm,seg(h,vec2(.194,.716),vec2(.306,.832))-.026);
   arm=min(arm,length(h-vec2(.314,.843))-.031);
   arm=min(arm,seg(h,vec2(.318,.849),vec2(.366,.875))-.011);
  }
  float head=length((h-vec2(.015,.794))*vec2(1.08,.82))-.058;
  float body=length((h-vec2(.0,.56))*vec2(1.,.43))-.096;
  body=min(body,box(h-vec2(0.,.448),vec2(.082,.090)));
  float human=min(head,body);
  for(int leg=0;leg<2;leg++){
   float signLeg=float(leg)*2.-1.;
   vec2 knee=vec2(signLeg*.069+.018,.224);
   vec2 ankle=vec2(signLeg*(i==1?.102:.073),.052);
   human=min(human,seg(h,vec2(signLeg*.048,.394),knee)-.047);
   human=min(human,seg(h,knee,ankle)-.039);
   human=min(human,box(h-ankle-vec2(.018,-.024),vec2(.056,.027)));
  }
  human=min(human,box(h-vec2(-.098,.568),vec2(.046,.11))-.011);
  human=min(human,box(h-vec2(-.085,.405),vec2(.041,.05)));
  human=min(human,box(h-vec2(.069,.795),vec2(.019,.033)));
  human=min(human,arm);
  human=min(human,box(h-vec2(.028,.837),vec2(.076,.009)));
  if(i==0){
   human=min(human,seg(h,vec2(.067,.673),vec2(.134,.538))-.036);
   human=min(human,seg(h,vec2(.134,.538),vec2(.114,.676))-.029);
   human=min(human,box(h-vec2(.108,.692),vec2(.026,.043)));
   human=min(human,seg(h,vec2(.129,.728),vec2(.155,.799))-.007);
  }
  human=min(human,box(h-vec2(.014,.837),vec2(.072,.012))-.006);
  human=min(human,box(h-vec2(-.055,.79),vec2(.018,.031)));
  vec3 jacket=mix(vec3(.002,.005,.009),warm*.089,smoothstep(.06,.09,h.x)*smoothstep(.3,.77,y));
  jacket+=warm*(.17+.13*wear)*exp(-abs(human)*124.)*smoothstep(-.09,.1,h.x);
  jacket+=vec3(.042,.021,.009)*cover(abs(abs(h.x)-.052)-.009)*cover(abs(y-.619)-.09);
  jacket+=warm*.33*cover(box(h-vec2(.074,.804),vec2(.015,.014)));
  jacket+=vec3(.09,.062,.026)*cover(min(abs(y-.536),abs(y-.136))-.012)*wear;
  jacket+=aqua*.065*exp(-abs(h.x+.14)*111.);
  float rim=exp(-abs(human)*156.);
  jacket+=vec3(1.,.35,.057)*spill*rim*(.14+.73*smoothstep(-.02,.08,h.x));
  jacket+=warm*spill*.35*cover(box(h-vec2(.046,.848),vec2(.052,.007)));
  c=mix(c,jacket,cover(human));
 }
 for(int i=0;i<2;i++){
  vec2 post=ro.xy+((5.+float(i)*1.5)-ro.z)*rd.xy/rd.z;
  float side=i==0?-1.:1.;
  float dx=post.x-side*(3.8+float(i)*1.45);
  float pipe=abs(dx)-.29;
  float grate=abs(mod(post.y,.56)-.28)-.033;
  pipe=min(pipe,max(abs(dx)-.34,grate));
  float streak=n(post*vec2(106.,4.));
  vec3 casing=vec3(.001,.003,.005)+aqua*.017*exp(-abs(dx+.19*side)*21.);
  casing+=warm*.061*exp(-abs(dx+.265*side)*68.);
  casing*=.33+streak*.41+scratches*.68;
  casing*=.22+.78*smoothstep(.0,.032,grate);
  casing+=aqua*.036*exp(-abs(grate)*171.)*streak;
  c=mix(c,casing,cover(pipe));
 }
 // A nearer access ladder and hoist chains.
 vec2 fg=ro.xy+(7.4-ro.z)*rd.xy/rd.z;
 float ladder=abs(abs(fg.x+4.12)-.266)-.027;
 ladder=min(ladder,max(abs(fg.x+4.12)-.26,abs(mod(fg.y,.236)-.118)-.019));
 float chain=min(abs(fg.x-4.31),abs(fg.x-4.58))-.012-.009*cos(44.*fg.y);
 float iron=min(ladder,chain);
 vec3 access=vec3(.001,.004,.006)+warm*spill*(.013+.16*exp(-abs(iron)*142.));
 c=mix(c,access,cover(iron));
 c+=vec3(.002,.006,.008)*smoothstep(1.,6.,g.y);
 c*=1.35-.36*dot(uv,uv);
 c=pow(1.-exp(-max(c,0.)*2.1),vec3(.48));
 if(iDebug==1)c=vec3(depth/48.);
 if(iDebug==2)c=vec3(.3,.68,.5)*id;
 color=vec4(c+.016*(H(fragCoord)-.5),1.);
}
