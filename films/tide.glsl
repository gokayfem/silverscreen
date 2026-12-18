// The drowned nave. Metres, Y up. Arch bays are folded around the nearest pier.
float hash21(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),u.x),mix(hash21(i+vec2(0,1)),hash21(i+1.),u.x),u.y);
}
float stone(vec2 p){
 float f=0.;float a=.52;
 for(int i=0;i<5;i++){f+=a*noise2(p);p=mat2(1.72,1.17,-1.17,1.72)*p+5.;a*=.51;}
 return f;
}
float arch(float x,float y,float r){
 return length(vec2(abs(x)+.58*r,max(y,0.)))-1.58*r;
}
float scene(vec3 p){
 float x=abs(p.x),y=p.y,z=abs(mod(p.z-1.,8.)-4.);
 vec2 q=abs(vec2(x-6.,z));
 float base=max(.0,1.-y)*.45+.23*max(0.,1.-abs(y-8.)*2.);
 base+=.075*(1.-smoothstep(.05,.13,abs(y-1.02)))+.08*(1.-smoothstep(.06,.14,abs(y-7.64)));
 float pier=min(length(q)-.84,length(vec2(max(q.x,q.y)-.77,min(q.x,q.y)))-.32)-base;
 pier=min(pier,length(abs(q-.60)-.0)-.244-base);
 float rib=max(abs(arch(x,y-8.,5.3))-.44,z-.47);
 float wall=max(-arch(4.-z,y-7.,3.22),q.x-.6);
 float border=max(abs(arch(4.-z,y-7.,3.22))-.23,q.x-.83);
 float apse=max(abs(p.z-36.5)-.5,arch(x,y-3.,2.15)*-1.);
 // Faceted shafts and a secondary row of engaged piers in the ambulatory.
 vec2 qa=vec2(abs(q.x-.8),abs(q.y-.51));
 pier=min(pier,length(qa)-.163-base);
 pier=min(pier,length(vec2(q.x-.16,q.y-1.04))-.122-base);
 float plinth=max(max(q.x,q.y)-1.17-.14*max(.0,.46-y),y-.28);
 plinth=min(plinth,max(max(q.x,q.y)-1.22,abs(y-.30)-.055));
 pier=min(pier,plinth);
 float band=min(abs(y-1.19),min(abs(y-1.42),abs(y-7.2)));
 pier=min(pier,max(length(q)-1.205,band-.035));
 float niche=abs(arch(4.-z,y-7.,3.22));
 border=min(border,length(vec2(niche-.21,q.x-.8))-.095);
 border=min(border,length(vec2(niche-.51,q.x-.69))-.089);
 float aisleP=length(vec2(x-10.,z))-.72;
 pier=min(pier,aisleP);
 float screen=abs(p.z-37.1);
 float mullion=min(abs(mod(x+.389,.78)-.389)-.042,abs(y-3.34)-.054);
 mullion=min(mullion,abs(length(vec2(mod(p.x+.39,.78)-.39,y-3.45))-.39)-.05);
 apse=min(apse,max(screen-.076,max(mullion,max(x-2.2,y-5.87))));

 float stepD=max(max(x-1.7,abs(p.z-22.)-2.5),y-.46);
 float aisle=max(-arch(abs(mod(p.z,8.)-4.),y-6.,2.4),abs(x-11.)-.54);
 float roof=18.-y;
 stepD=min(stepD,max(max(x-2.,abs(p.z-22.)-2.83),y-.27));
 stepD=min(stepD,max(max(x-2.35,abs(p.z-22.)-3.16),y-.08));

 // Three orders of engaged columns, recessed jambs and mouldings.
 float ring=abs(length(vec2(x,p.y-11.))-4.13);
 float trim=min(max(ring-.14,abs(p.z-35.86)-.18),max(abs(ring-.34)-.056,abs(p.z-35.9)-.11));
 float jamb=abs(arch(x,y-3.,2.15));
 trim=min(trim,max(jamb-.23,abs(p.z-35.9)-.23));
 trim=min(trim,max(abs(jamb-.37)-.065,abs(p.z-35.79)-.18));
 float bead=abs(arch(x,y-8.,5.3));
 rib=min(rib,length(vec2(bead-.39,z-.48))-.12);
 rib=min(rib,length(vec2(bead-.16,z-.53))-.085);
 float flute=length(vec2(q.x-1.01,abs(q.y-.29)-.12))-.109-base;
 pier=min(pier,flute);
 pier=min(pier,length(vec2(q.x-.46,q.y-.81))-.165-base);
 float collar=min(abs(y-1.27),abs(y-7.36));
 pier=min(pier,max(length(q)-1.18-.09*base,collar-.052));
 pier=min(pier,max(length(q)-1.24,abs(y-7.98)-.176));
 // A processional walkway just beneath the waterline.
 float slab=5.;
 if(y<1.7){
   vec2 k=p.xz*vec2(1.06,1.37); k.x+=.5*mod(floor(k.y),2.);
   float seed=hash21(floor(k));
   vec2 a=fract(k)-.5;
   float top=.019+.083*(seed-.5)+.091*a.x*(seed-.5)-.077*smoothstep(7.,16.,p.z);
   slab=max(max(abs(a.x)-.483,abs(a.y)-.483)*.72,max(y-top,x-1.74-.18*seed));
   slab=min(slab,max(x-1.76,y+.012));
 }
 float candle=12.;
 if(p.z>18.&&p.z<26.&&x<2.){
  vec2 k=vec2(x,p.z)-vec2(.92,21.69);
  float b=length(k);
  float column=max(b-.029,abs(y-1.85)-.54);
  candle=min(column,max(b-.082,abs(y-2.34)-.036));
  candle=min(candle,max(b-.043,abs(y-2.44)-.09));
  candle=min(candle,max(b-.105+.42*(y-1.36),abs(y-1.44)-.086));
  candle=min(candle,max(length(vec2(b-.268,y-2.13))-.025,abs(k.y)-.021));
  candle=min(candle,max(length(vec2(abs(k.x)-.268,k.y))-.032,abs(y-2.19)-.117));
 }
 float altar=max(max(abs(p.z-22.)-.52,x-1.14),y-1.26);
 altar=min(altar,max(max(abs(p.z-22.)-.61,x-1.23),abs(y-1.28)-.084));
 altar=min(altar,max(max(abs(p.z-22.)-.56,x-1.21),abs(y-.58)-.08));
 return min(min(min(altar,candle),trim),min(slab,min(min(roof,aisle),min(min(min(pier,rib),min(wall,border)),min(apse,stepD)))));
}
vec3 normalAt(vec3 p){
 vec2 e=vec2(.009,0);
 return normalize(vec3(scene(p+e.xyy)-scene(p-e.xyy),scene(p+e.yxy)-scene(p-e.yxy),scene(p+e.yyx)-scene(p-e.yyx)));
}
float rose(vec2 p){
 float r=length(p),a=atan(p.y,p.x);
 vec2 q=r*vec2(cos(mod(a+.261799,.523598)-.261799),sin(mod(a+.261799,.523598)-.261799));
 float d=min(abs(r-3.95)-.13,abs(r-1.)-.09);
 d=min(d,abs(length(q-vec2(3.08,0))-.78)-.075);
 d=min(d,abs(length((q-vec2(1.85,0))*vec2(.46,1))-.381)-.064);
 d=min(d,abs(q.y)-.064);
 d=max(d,.8-r);
 d=min(d,abs(r-.81)-.057);
 d=min(d,abs(r-.28)-.041);
 d=min(d,abs(length(q-vec2(.575,0))-.159)-.032);
 return smoothstep(-.038,.038,d);
}
// Mortar joints, spalling, mineral inclusions and rain streaks share one mapping.
float relief(vec2 a){
 vec2 b=(a+.016*(noise2(a*15.)-.5))*vec2(.885,1.87);
 b.x+=.5*mod(floor(b.y),2.);
 vec2 w=abs(fract(b)-.5);
 float seam=1.-smoothstep(.0,.026,min((.5-w.x)*1.13,(.5-w.y)*.535));
 return .34*seam+.19*hash21(floor(b))+.48*stone(a*5.1)+.16*noise2(a*74.)+.06;
}
float aperture(vec3 p){
 // Back-project the solar direction onto the south arcade.
 float dx=6.-p.x;
 vec2 w=p.zy+dx*vec2(.48,.51);
 float x=mod(w.x-1.,8.)-4.;
 float opening=1.-smoothstep(2.58,2.88,arch(4.-abs(x),w.y-6.,3.12)+3.12);
 opening*=smoothstep(.05,.25,abs(mod(x+.76,1.52)-.76));
 opening*=smoothstep(6.5,6.8,w.y)*(1.-smoothstep(9.,9.5,w.y));
 opening*=.1+.9*smoothstep(.042,.11,abs(mod(w.y,.83)-.415));
 return opening*smoothstep(.4,1.,dx);
}
vec3 stained(vec2 a){
 float r=length(a),theta=atan(a.y,a.x);
 float frame=rose(a);
 // Mirrored lancets with garnet quatrefoils and gold fillets.
 float u=abs(fract(theta*1.909859+.5)-.5)*.523599;
 vec2 q=r*vec2(cos(u),sin(u))-vec2(3.08,0.);
 float med=length(q);
 float petal=length(vec2(max(abs(q.x),q.y)-.264,min(abs(q.x),q.y)));
 vec2 k=vec2(3.*r+cos(theta*24.)*.28,theta*7.639437);
 // Lead strips keep a constant width in metres towards the hub.
 vec2 f=(.5-abs(fract(k)-.5))*vec2(.333333,max(.14,r*.13090));
 float seg=min(min(f.x,f.y),min(abs(petal-.236),abs(med-.60)));
 float aa=clamp(14./iResolution.y,.006,.057);
 float lead=.045+.955*smoothstep(.019-aa,.019+aa,seg);
 float pane=hash21(floor(k));
 vec3 glass=mix(vec3(.008,.029,.245),vec3(.043,.47,.68),pane*pane);
 if(petal<.23||r<.79||abs(r-1.73)<.21)glass=vec3(.62,.013,.025);
 if(abs(med-.60)<.085||r<.30||med<.137||abs(r-2.4)<.09||abs(r-.91)<.12)
   glass=vec3(1.15,.49,.082);
 if(abs(r-1.28)<.11||abs(med-.48)<.045)glass=vec3(.47,.81,.84);
 return .004+frame*glass*lead*(.74+1.32*pane)*(.44+1.16*noise2(a*11.));
}
// Solar disc blurs the leadwork with distance from the apse.
vec3 roseSpill(vec3 p){
 float path=36.-p.z;
 vec2 a=p.xy-vec2(0.,11.)+path*vec2(-.151,.56);
 float r=length(a);
 if(r>4.4||path<=0.)return vec3(0.);
 float blur=.061+.009*path;
 float theta=atan(a.y,a.x);
 float u=abs(fract(theta*1.909859+.5)-.5)*.523599;
 float med=length(r*vec2(cos(u),sin(u))-vec2(3.08,0.));
 float lobes=1.-smoothstep(.32-blur,.32+blur,med);
 float red=max(lobes,1.-smoothstep(.0,blur+.2,min(abs(r-1.73),max(0.,r-.56))));
 float amber=1.-smoothstep(.0,blur+.096,min(abs(med-.60),abs(r-2.4)));
 vec3 light=mix(vec3(.06,.24,.83),vec3(1.,.043,.06),red);
 light=mix(light,vec3(1.,.51,.084),amber);
 float shadow=min(r*abs(sin(u)),min(abs(r-1.),abs(med-.78)));
 return light*(.26+.74*smoothstep(.0,blur+.063,shadow))*(1.-smoothstep(3.76,4.24,r));
}
vec3 beauty(vec3 ro,vec3 rd,out float depth,out float matID){
 float t=0.;bool wet=false, hit=false;
 float tw=rd.y<0.?-ro.y/rd.y:100.;
 vec3 w=vec3(0.);
 float incidence=1.;
 vec2 slope=vec2(0.);
 for(int i=0;i<155;i++){
  if(t>=tw){
   w=ro+rd*tw; wet=true;
   float waterVar;
   vec3 ripples=seaNormal(w.xz*1.65,max(.006,tw*2.15/iResolution.y),waterVar);
   vec2 deltaRing=w.xz-vec2(.32,13.8);
   float waveRadius=length(deltaRing)-1.08*(filmTime-7.4);
   ripples.xz+=deltaRing/max(.1,length(deltaRing))*.33*sin(waveRadius*17.)*exp(-2.3*abs(waveRadius));
   vec3 poolN=normalize(mix(vec3(0.,1.,0.),ripples,.11));
   incidence=clamp(-dot(rd,poolN),.0,1.);
   slope=poolN.xz;
   rd=reflect(rd,poolN); rd.y=max(.0008,rd.y);
   ro=w-rd*tw;t=tw;tw=100.;continue;
  }
  vec3 pos=ro+rd*t;
  if(t>51.||abs(pos.x)>12.||pos.y>20.)break;
  float d=scene(pos);
  if(d<.001+.0002*t){hit=true;break;}
  t+=d*.92;
 }
 vec3 p=ro+t*rd;
 vec3 sun=vec3(1.,.635,.306),cool=vec3(.38,.61,.78);
 vec3 c=vec3(.045,.062,.072);
 depth=t;matID=0.;
 if(hit){
  vec3 n=normalAt(p);
  vec2 a=abs(n.y)>.76?p.xz:vec2(p.x+.87*p.z,p.y);
  float h=relief(a);
  vec2 g=vec2(relief(a+vec2(.006,0.)),relief(a+vec2(0.,.006)))-h;
  vec3 tangent=abs(n.y)>.76?vec3(g.x,0.,g.y):vec3(g.x,g.y,.87*g.x);
  vec3 N=normalize(n+1.55*(tangent-n*dot(n,tangent)));
  float chips=stone(a*3.7);
  float salt=stone(a*vec2(2.8,.35));
  float run=noise2(a*vec2(17.,.69));
  float tideHeight=p.y-.61+.68*(salt-.5)+.17*(chips-.5)+.11*(run-.5);
  float damp=1.-smoothstep(-.33,.21,tideHeight);
  float film=damp*smoothstep(.21,.57,.56*run+.44*chips);
  vec3 albedo=mix(vec3(.074,.079,.07),vec3(.43,.345,.24),smoothstep(.17,.83,salt*.53+chips*.81));
  albedo*=clamp(h*1.7-.31,.18,1.25)*mix(1.,.41,damp);
  float soot=smoothstep(.49,.78,.71*salt+.29*run);
  albedo*=mix(vec3(1.05),vec3(.42,.52,.53),soot);
  albedo+=vec3(.18,.162,.132)*smoothstep(.39,.69,chips)*(1.-smoothstep(.01,.098,abs(tideHeight-.11)));
  albedo*=mix(vec3(1.),vec3(.50,.79,.62),damp*soot);
  // Gilded quatrefoil arcade on the altar frontal.
  if(abs(p.x)<1.14&&abs(p.z-21.48)<.013&&p.y>.66&&p.y<1.196){
    vec2 v=abs(vec2(mod(p.x+.228,.456)-.228,p.y-.93));
    float foil=length(vec2(max(v.x,v.y)-.091,min(v.x,v.y)))-.077;
    float gild=min(abs(foil),min(abs(length(v)-.195),abs(v.y-.224)));
    albedo*=mix(.23,.76,smoothstep(-.02,.01,foil));
    albedo+=vec3(.89,.44,.096)*(1.-smoothstep(.01,.033,gild));
  }
  vec2 tile=p.xz;
  if(p.y<.11&&abs(p.x)<1.93){
   float band=abs(abs(p.x)-1.36);
   float motif=length(vec2(abs(p.x)-1.36,mod(p.z,.34)-.17));
   float line=min(min(abs(band-.172),abs(band-.198)),abs(motif-.137));
   float mark=smoothstep(.33,.72,chips)*(.95-.95*smoothstep(.005,.017,line));
   albedo=mix(albedo,vec3(.57,.36,.12),mark);
  }
  float ao=clamp(.29+.36*scene(p+n*.26)/.26+.35*scene(p+n*1.27)/1.27,.10,1.);
  vec3 l=normalize(vec3(1.,.51,.48));
  float ndl=max(dot(N,l),0.);
  float vis=aperture(p);
  if(p.x>5.)vis=.05;
  if(ndl*vis>.01){
   float d=.048;
   for(int j=0;j<22;j++){
    vec3 v=p+n*.024+l*d;
    if(v.x>5.9)break;
    float r=scene(v);vis=min(vis,clamp(r*12./d,0.,1.));
    if(vis<.01)break;
    d+=max(.026,r);
   }
  }
  float spec=pow(max(0.,dot(N,normalize(l-rd))),mix(21.,74.,damp));
  float windowLight=pow(max(dot(N,normalize(vec3(0.,11.,36.)-p)),0.),1.2);
  c=albedo*ao*(cool*(.035+.157*windowLight+.087*max(N.y,0.))+sun*.065*max(-N.y,0.));
  // Warm bounce off the opposite arcade and light from the nearest pendant.
  vec3 lamp=vec3(3.85-abs(p.x),3.9+.82*mod(floor((p.z-9.)/8.),2.)-p.y,4.-mod(p.z-9.,8.));
  lamp.x*=sign(p.x);
  float bounce=smoothstep(3.,9.,p.y)*(.28+.72*max(0.,dot(N,normalize(vec3(-p.x,-4.,2.)))));
  c+=albedo*ao*(vec3(.25,.191,.129)*bounce+vec3(1.,.40,.106)*max(dot(N,normalize(lamp)),0.)*1.52/(.8+dot(lamp,lamp)));
  c+=albedo*ao*roseSpill(p)*(.065+1.23*max(0.,dot(N,normalize(vec3(-.151,.56,1.)))));
  c+=sun*vis*(.9+4.*smoothstep(19.,28.,filmTime))*(albedo*ndl+(.065+.43*damp)*spec);
  vec3 fire=vec3(abs(p.x)-.92,p.y-2.36,p.z-21.69);
  c+=albedo*vec3(1.,.3,.063)*1.2/(.15+dot(fire,fire))*max(dot(-normalize(fire),N),0.);
  if(p.y<.105&&abs(p.x)<1.96&&N.y>.6){
   vec3 R=reflect(rd,normalize(mix(n,N,.13)));
   vec2 spot=(p+R*((36.-p.z)/R.z)).xy-vec2(0.,11.);
   float pool=exp(-.08*dot(spot,spot));
   c+=cool*(.003+.26*pool)*pow(1.-abs(rd.y),3.);
  }
  c+=cool*.076*ao*pow(max(dot(reflect(rd,N),normalize(vec3(0.,11.,36.)-p)),0.),15.)*damp;
  c+=ao*albedo*vec3(.26,.43,.51)*damp*(.18+.82*pow(1.-clamp(dot(-rd,N),0.,1.),3.));
  if(film>.01&&abs(p.x)>3.){
   vec3 sheen=reflect(rd,normalize(mix(n,N,.37)));
   float streak=pow(max(0.,dot(sheen,normalize(lamp))),26.);
   float rim=pow(1.-clamp(-dot(n,rd),0.,1.),4.);
   c+=film*ao*(vec3(.32,.127,.028)*streak+cool*(.012+.112*rim));
  }
  matID=1.;
  if(p.z>35.96 && length(p.xy-vec2(0.,11.))<4.){c=stained(p.xy-vec2(0.,11.));matID=2.;}
 }else if(p.z>38.)c=vec3(.26,.33,.39)*(.4+1.5*smoothstep(-.15,.13,rd.y));
 float fog=1.-exp(-.0085*t);
 c=mix(c,vec3(.019,.036,.048),fog);
 float shaft=0.;
 float jitter=hash21(gl_FragCoord.xy);
 for(int j=0;j<52;j++){
  float f=(float(j)+jitter)/52.;
  vec3 b=ro+rd*f*min(t,35.);
  shaft+=aperture(b)*exp(-.033*f*t)*smoothstep(-.3,.4,b.y);
 }
 c+=sun*shaft*min(t,35.)*(.00007+.00049*smoothstep(20.,28.,filmTime));
 vec3 proj=ro+rd*((36.-ro.z)/rd.z);
 // Amber lamps hanging from the nave arches.
 for(int j=0;j<6;j++){
  float side=j<3?-1.:1., k=float(j%3);
  float Z=13.+8.*k;
  vec3 a=ro+rd*((Z-ro.z)/rd.z);
  vec2 v=a.xy-vec2(side*3.85,3.9+.82*mod(k,2.));
  if(t>(Z-ro.z)/rd.z){
   float H=abs(v.x);
   float chain=max(H-.014-.013*abs(sin(48.*v.y)),.48-v.y);
   float link=max(abs(H-.16+.31*(v.y-.27))-.012,abs(v.y-.52)-.25);
   float cap=max(H-.22+.57*(v.y-.23),abs(v.y-.32)-.081);
   float lid=max(H-.245,abs(abs(v.y)-.23)-.024);
   float body=max(H-.181,abs(v.y)-.24);
   float detail=max(abs(H-.11)-.012,abs(v.y)-.24);
   float grille=max(abs(abs(v.y)+.83*H-.222)-.009,body);
   float metal=min(min(min(chain,link),min(lid,cap)),min(detail,grille));
   float aa=.64*(Z-ro.z)/iResolution.y;
   float core=1.-smoothstep(-aa,aa,body);
   c=mix(c,vec3(2.8,.8,.135)*(.36+.23*noise2(v*33.)+1.48*exp(-9.*length(v*vec2(1.8,1.)))),core);
   c=mix(c,vec3(.021,.016,.008),1.-smoothstep(-aa,aa,metal));
   c+=vec3(1.,.37,.07)*(.28*exp(-length(v)*4.)+.054*exp(-length(v)*1.65));
  }
 }
 float halo=length(proj.xy-vec2(0.,11.));
 c+=cool*.119*exp(-.32*max(halo-2.,0.))*smoothstep(17.,34.,t);
 c+=sun*.23*exp(-.49*length(proj.xy-vec2(0.,2.)))*smoothstep(16.,36.,t);
 for(int j=0;j<6;j++){
  float side=j<3?-1.:1., k=float(j%3)-1.;
  vec3 delta=vec3(side*(.92+.268*k),2.576-.223*abs(k),21.69)-ro;
  float along=dot(delta,rd);
  vec3 diff=rd*along-delta;
  float dist=length(diff);
  float flame=length(diff*vec3(1.,.36,1.));
  float intensity=smoothstep(14.4+.26*float(j),14.95+.26*float(j),filmTime)*.84+.16*sin(8.*iTime+12.*float(j));
  if(t>along-.12)c+=vec3(1.,.365,.064)*intensity*(5.*exp(-flame*78.)+.27*exp(-dist*6.3));
 }
 if(wet){
  // Unpolarized Fresnel reflectance at the air-water interface.
  float transmitted=sqrt(.77778+incidence*incidence);
  vec2 incident=incidence*vec2(1.,1.77778);
  vec2 pol=(incident-transmitted)/(incident+transmitted);
  float fresnel=.5*dot(pol,pol);
  vec3 scatter=roseSpill(w+vec3(slope.x,0.,slope.y)*5.)*(.044+.089*incidence);
  scatter*=clamp(1.+12.*slope.y,.55,1.56);
  c=mix(vec3(.002,.011,.013)+scatter,c,fresnel);
  matID=3.;
 }
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec3 focusAt;
 if(shotIndex==0){
  ro=vec3(-2.86+.93*travel,.5+.79*travel,4.+4.6*travel);
  focusAt=vec3(0.,2.3+3.45*travel,28.);
 }
 else if(shotIndex==1){
  ro=vec3(2.07-.81*travel,.48+.08*travel,9.+4.*travel);
  focusAt=vec3(-.4,.29+1.34*travel,22.);
 }
 else if(shotIndex==2){
  ro=vec3(-1.44+1.8*travel,1.62+.94*travel,15.+2.19*travel);
  focusAt=vec3(.25,2.15+.82*travel,22.);
 }
 else {
  ro=vec3(.43-.81*travel,2.28+.95*travel,15.76-6.64*travel);
  focusAt=vec3(0.,6.31+4.1*travel,36.);
 }
vec3 fw=normalize(focusAt-ro);
 vec3 right=normalize(cross(vec3(0.,1.,0.),fw)),up=cross(fw,right);
 vec3 rd=normalize(fw*1.035+uv.x*right+uv.y*up);
 float t,m;
 vec3 c=beauty(ro,rd,t,m);
 c*=1.41*max(.28,1.-.57*dot(uv,uv));
 c=clamp((c*(2.51*c+.03))/(c*(2.43*c+.59)+.14),0.,1.);
 c=pow(c,vec3(.4545));
 if(iDebug==1)c=vec3(t*.022);
 if(iDebug==2)c=.48+.42*cos(m*1.78+vec3(1.,3.,5.));
 color=vec4(c+.013*(hash21(fragCoord)-.5),1.);
}
