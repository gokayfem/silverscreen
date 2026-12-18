// Armada / Basilica-class heavy carrier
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
float t=90.,id=0.;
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
  normal.xy=spin*normal.xy;
  size=r; t=f;id=material;
 }
}
void engine(vec3 center,float r){
 hull(center+vec3(.52*r,0,0),r*vec3(.53,1.,1.),6.,0.);
 vec3 delta=center-ro;
 float dist=dot(delta,rd);
 // Integrate the narrow exhaust along the ray closest to the nozzle axis.
 float along=dot(delta.yz,rd.yz)/max(.001,dot(rd.yz,rd.yz));
 float aft=(delta.x-along*rd.x)/r;
 if(aft>0.&&aft<5.&&along<t&&along>.1){
  float radius=length(delta.yz-along*rd.yz)/r;
  float width=.51+.093*aft+.047*sin(8.*aft-4.*iTime);
  float jet=exp(-radius*radius/(width*width)-aft*mix(1.68,.37,smoothstep(15.,20.,filmTime)));
  flare+=vec3(.26,.64,1.)*jet*(1.43+.27*cos(8.*aft));
 }
 if(dist>.1&&dist<t+r*.12){
  vec3 v=(delta-dist*rd)/r;
  float d=length(v*vec3(1.55,1.,1.));
  float core=length((delta-rd*delta.x/rd.x).yz)/r;
  if(rd.x<0.||t<delta.x/rd.x-.032*r)core=10.;
  flare+=ion*(exp(-d*1.45)*.44+exp(-abs(d-.74)*8.)*.25)+vec3(.86,1.,1.)*(1.-smoothstep(.44,.69,core));
  flare+=ion*exp(-abs(v.y)*5.-length(v.xz)*.32)*.13;
 }
}
vec3 atmosphere(vec2 uv,vec2 sun){
 float d=length(uv-sun);
 float glow=exp(-d*1.93);
 vec2 q=uv*vec2(3.,6.)-vec2(.012*iTime,0.);
 float w=fb(q);
 float high=fb(q*1.1+2.4*w);
 vec3 sky=mix(vec3(.16,.21,.30),vec3(1.24,.57,.245),exp(-abs(uv.y+.072)*3.6));
 sky=mix(sky,vec3(.175,.142,.193),smoothstep(.4,.77,high)*.74);
 float veil=smoothstep(.39,.72,high)*smoothstep(.22,.61,w);
 sky*=1.-veil*vec3(.32,.26,.16);
 sky+=gold*glow*.38*(1.-smoothstep(.27,.52,high))*w;
 sky+=vec3(1.,.56,.20)*glow*(1.19-high);
 sky+=gold*exp(-d*10.)*.62+vec3(1.)*(1.-smoothstep(.048,.051,d));
 float depth=uv.y+.076;
 if(depth<.084){
  vec2 ray=vec2(uv.x*.9,1.1);
  float cum=0.;
  vec3 clouds=vec3(0.);
  for(int i=0;i<18;i++){
   float a=1.24+float(i)*.265;
   vec2 p=ray*a+vec2(iTime*.084,8.+depth*2.4);
   float g=fb(p*1.52+depth*vec2(1.,3.));
   float k=(g-.43)*.83-depth*a-.56;
   float alpha=smoothstep(-.066,.13,k);
   vec2 field=p*1.52+depth*vec2(1.,3.);
   float light=smoothstep(-.055,.14,g-fb(field+vec2(.078,.14))+.036);
   float shadow=smoothstep(.36,.76,n(field+vec2(.34,.23)))*smoothstep(.0,.28,k+.12);
   light*=1.-.56*shadow;
   vec3 base=mix(vec3(.082,.096,.155),vec3(.55,.404,.316),light*(.74+g*.45));
   base+=gold*light*light*glow*.73;
   base+=gold*glow*exp(-abs(k)*19.)*(1.-shadow)*.31;
   clouds+=(1.-cum)*alpha*mix(base,sky,1.-exp(-.091*a));
   cum+=(1.-cum)*alpha;
   if(cum>.985)break;
  }
  sky=sky*(1.-cum)+clouds;
 }
 return sky;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
  vec3 focusAt;
 if(shotIndex==0){
  ro=vec3(-8.8+2.*travel,-2.31+1.67*travel,-8.+1.4*travel);
  focusAt=vec3(-.93,.28-.34*travel,0.);
 }
 else if(shotIndex==1){
  ro=vec3(-3.1+3.95*travel,-2.23+.93*travel,-6.21-.71*travel);
  focusAt=vec3(-1.58+2.1*travel,-.92+.66*travel,-.41);
 }
 else if(shotIndex==2){
  ro=vec3(-8.1+1.54*travel,.62-1.18*travel,-3.63-1.29*travel);
  focusAt=vec3(-3.54+.49*travel,-.1,0.);
 }
 else {
  ro=vec3(-6.32+3.62*travel,-1.04+.74*travel,-7.73-2.58*travel);
  focusAt=vec3(-.77+1.25*travel,.07,0.);
 }

 float clock=(filmTime-14.)*.31;
 vec3 forward=normalize(focusAt-ro);
 vec3 right=normalize(cross(vec3(0,1,0),forward));
 rd=normalize(forward*1.57+uv.x*right+uv.y*cross(forward,right));
 vec2 sun=vec2(.71-.021*clock,.131);
 vec3 bg=atmosphere(uv,sun);
 vec3 col=bg;
 if(abs(uv.y)<.51){
 hull(vec3(.21,0.,0.),vec3(4.15,.24,.47),1.,0.);
 hull(vec3(-.57,.12,0.),vec3(2.96,.34,.46),2.,0.);
 hull(vec3(2.8,-.045,0.),vec3(1.94,.108,.37),1.,.018);
 hull(vec3(3.45,.31,0.),vec3(1.08,.083,.305),2.,-.09);
 hull(vec3(-.65,-.42,0.),vec3(2.37,.172,.256),2.,.036);
 hull(vec3(-1.55,.52,0.),vec3(1.31,.197,.268),1.,-.079);
 hull(vec3(-1.95,.817,0.),vec3(.63,.168,.178),2.,-.098);
 // Offset command island and cantilevered observation gallery.
 hull(vec3(-1.61,1.01,-.19),vec3(.22,.206,.11),1.,-.17);
 hull(vec3(-1.56,1.19,-.21),vec3(.334,.048,.172),5.,-.04);
 hull(vec3(-1.57,1.25,-.21),vec3(.35,.019,.185),2.,-.04);
 hull(vec3(-1.76,1.41,-.22),vec3(.012,.17,.013),3.,0.);
 hull(vec3(-1.69,1.35,-.22),vec3(.005,.09,.006),3.,0.);
 hull(vec3(-1.77,1.49,-.22),vec3(.088,.012,.024),3.,0.);
 // Recessed launch bays with overhanging blast shields.
 for(int j=0;j<3;j++){
  float x=-1.25+float(j)*.93;
  hull(vec3(x,-.12,-.672),vec3(.395,.123,.096),5.,0.);
  hull(vec3(x,.018,-.675),vec3(.43,.041,.147),1.,0.);
  hull(vec3(x,-.244,-.655),vec3(.427,.021,.182),2.,0.);
  hull(vec3(x-.37,-.11,-.73),vec3(.035,.142,.09),2.,-.16);
 }
 for(int j=0;j<15;j++){
  float i=float(j);
  float x=i*.46-3.54;
  float g=h(vec2(i,8.));
  float arch=exp(-abs(x+1.79)*1.5);
  float height=.49+.53*arch+.42*g*arch+.18*g;
  hull(vec3(x,height*.5,0.),vec3(.082,height*.5,.128),2.,.075);
  hull(vec3(x-.041,height+.041,0.),vec3(.043,.066+.05*arch,.075),3.,.074);
  hull(vec3(x-.037,height,0.),vec3(.009,.14+.33*arch*g,.022),3.,0.);
  hull(vec3(x,-.308,0.),vec3(.033+.04*g,.16+.32*g*g,.18),2.,-.28);
  for(int k=0;k<2;k++){
   float side=float(k)*2.-1.;
   hull(vec3(x,.077,.493*side),vec3(.197,.165+.092*g,.132),1.,0.);
   hull(vec3(x-.084,.06,.644*side),vec3(.025,.221+.145*g,.042),3.,-.23);
   if(g>.46)hull(vec3(x-.164,.038,.654*side),vec3(.012,.264,.036),3.,-.23);
   hull(vec3(x-.002,.081,.631*side),vec3(.17,.027,.033),2.,0.);
   hull(vec3(x-.154,.322,.305*side),vec3(.031,.178+.04*g,.047),2.,.51);
   hull(vec3(x,.266,.423*side),vec3(.152,.046+g*.08,.151),2.,0.);
  }
 }
 for(int j=0;j<2;j++){
  float s=float(j)*2.-1.;
  hull(vec3(-2.93,-.017,s*.753),vec3(.91,.276,.212),1.,0.);
  hull(vec3(-3.17,.066,s*.962),vec3(.606,.103,.047),7.,.047);
  hull(vec3(-3.31,-.112,s*.964),vec3(.481,.028,.056),3.,.047);
  hull(vec3(-3.68,-.021,s*.966),vec3(.048,.261,.064),2.,-.21);
  hull(vec3(-2.62,.27,s*.753),vec3(.775,.097,.176),2.,-.146);
  hull(vec3(-3.1,-.44,s*.78),vec3(.081,.48,.075),2.,-.37);
  hull(vec3(-3.25,-.385,s*.78),vec3(.027,.431,.075),2.,-.37);
  hull(vec3(3.54,.078,s*.474),vec3(.776,.118,.091),1.,-.053);
  engine(vec3(-3.99,-.017,s*.753),.209);
  engine(vec3(-4.09,.03,s*.258),.246);
  engine(vec3(-3.97,-.276,s*.249),.093);
 }
 for(int j=0;j<7;j++){
  float i=float(j);
  vec3 a=vec3(1.1+i*1.17+clock*.139,-.94-h(vec2(i,1.))*1.15,1.+5.*h(vec2(i,7.)));
  a.z+=2.7*h(vec2(i,9.));
  if(j==0){
   float speed=smoothstep(4.,16.,filmTime);
   a=vec3(-4.63+6.64*speed,-1.88+.38*speed,-2.64+2.17*speed);
  }
  hull(a,vec3(.19,.029,.069),4.,.013);
  hull(a+vec3(-.05,.032,0.),vec3(.051,.046,.031),4.,-.23);
  hull(a+vec3(-.124,.042,.0),vec3(.016,.065,.012),4.,.42);
  hull(a+vec3(-.08,0,0),vec3(.044,.014,.16),4.,0.);
  engine(a-vec3(.2,0,0),.024);
 }
 if(id>0.){
  vec3 p=ro+rd*t;
  vec2 st=abs(normal.x)>.75?pos.zy:abs(normal.y)>.75?pos.xz:pos.xy;
  float px=t/(1.57*iResolution.y);
  vec2 grid=st*vec2(5.8,13.);
  grid.x+=h(vec2(floor(grid.y),size.x))*3.;
  float plate=h(floor(grid)+size.xy+iSeed*.37);
  vec2 f=fract(grid);
  vec2 seam=min(f,1.-f)/vec2(5.8,13.);
  float joint=1.-smoothstep(.0,.003+px,min(seam.x,seam.y));
  float metal=h(floor(grid*vec2(3.,2.)));
  float weather=n(st*vec2(38.,11.));
  vec3 edges=size-abs(pos);
  float lip=max(min(edges.x,edges.y),min(max(edges.x,edges.y),edges.z));
  float rim=1.-smoothstep(0.,.006+px,lip);
  float exposed=smoothstep(.44,.91,abs(p.z)+abs(p.y)*.6);
  float ao=.52+.48*exposed;
  float shade=(.72+.36*plate+.24*metal+.22*weather)*(1.-.59*joint);
  vec3 paint=id==1.?vec3(.25,.302,.36):id==2.?vec3(.39,.358,.299):vec3(.113,.143,.18);
  if(plate>.89&&id==2.)paint=vec3(.42,.16,.065);
  vec3 light=normalize(vec3(.8,.47,.61));
  float sunlit=max(.0,dot(normal,light));
  vec3 skyLight=vec3(.44,.51,.64)*(.72+.48*normal.y);
  vec3 bounce=vec3(.43,.22,.125)*max(0.,-normal.y);
  col=paint*shade*(ao*(skyLight+bounce)+gold*sunlit*2.6);
  float slope=clamp(.43+.09*p.x+.28*p.y,.14,.99);
  float bevel=exp(-max(0.,min(edges.y,edges.x))*172.)*abs(normal.z);
  float glint=exp(-max(0.,min(edges.y,edges.x))*88.)*abs(normal.z);
  col+=gold*(bevel*.72+glint*.46)*slope*(.32+.72*plate)*smoothstep(-.01,.03,max(pos.x,pos.y));
  float graze=pow(1.-clamp(dot(-rd,normal),0.,1.),3.);
  col+=vec3(.26,.39,.59)*graze*shade*ao*(.44+.36*weather);
  col+=gold*glint*.29*smoothstep(.18,.88,p.y)*abs(normal.z);
  col+=rim*vec3(.069,.072,.08)*weather;
  float spill=exp(-4.1*abs(p.x+4.)-3.6*abs(p.y+.018));
  col+=ion*spill*(.16+.48*rim+.45*max(0.,-normal.x))*exposed;
  // Occupied decks share a continuous waterline across armour sections.
  if(id<=4.&&abs(normal.z)>.75){
   vec2 g=(id==4.?pos.xy+vec2(.25,.025):p.xy)*vec2(35.,21.);
   float deck=h(floor(g*vec2(.125,1.))+iSeed);
   float window=step(.4,h(floor(g)+iSeed))*step(.73,deck);
   // Integrate the visible pane over a projected pixel at oblique angles.
   vec2 span=max(vec2(.13),px*vec2(35./max(.3,abs(rd.z)),21.));
   vec2 d=abs(fract(g)-.5), halfPane=vec2(.28,.15);
   vec2 coverage=clamp((halfPane+.5*span-d)/span,vec2(0.),min(vec2(1.),2.*halfPane/span));
   col+=mix(ion,gold,step(.82,deck))*window*coverage.x*coverage.y*.81;
  }
  if(id==6.&&size.y>.08){
   vec3 nozzle=pos/size.y;
   if(normal.x<-.9){
    float r=length(nozzle.yz);
    float ring=exp(-abs(r-.81)*26.);
    float fins=.5+.5*cos(18.*atan(nozzle.y,nozzle.z));
    col=col*(.21+.55*fins)+ring*ion*(.24+.37*fins);
   }else{
    float band=abs(fract(nozzle.x*3.)-.5);
    col*=.32+.68*smoothstep(.1,.3,band);
    col+=ion*.25*exp(-abs(nozzle.x+.36)*22.);
   }
  }
  if(id==7.&&abs(normal.z)>.8){
   float slot=abs(fract((pos.x+.06)*2.5)-.5);
   float inlet=smoothstep(.05,.08,slot)*(1.-smoothstep(.061,.082,abs(pos.y)));
   float vane=.5+.5*cos(129.*(pos.x+.36*pos.y));
   col=mix(col,col*(.13+.29*vane)+ion*.087*pow(vane,4.),inlet);
   col+=gold*.22*exp(-abs(pos.y-.08)*170.);
  }
  if(id==5.){
   float bay=pos.y/size.y;
   float strip=1.-smoothstep(.025,.025+px/size.y,abs(bay-.61));
   float ribs=smoothstep(.32,.49,abs(fract(pos.x*17.)-.5));
   col=col*.29+(1.-ribs)*ion*(.14*exp(-abs(bay-.6)*2.)+.69*strip);
   col+=gold*step(.83,fract(pos.x*9.))*(1.-smoothstep(.02,.14,abs(bay+.77)));
  }
  col=mix(col,bg,(id==4.?.40:.14)*smoothstep(6.,18.,t));
 }
 }
 col+=flare*(.54+2.5*smoothstep(14.,19.,filmTime)-1.6*smoothstep(20.,25.,filmTime));
 col+=gold*.42*exp(-length(sun-uv)*4.);
 col*=1.04-.23*dot(uv,uv);
 if(iDebug==1)col=vec3(t/16.);
 if(iDebug==2)col=id==0.?vec3(0.):id==1.?gold:id==2.?ion:vec3(.3);
 color=vec4(col,1.);
}


