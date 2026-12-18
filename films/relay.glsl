// Midnight Relay / DDA city
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
 vec2 f=fract(p),k=floor(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),mix(hash(k+vec2(0,1)),hash(k+1.),f.x),f.y);
}
float fb(vec2 p){
 float a=0.,b=.53;
 for(int i=0;i<6;i++){a+=b*noise2(p);b*=.5;p=mat2(1.72,1.15,-1.15,1.72)*p+56.;}
 return a;
}
const vec3 ice=vec3(.27,.74,1.),hot=vec3(1.,.37,.09),red=vec3(1.,.024,.006);
vec3 ro,rd,inv,N=vec3(0.),local=vec3(0.),halfbox=vec3(0.);
float t,kind;
void box(vec3 center,vec3 radius,float mat){
 vec3 q=(center-ro)*inv;
 vec3 r=abs(inv)*radius;
 vec3 lo=q-r,hi=q+r;
 float d=max(lo.x,max(lo.y,lo.z));
 if(d>.001&&d<t&&d<min(hi.x,min(hi.y,hi.z))){
  t=d;kind=mat;halfbox=radius;local=ro+rd*d-center;
  N=-sign(rd)*step(lo.yzx,lo)*step(lo.zxy,lo);
 }
}
float aa;
float line(float d,float width){return 1.-smoothstep(width-aa*.4,width+aa*.6,abs(d));}
vec3 structure(vec2 key,float seed,float height){
 vec3 p=ro+rd*t;
 float v=p.y;
 vec3 side=N.x!=0.?vec3(0,0,1):vec3(1,0,0);
 float u=dot(p,side);
 float w=dot(halfbox,side);
 float edge=w-abs(dot(local,side));
 float cap=halfbox.y-local.y;
 float ao=.38+.62*smoothstep(.1,1.5,v);
 float reflectance=fb(N.y>.5?p.xz*vec2(18.,4.):vec2(u*5.,v*1.2));
 float orientation=abs(N.x);
 vec3 col=vec3(.025,.045,.067)*(.5+.8*orientation)*(.6+reflectance);
 if(N.y>.5){
  vec2 g=local.xz;
  vec2 a=halfbox.xz-abs(g);
  float rim=min(a.x,a.y);
  vec2 sheet=g*vec2(16.,9.)+seed;
  float metal=hash(floor(sheet)+key);
  col=vec3(.082,.13,.16)*(.33+metal*.54+reflectance*.8);
  col*=.36+.64*smoothstep(.0,.1,rim);
  col+=ice*line(rim-.007,.003)*.16;
  vec2 vent=abs(fract(sheet)-.5);
  col*=1.-.43*smoothstep(.45,.49,max(vent.x,vent.y));
  float film=smoothstep(.43,.62,reflectance+.07*metal);
  col+=ice*film*(.035+.21*pow(1.-abs(rd.y),4.));
  // Reflect the illuminated street canyon in shallow rooftop puddles.
  vec3 skyRay=reflect(rd,N);
  float avenueX=p.x+skyRay.x*1.7;
  col+=hot*film*.21*exp(-1.56*abs(avenueX-1.5)-.81*v);
  if(kind==4.){
   float fan=length(g/halfbox.xz);
   col*=.64-.49*(1.-smoothstep(.65,.82,fan));
   col+=ice*.09*line(fan-.77,.04);
  }
  if(kind==7.){
   float r=length(g);
   float ring=line(r-.165,.004);
   float H=step(abs(g.y),.082)*step(abs(g.x),.052)*max(line(abs(g.x)-.044,.009),line(g.y,.009));
   float guide=length(vec2(r-.205,.017*sin(atan(g.x,g.y)*8.)));
   col=vec3(.036,.057,.076)*(.63+reflectance)+vec3(.32,.34,.31)*(H+ring)+ice*exp(-guide*134.);
  }
  }else if(kind==4.)col*=.48;
 else if(kind==8.)col=vec3(.023,.027,.032)+hot*(.18+.85*exp(-abs(local.y-.012)*154.))*step(.85,fract(u*2.));
 else if(kind==7.)col=vec3(.028,.034,.042)+ice*.49*line(cap-.012,.003);
 else {
 float style=hash(key+81.);
 float glass=step(.58,style);
 float factory=1.-step(.29,style);
 float pitch=24.+floor(21.*hash(key+41.));
 float bays=28.+floor(seed*36.)+glass*13.;
 vec2 grid=vec2(u*bays,v*pitch)+key*13.7;
 vec2 cell=floor(grid);
 vec2 f=abs(fract(grid)-.5);
 float panel=hash(cell+key*23.);
 float level=hash(vec2(cell.y,seed));
 vec2 occupancy=key+vec2(.71,1.19)*mod(iSeed,997.);
 float block=hash(floor(vec2((grid.x+floor(level*9.))/(3.+floor(seed*8.)),grid.y))+occupancy);
 float stripe=hash(vec2(cell.x,seed));
 float lit=smoothstep(.63,.805,.21*panel+.24*level+.51*block+.105*seed+.093*hash(key+71.));
 float bands=step(.964,level)*(.25+.75*block);
 float mullion=step(.42,stripe)*smoothstep(.04,.12,f.x);
 float frame=(1.-smoothstep(.21+.19*style,.47,f.x))*(1.-smoothstep(.06+.21*style,.32+.11*style,f.y))*(.68+.32*mullion);
 float core=step(.57,hash(floor(vec2(grid.x/5.,seed*21.))))*step(.58,seed);
 frame*=mix(1.,.19,core);
 float spec=pow(reflectance,4.)*orientation;
 col+=ice*(.36*spec+.039*stripe*frame);
 col*=.38+.59*stripe+.14*panel;
 col*=.72+.28*smoothstep(.06,.25,fract(v*6.));
 col+=ice*core*.085*line(f.x-.43,.032)*stripe;
 vec3 lamp=mix(mix(ice,vec3(.87,.94,1.),panel),mix(hot,vec3(1.,.81,.53),panel),step(.52,block*.31+seed*.45+level*.24));
 float blinds=step(.17,stripe)*step(.13,level)*smoothstep(.008,.035,edge);
 float footprint=aa*max(pitch,bays/max(.21,abs(dot(N,rd))));
 float blend=smoothstep(.25,1.13,footprint);
 // Recess the luminous back wall behind the mullions.
 vec2 view=vec2(dot(rd,side),rd.y)/max(.24,abs(dot(rd,N)));
 vec2 back=abs(fract(grid)-.5+view*(.18+.13*panel));
 float reveal=1.-smoothstep(.29,.49,max(back.x,back.y));
 float room=frame*(.47+.84*reveal)+.13;
 vec3 direct=lamp*room*blinds*(lit*(.34+.96*panel)+.014*panel+.23*bands);
 direct+=lamp*.086*smoothstep(.66,.98,block)*level*(.48+.52*stripe);
 vec3 distant=mix(ice,vec3(1.,.65,.36),seed)*(.018+.075*block*block+.39*lit*(panel+.14))*(.54+.46*level);
 // Replace subpixel window samples with continuous groups of occupied floors.
 float lod=smoothstep(.65,1.95,footprint);
 if(lod>0.){
  float groupLight=noise2(grid*vec2(.16,.39)+occupancy);
  vec3 glow=mix(ice,vec3(1.,.69,.39),seed)*(.014+(.14+.23*seed)*pow(groupLight,3.));
  distant=mix(distant,glow,lod);
 }
 float restart=filmTime-11.5-.41*p.z-.68*p.y-.97*seed;
 float power=.17+.83*smoothstep(0.,.54,restart)+1.51*exp(-3.*(restart-.6)*(restart-.6));
 col+=mix(direct,distant,blend)*power;
 // Project a broken skyline into the glass, with slight misalignment between panes.
 vec3 ray=reflect(rd,N);
 vec2 mirror=vec2(u,v)+vec2(dot(ray,side),ray.y)*2.6/max(.37,dot(ray,N));
 mirror+=vec2(.017*stripe,.009*panel);
 float tower=hash(vec2(floor(mirror.x*2.4),seed));
 float skyline=smoothstep(-.06,.06,mirror.y-.36-tower*2.7);
 float reflected=noise2(mirror*vec2(5.,.84));
 float fresnel=pow(1.-abs(dot(rd,N)),3.);
 vec3 sheen=mix(hot*.38,ice,smoothstep(-1.6,.62,mirror.y));
 sheen*=.015+.16*skyline+.36*pow(reflected,5.);
 col+=sheen*(.34+.65*glass+fresnel)*mix((.34+.66*frame)*(.55+.45*stripe),.41,lod);
 // Reflected light from both carriageways, elongated by rain on the panes.
 if(abs(p.x-1.5)<3.&&ray.y<-.04){
  vec2 road=p.xz+ray.xz*(v/(-ray.y));
  float lane=road.x-1.5+.16*(reflectance-.5);
  float smear=exp(-3.6*abs(lane)-.29*v);
  float lamps=.5+.5*cos(6.283*(road.y-.5));
  vec3 light=mix(red,vec3(.67,.83,1.),smoothstep(-.11,.11,lane));
  col+=(light*.37+hot*(.19+.44*lamps))*smear*(.15+.85*stripe)*(.43+.57*frame);
 }
 // Recessed service floors and ribbed steel cladding.
 float tier=fract((grid.y+seed*9.)/(9.+floor(style*14.)));
 float service=1.-smoothstep(.045,.085,tier);
 float ribs=.45+.55*smoothstep(.31,.47,f.x);
 col=mix(col,vec3(.023,.041,.061)*ribs*(.63+reflectance)+hot*.18*step(.86,block)*frame*(1.-lod),
         max(service*.88,factory*.84*step(.4,hash(vec2(floor(grid.x/6.),seed)))));
 col+=ice*.046*line((tier-.083)*.4,.002);
 vec3 neon=mix(ice,red,step(.74,seed));
 float trim=step(.76,hash(key+64.))*step(1.,kind)*step(kind,2.)*smoothstep(.1,.2,halfbox.y);
 col+=trim*neon*(line(cap-.023,.002)*1.34+.35*exp(-abs(cap-.023)*45.));
 col+=step(.931,seed)*neon*(line(edge-.031,.002)*1.36+.29*exp(-abs(edge-.031)*41.));
 if(kind==5.){
  vec2 uv=vec2(dot(local,side)/w,local.y/halfbox.y);
  float pattern=noise2(uv*vec2(2.,4.)+seed*24.);
  float scan=step(.12,fract(uv.y*54.));
  float arc=length(uv*vec2(1.,1.8)-vec2(.0,.53));
  col=mix(vec3(.03,.054,.076),mix(ice,hot,step(.42,seed)),scan*(.054+pow(pattern,4.)*1.33+.72*line(arc-.52,.032)+.44*step(.87,level)));
 }
 if(kind==6.)col*=.23;
 col*=ao;
 }
 return col;
}
vec3 traffic(float x,float y){
 vec3 c=hot*.017*exp(-abs(x)*3.);
 float wet=fb(vec2(x*76.,y*3.));
 float film=smoothstep(.32,.68,wet);
 c+=ice*(.013+.096*film);
 c+=vec3(.16)*line(fract((x+.0275)/.055)-.5,.025)*step(.7,fract(y*7.))*step(abs(x),.161);
 float outside=abs(x)-.216;
 float strobe=exp(-abs(fract(y*2.)-.5)*6.);
 c+=hot*exp(-abs(outside)*31.)*(wet+.09)*(.27+.89*strobe);
 c+=hot*line(outside,.008)*strobe*2.;
 // Street lamps reflect toward the camera, just inside each barrier.
 float glint=abs(outside+.019+.027*(wet-.5));
 c+=vec3(1.,.56,.24)*exp(-glint*84.)*film*(.21+1.64*strobe);
 c+=ice*line(abs(x)-.42,.012)*(.12+.55*strobe);
 c+=vec3(.29)*line(x,.001);
 for(int i=0;i<6;i++){
  float j=float(i)-2.5;
  float sx=x-j*.055;
  float q=y*(4.4+.43*j)+iTime*sign(j)*(.52+.18*abs(j))+j*3.75;
  float a=hash(vec2(floor(q),j));
  float sy=(fract(q)-.2-.6*a)*.2;
  vec3 lamp=j>0.?vec3(.74,.88,1.):red;
  float streak=exp(-abs(sx+.021*(wet-.5))*103.-abs(sy+.041)*16.);
  c+=lamp*streak*(.06+1.17*film)*(.62+.68*a);
  c+=lamp*(.52+.58*hash(vec2(j,floor(q)+12.)))*(line(abs(sx)-.005,.002)*line(sy,.007)*2.3+exp(-length(vec2(sx,.44*sy))*83.)*.78);
 }
 c+=hot*(line(abs(x)-.19,.002)*.43+.13*exp(-abs(abs(x)-.19)*32.));
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
  vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-.34+1.07*travel,3.46-1.26*travel,-.32+1.86*travel);
  bearing=vec2(.34-.16*travel,-.32+.09*travel);
 }
 else if(shotIndex==1){
  ro=vec3(1.41+.15*travel,.38+.59*travel,1.+5.8*travel);
  bearing=vec2(.049-.091*travel,-.15+.22*travel);
 }
 else if(shotIndex==2){
  ro=vec3(1.72-.34*travel,1.81+1.52*travel,7.+2.76*travel);
  bearing=vec2(.41+.16*travel,-.06+.17*travel);
 }
 else {
  ro=vec3(1.62-.53*travel,2.53+2.01*travel,9.4-6.6*travel);
  bearing=vec2(-.15+.26*travel,-.11-.31*travel);
 }
