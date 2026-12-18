float h(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(h(a),h(a+vec2(1,0)),b.x),mix(h(a+vec2(0,1)),h(a+1.),b.x),b.y);
}
float fb(vec2 p){
 float f=0.,w=.52;
 for(int i=0;i<7;i++){f+=w*n(p);w*=.51;p=mat2(1.75,1.13,-1.13,1.75)*p+3.11;}
 return f;
}
vec3 ro,rd;
vec3 normal=vec3(0.),pos=vec3(0.),size=vec3(0.);
float t=90.,id=0.,feature=1.;
const vec3 gold=vec3(1.,.58,.208),ion=vec3(.31,.79,1.);
vec3 flare=vec3(0.);
void hull(vec3 center,vec3 r,float material,float tilt){
 vec3 dir=rd,eye=ro-center;
 float s=sin(tilt),c=cos(tilt);
 mat2 spin=mat2(c,s,-s,c);
 dir.xy*=spin;eye.xy*=spin;
 vec3 d=-eye/dir,l=r/abs(dir);
 vec3 low=d-l,high=d+l;
 float f=max(low.x,max(low.y,low.z));
 if(f>.001&&f<t&&f<min(high.x,min(high.y,high.z))){
  normal=-sign(dir)*step(low.yzx,low)*step(low.zxy,low);
  pos=eye+f*dir;
  // Round the two exposed edges of a plate within a small machining radius.
  float bevel=min(.0055,min(r.x,min(r.y,r.z))*.21);
  normal=normalize(normal+sign(pos)*smoothstep(vec3(-bevel),vec3(0.),abs(pos)-r)*(1.-abs(normal)));
  normal.xy=spin*normal.xy;
  feature=2.*min(r.x,min(r.y,r.z));
  size=r; t=f;id=material;
 }
}
// Meridian / counterweight ring
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
const float PI=3.14159265;
void tube(float radius,float hw,float altitude,float hz,float type){
 float a=dot(rd.xy,rd.xy),b=dot(ro.xy,rd.xy);
 for(int j=0;j<2;j++){
  float s=float(j)*2.-1.;
  float r=radius+s*hw;
  float d=b*b-a*(dot(ro.xy,ro.xy)-r*r);
  if(d>0.){
   float l=(-b-s*sqrt(d))/a;
   vec3 p=ro+l*rd;
   if(l>.01&&l<t&&abs(p.z-altitude)<hz){
    normal=vec3(p.x*s/r,p.y*s/r,0.);
    pos=vec3(r*atan(p.y,p.x),p.z-altitude,0.);
    feature=2.*min(hw,hz); id=type;t=l;
   }
  }
 }
 float z=altitude-sign(rd.z)*hz;
 float l=(z-ro.z)/rd.z;
 vec2 p=ro.xy+rd.xy*l;
 if(l>.01&&l<t&&abs(length(p)-radius)<hw){
  normal=vec3(0.,0.,-sign(rd.z));id=type;
  pos=vec3(radius*atan(p.y,p.x),length(p)-radius,0.);
  feature=2.*min(hw,hz); t=l;
 }
}
vec3 world(vec2 uv,vec2 sun,float cam){
 vec2 q=uv-vec2(.28,-2.09);
 float r=2.203;
 float d=length(q)-r;
 float g=length(uv-sun);
 vec3 c=vec3(.004,.007,.016);
 vec2 stars=(uv+vec2(.04*cam,0.))*213.;
 c+=vec3(.73,.84,1.)*pow(h(floor(stars)),139.)*exp(-length(fract(stars)-.5)*7.);
 vec3 atmosphere=mix(vec3(.174,.48,.82),vec3(1.,.61,.24),exp(-abs(uv.x-sun.x)*4.));
 if(d<0.){
  float z=sqrt(max(.0,r*r-dot(q,q)));
  vec3 radial=vec3(q.x,q.y,z)/r;
  vec2 map=vec2(atan(q.x,q.y),asin(radial.z))*6.+vec2(.24*cam,1.11);
  map+=fract(vec2(.717,.342)*iSeed)*1.86;
  vec2 curl=vec2(fb(map*.77),fb(map*.69+17.));
  map+=(curl-.5)*.78;
  float a=fb(map*1.43);
  float f=fb(map*6.45);
  float density=a+.39*(f-.49);
  float cloud=smoothstep(.383,.649,density);
  // Sample toward the sun, keeping the low-frequency cast shadow displaced.
  float upSun=fb(map*1.43+vec2(.057,.028));
  float shadow=smoothstep(.36,.66,upSun+.14*(f-.49));
  float day=smoothstep(-.5,1.17,uv.x+.56*uv.y);
  float glitter=pow(max(0.,dot(radial,normalize(vec3(sun.x-.28,2.,.52)))),75.);
  vec3 sea=mix(vec3(.008,.042,.099),vec3(.066,.32,.46),day);
  sea+=vec3(1.,.53,.21)*glitter*(.63+f*.57);
  vec3 water=sea*(1.-shadow*.73);
  float crown=smoothstep(-.12,.16,density-upSun);
  vec3 vapor=mix(vec3(.13,.22,.36),vec3(1.1,.92,.71),day);
  vapor*=mix(vec3(.29,.41,.6),vec3(1.2,1.14,1.),crown)*(.67+.62*f);
  c=mix(water,vapor,cloud);
  // Slant optical depth increases rapidly toward the tangent.
  float air=1.-exp(-.105/max(.045,radial.z));
  c=mix(c,atmosphere*(.39+.38*day),air);
 }
 float limb=abs(d);
 vec3 rayleigh=exp(-limb*vec3(91.,68.,43.));
 c+=atmosphere*(.69*rayleigh+.73*exp(-limb*219.)+.079*exp(-limb*15.));
 c+=vec3(1.,.47,.135)*(.51*exp(-g*4.)+1.27*exp(-g*16.));
 c+=vec3(1.,.93,.69)*(1.-smoothstep(.026,.028,g));
 return c;
}
void station(){
 tube(2.81,.109,0.,.146,5.);
 tube(2.664,.026,0.,.057,6.);
 tube(2.511,.023,.0,.054,6.);
 tube(2.78,.036,.184,.026,6.);
 tube(2.921,.028,.128,.067,6.);
 tube(2.981,.021,-.059,.063,5.);
 tube(.223,.222,0.,.622,5.);
 tube(.281,.28,.015,.245,6.);
 tube(.325,.086,.117,.047,5.);
 tube(.182,.181,.707,.092,5.);
 tube(.122,.121,.878,.101,6.);
 tube(.081,.080,-.827,.28,6.);
 tube(.024,.023,.996,.221,6.);
 for(int i=0;i<8;i++){
  float a=PI*.25*float(i);
  vec3 v=vec3(cos(a),sin(a),0.);
  vec3 s=vec3(-v.y,v.x,0.);
  hull(v*1.458,vec3(1.251,.039,.029),1.,a);
  hull(v*1.458+s*.077,vec3(1.251,.012,.023),2.,a);
  hull(v*1.458-s*.077,vec3(1.251,.012,.023),2.,a);
  vec3 mid=v*1.48-ro;
  if(length(mid-rd*dot(mid,rd))<1.13){
   for(int k=0;k<12;k++){
    float side=mod(float(k),2.)*2.-1.;
    vec3 joint=v*(.74+.151*float(k));
    hull(joint-vec3(0,0,.033),vec3(.109,.009,.009),1.,a+side*.78);
    if(k%3==0)hull(joint,vec3(.018,.098,.047),3.,a);
   }
  }
  hull(v*.51,vec3(.194,.118,.071),3.,a);
  hull(v*1.79,vec3(.184,.079,.052),2.,a);
  hull(v*2.598,vec3(.233,.112,.112),3.,a);
  hull(v*2.89,vec3(.291,.081,.236),2.,a);
  hull(v*3.17,vec3(.147,.038,.036),3.,a);
  hull(v*3.29,vec3(.041,.149,.021),4.,a);
 }
 for(int i=0;i<64;i++){
  float a=float(i)*PI/32.;
  vec3 v=vec3(cos(a),sin(a),0.);
  vec3 delta=v*2.844-ro;
  float dist=dot(delta,rd);
  if(length(delta-rd*dist)>.492)continue;
  float r=h(vec2(float(i),1.));
  vec3 s=vec3(-v.y,v.x,0.);
  hull(v*2.825+vec3(0,0,.119),vec3(.146,.115,.067+r*.044),1.,a);
  hull(v*2.931+vec3(0,0,-.042),vec3(.071,.111,.092),3.,a);
  hull(v*2.717+s*.129,vec3(.218,.012,.203),2.,a);
  hull(v*2.877+s*.129,vec3(.115,.029,.25),3.,a);
  hull(v*2.744+vec3(0,0,.221),vec3(.045,.091,.018+.04*r),2.,a);
  // Insulated manifolds, twin radiator banks and occasional telemetry masts.
  vec3 deck=v*2.887+vec3(0,0,.193+.044*r);
  hull(deck-s*.058,vec3(.067,.029,.013),6.,a);
  hull(deck+s*.015,vec3(.067,.028,.013),6.,a);
  hull(v*2.64+s*.129,vec3(.018,.024,.216),1.,a);
  if(r>.78){
   hull(deck+s*.074,vec3(.026,.019,.05),3.,a);
   hull(deck+s*.074+vec3(0,0,.107),vec3(.005,.005,.081),1.,a);
  }
  if(r>.61){
   hull(v*3.063,vec3(.088,.064,.084),2.,a);
   hull(v*3.121,vec3(.041,.098,.042),1.,a);
  }
 }
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
  vec2 bearing;
 if(shotIndex==0){
  ro=vec3(0.,-7.72+1.31*travel,4.52-1.62*travel);
  bearing=vec2(-.25+.21*travel,.04+.08*travel);
 }
 else if(shotIndex==1){
  ro=vec3(0.,-5.61+.51*travel,2.19-.81*travel);
  bearing=vec2(-.31+.66*travel,.06-.18*travel);
 }
 else if(shotIndex==2){
  ro=vec3(0.,-4.33-.24*travel,1.57+1.73*travel);
  bearing=vec2(.45-.13*travel,.28-.18*travel);
 }
 else {
  ro=vec3(0.,-5.44-2.42*travel,3.57+1.83*travel);
  bearing=vec2(.16-.31*travel,.09-.08*travel);
 }

 float cam=(filmTime-12.)*.081;
 float phase=.047*filmTime+.37*smoothstep(12.,25.,filmTime);
 vec2 sun=vec2(.82-.24*smoothstep(14.,29.,filmTime),-.022+.17*smoothstep(16.,28.,filmTime));
 vec3 bg=world(uv,sun,cam);
 vec3 col=bg;
 vec2 screen=rot(-.29+.18*cam)*(uv-bearing);
 vec3 fw=normalize(-ro);
 rd=normalize(fw*1.359+vec3(screen.x,0,0)+cross(vec3(1.,0.,0.),fw)*screen.y);
 vec3 light=normalize(vec3(.88,.58,.301));
 ro.xy=rot(phase)*ro.xy;
 rd.xy=rot(phase)*rd.xy;
 light.xy=rot(phase)*light.xy;
 station();
 vec3 across=vec3(cos(phase),sin(phase),0.);
 vec3 high=cross(across,normalize(-ro));
 vec3 boom=ro+normalize(-ro)*1.08+across*(-.905-.419*cam)-high*.273;
 hull(boom,vec3(.038,.043,.88),7.,phase);
 hull(boom+.113*across,vec3(.009,.012,.88),2.,phase);
 hull(boom-vec3(0,0,.043),vec3(.148,.082,.022),3.,phase);
 hull(boom+.061*across,vec3(.004,.006,.88),6.,phase);
 hull(boom-.131*across,vec3(.018,.033,.88),6.,phase);
 for(int i=0;i<10;i++){
  float k=float(i)-3.;
  vec3 span=boom+vec3(0,0,k*.109);
  hull(span,vec3(.126,.014,.006),2.,phase);
  hull(span+.114*across,vec3(.017,.022,.013),3.,phase);
  hull(span-.011*across,vec3(.047,.047,.021),3.,phase);
  hull(span-vec3(0,0,.024),vec3(.044,.05,.002),2.,phase);
 }
 if(id>0.){
  vec3 p=ro+rd*t;
  vec2 st=id>4.5&&id<6.5?pos.xy:abs(normal.z)>.9?pos.xy:vec2(pos.x+pos.y,pos.z);
  vec2 grid=st*vec2(33.,51.)*(t<2.?3.12:1.);
  grid+=floor(fract(iSeed*vec2(.211,.453))*128.);
  vec2 f=fract(grid);
  float panel=h(floor(grid));
  float trim=h(floor(grid*.27));
  float detail=h(floor(grid*3.));
  float ao=.43+.57*smoothstep(.02,.121,min(f.x,f.y));
  // Foreshortening enlarges the pixel footprint on grazing surfaces.
  float pixel=t/(1.359*iResolution.y);
  float footprint=pixel*44.*(t<2.?3.12:1.)/max(.32,abs(dot(rd,normal)));
  float fine=1.-smoothstep(.12,.69,footprint);
  float resolved=smoothstep(.4,1.85,feature/pixel);
  panel=mix(.5,panel,1.-smoothstep(.48,1.65,footprint));
  float metal=(.326+.251*panel+.31*trim+.214*mix(.5,detail,fine))*mix(.911,ao,fine);
  if(id!=5.&&id!=6.){
   vec3 e=size-abs(pos);
   float edge=max(min(e.x,e.y),min(max(e.x,e.y),e.z));
   metal*=.76+.37*smoothstep(.0,.015,edge);
   float band=.004+.47*pixel;
   metal+=.31*(.004/band)*(1.-smoothstep(.0,band,edge));
  }
  vec3 paint=mix(vec3(.71,.79,.91),vec3(.97,.86,.74),trim);
  if(id==2.||id==6.)paint*=.445;
  if(id==3.)paint=mix(paint,vec3(.82,.421,.16),step(.38,trim));
  if(id==4.)paint=vec3(.081,.21,.42);
  float diffuse=max(.0,dot(normal,light));
  float visibility=1.;
  if(diffuse>.001&&t>2.){
   vec3 eye=ro,ray=rd,N=normal;
   float primary=t,material=id;
   ro=p+light*.0012;
   rd=light;
   t=12.;
   station();
   visibility=t<12.?.026:1.;
   ro=eye;rd=ray;normal=N;t=primary;id=material;
  }
  // Larger sections share thermal staining, exposed edges lose their paint.
  float stain=n(grid*.34+17.)*.69+n(grid*vec2(.82,.145))*.31;
  paint*=mix(vec3(.69,.59,.53),vec3(1.14),smoothstep(.19,.68,stain));
  vec2 seam=min(f,1.-f);
  float groove=min(seam.x,seam.y);
  float chips=(1.-smoothstep(.02,.105,groove))*smoothstep(.46,.78,n(grid*4.))*fine;
  paint=mix(paint,vec3(.76,.75,.69),chips);
  float port=step(.79,trim)*step(.22,f.x)*step(f.x,.78)*step(.18,f.y)*step(f.y,.8);
  metal*=1.-.64*port*fine;
  diffuse*=visibility;
  float gloss=mix(12.,32.,(.56+.44*fine)*resolved);
  float spec=pow(max(.0,dot(normal,normalize(light-rd))),gloss)*visibility*gloss/32.;
  // Broad blue planetary irradiance and warm interreflection from nearby panels.
  vec3 nadir=normalize(-high+.23*across);
  float bounce=.5+.5*dot(normal,nadir);
  vec3 indirect=vec3(.205,.224,.263)+vec3(.163,.351,.587)*bounce;
  indirect+=vec3(.128,.109,.082)*max(0.,normal.z);
  // Occlude sky fill around connectors where the spokes enter their housings.
  float radius=length(p.xy);
  float joint=min(abs(radius-.704),min(abs(radius-1.79)-.184,abs(radius-2.365)));
  float contact=(1.-smoothstep(.0,.094,joint))*(1.-smoothstep(.03,.065,abs(p.z)));
  float recess=smoothstep(2.48,2.71,radius)*(1.-smoothstep(2.84,3.03,radius));
  indirect*=1.-.34*contact-.27*recess*(1.-smoothstep(.066,.22,abs(p.z)));
  float fresnel=pow(1.-clamp(dot(normal,-rd),0.,1.),4.);
  float earthSpec=smoothstep(-.35,.78,dot(reflect(rd,normal),nadir));
  vec3 reflection=vec3(.19,.43,.74)*earthSpec*(.068+.45*fresnel);
  col=paint*metal*(indirect+vec3(2.29,1.835,1.29)*diffuse);
  col+=spec*vec3(1.,.81,.57)*(.78+.56*metal)+reflection*metal;
  // Integrate the luminous strips across the projected pixel width.
  float blur=clamp(footprint*.48,.018,.5);
  vec2 dist=abs(f-vec2(.5,.585));
  vec2 aperture=clamp((vec2(.34,.185)-dist)/(2.*blur)+.5,0.,1.);
  float windows=step(.82,panel)*step(.63,trim)*aperture.x*aperture.y;
  float power=filmTime-16.1-1.26*length(p.xy)-.88*p.z;
  col+=mix(ion,gold,step(.81,trim))*windows*(.18+.58*fine)*(.08+2.3*smoothstep(-.09,.31,power));
  col+=ion*exp(-6.*power*power)*(.058+.48*windows);
  col+=gold*.36*step(.947,h(floor(grid*vec2(.13,1.))))*fine*smoothstep(.7,.96,f.y);
  // Narrow braces share the pixel with the shadowed structure beneath them.
  col*=mix(.71,1.,resolved);
  if(t<2.)col*=.26;
 }
 float blaze=length(uv-sun);
 col+=gold*.36*exp(-blaze*4.);
 col+=gold*.18*exp(-abs(uv.y-sun.y)*114.-abs(uv.x-sun.x)*3.);
 if(iDebug==1)col=vec3(t*.1);
 if(iDebug==2)col=id>0.?vec3(id/7.,.31,.65):bg;
 color=vec4(col,1.);
}