vec3 fw=normalize(vec3(bearing,1.));
 vec3 right=normalize(vec3(fw.z,0,-fw.x));
 rd=normalize(fw*1.055+right*uv.x+cross(fw,right)*uv.y);
 inv=1./rd;
 float skyglow=exp(-length((uv-vec2(-.2,.18))*vec2(1.4,4.)));
 float cloud=fb(uv*vec2(3.,9.)+vec2(iTime*.014,0.));
 vec3 air=vec3(.057,.118,.197)+vec3(.24,.57,.76)*skyglow*(1.42-cloud);
 vec3 c=air;
 t=rd.y<0.?-ro.y/rd.y:80.;kind=0.;
 vec2 cell=floor(ro.xz),dir=sign(rd.xz);
 vec2 next=(cell-ro.xz+.5+.5*dir)*inv.xz;
 float start=0.;
 vec3 bloom=vec3(0.);
 for(int i=0;i<69;i++){
  if(start>t||start>49.||ro.y+rd.y*start>6.8)break;
  vec2 center=cell+.5;
  float seed=hash(cell+17.);
  float height=.16+3.68*pow(hash(cell+49.),3.5)+.46*seed;
  height*=smoothstep(.8,4.4,length(center));
  if(center.x==1.5||mod(cell.y,8.)==0.)height=0.;
  if(cell==vec2(4,6))height=3.14;
  if(cell==vec2(0,5))height=1.35;
  if(cell==vec2(0,4))height=.72;
  if(cell==vec2(-1,3))height=2.74;
  if(center.x==1.5&&start<18.){
   for(int i=0;i<2;i++){
    float side=float(i)*2.-1.;
    box(vec3(1.5+.219*side,.017,center.y),vec3(.009,.017,.5),8.);
    box(vec3(1.5+.286*side,.09,center.y),vec3(.004,.09,.004),8.);
    box(vec3(1.5+.246*side,.181,center.y),vec3(.046,.004,.008),8.);
    vec3 delta=vec3(1.5+.206*side,.176,center.y)-ro;
    float dist=dot(delta,rd);
    float falloff=length(delta-dist*rd);
    if(dist<t+.03)bloom+=vec3(1.,.57,.23)*(1.64*exp(-193.*falloff)+.42*exp(-17.*falloff))*exp(-dist*.072);
   }
   if(kind==8.){
    aa=t/iResolution.y;
    c=structure(cell,seed,height);
    break;
   }
  }
  if(height>.08){
   float w=.185+.203*hash(cell+35.);
   vec3 a=vec3(center.x,0,center.y);
   box(a+vec3(0,height*.5,0),vec3(w,height*.5,w*.9),1.);
   box(a+vec3(0,height*.135,0),vec3(.435,height*.135,.402),2.);
   float cap=.045+height*(.025+.082*hash(cell+91.));
   if(height>1.&&start<24.){
    float wing=height*(.45+.51*hash(cell+51.));
    box(a+vec3(-w,wing*.5,.08),vec3(.054,wing*.5,w*.6),3.);
    float annex=height*(.31+.33*seed);
    box(a+vec3(w*.58,annex*.5,-w*.84),vec3(.142,annex*.5,.096),2.);
    if(seed>.31&&hash(cell+81.)<.68){
     for(int m=0;m<4;m++){
      float level=float(m);
      float hw=height*(.72+.32*hash(cell+vec2(13.,level)));
      box(a+vec3(-w,hw*.5,(level-1.5)*w*.42),vec3(.024,hw*.5,.011),6.);
     }
     for(int k=0;k<5;k++){
      float j=float(k);
      box(a+vec3((j-2.)*.395*w,height*.48,-w*.9),vec3(.013,.48*height,.034),6.);
     }
    }
   }
   bool pad=(cell==vec2(0,3)||cell==vec2(2,3)||seed<.06)&&height<2.3;
   if(pad){
    box(a+vec3(0,height,0),vec3(.257,.025,.257),7.);
   }else{
   float crown=.43+.46*hash(cell+83.);
   box(a+vec3(0,height+cap*.5,0),vec3(w*crown,cap*.5,w*(.99-crown*.42)),2.);
   box(a+vec3(.06,height+cap,0),vec3(.056+.087*seed,.023+.12*hash(cell+75.),.086),3.);
   if(start<13.){
    for(int k=0;k<6;k++){
     float j=float(k);
     float r=hash(cell+vec2(j,18.));
     vec2 offset=vec2((mod(j,3.)-1.)*.33,floor(j/3.)*.83-.41);
     box(a+vec3(offset.x*w,height+cap,offset.y*w),vec3(.02+.01*r,.015+.04*r,.043),4.);
     box(a+vec3(-w*.88,height,(j-2.5)*w*.23),vec3(.029,.014+.025*r,.019),4.);
    }
   }
   }
   if(height>2.&&seed>.23){
    float mast=.12+.29*seed;
    vec3 tip=a+vec3(.06,height+cap+mast,0);
    box(tip-vec3(0,mast*.5,0),vec3(.003,mast*.5,.003),4.);
    if(start<19.&&seed>.54){
     float spire=mast*(.39+.43*hash(cell+39.));
     box(tip-vec3(0,mast*.69,0),vec3(.014,mast*.31,.014),4.);
     box(a+vec3(-w*.31,height+cap+spire*.5,.04),vec3(.009,spire*.5,.009),4.);
    }
    vec3 d=tip-ro;
    float nearT=dot(rd,d);
    float r=length(d-rd*nearT);
    if(nearT<t+.03)bloom+=red*(exp(-r*12.)*.65+exp(-r*89.)*2.6)*(.58+.42*sin(iTime*2.+seed*31.))*exp(-nearT*.055);
   }
   if(height>2.26&&seed>.45){
    box(a+vec3(-w,height*.71,-w*.25),vec3(.006,height*.089,w*.47),5.);
   }
   if(kind>0.){
    aa=t/iResolution.y;
    c=structure(cell,seed,height);
    break;
   }
  }
  vec2 axis=step(next,next.yx);
  start=min(next.x,next.y);
  next+=axis*abs(inv.xz);
  cell+=axis*dir;
 }
 vec3 p=ro+t*rd;
 if(kind==0.&&t<49.){
  aa=t/iResolution.y;
  c=vec3(.012,.02,.027);
  if(abs(p.x-1.5)<.5)c+=traffic(p.x-1.5,p.z);
  else if(mod(p.z,8.)<1.)c+=traffic(mod(p.z,8.)-.5,p.x);
  else c+=hot*(.11+.24*noise2(p.xz*4.));
 }
 float pavement=(1.-smoothstep(.0,.28,p.y))*(1.-smoothstep(6.,16.,t));
 float mist=noise2(p.xz*.24+vec2(iTime*.022,0.));
 float lowFog=exp(-abs(p.y-.58)*1.38)*smoothstep(3.,12.,t);
 float fog=exp(-(.063-.041*pavement+.063*lowFog*mist)*t);
 air+=vec3(.105,.146,.19)*lowFog*mist;
 c=mix(air,c,fog);
 c+=hot*((.025+.26*(1.-pavement))*exp(-p.y*1.41)*fog+.031*exp(-abs(p.x-1.5)*1.6-p.y*.82)*fog);
 c+=bloom;
 float haze=noise2(vec2(uv.x*8.,uv.y*23.)+vec2(.018*iTime,1.));
 c+=vec3(.09,.22,.31)*smoothstep(4.,19.,t)*exp(-abs(uv.y-.06)*13.)*haze;
 c*=1.13-.38*dot(uv,uv);
 c+=.025*(hash(fragCoord)-.5);
 if(iDebug==1)c=vec3(fog);
 if(iDebug==2)c=kind==0.?air:kind==1.?ice:kind==2.?hot:red;
 color=vec4(c,1.);
}
