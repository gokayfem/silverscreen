float nfRoute(float z){return 80.*sin(z*.007+1.)-.12*(z-580.);}
float nfNoise(vec2 p){
 vec2 a=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),f.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),f.x),f.y);
}
vec3 nfSky(vec2 uv){
 vec3 c=mix(vec3(.971,.707,.54),vec3(.32,.514,.724),smoothstep(.017,.117,uv.y));
 float n=0.,a=.5;
 vec2 p=uv*vec2(5,48)+iSeed+vec2(.014*iTime,0);
 for(int i=0;i<6;i++){n+=a*nfNoise(p);p=p*2.13+45.;a*=.56;}
 c-=.132*n;
 for(int j=0;j<4;j++){
 float k=float(j),h=.049-.018*k,x=uv.x*8.+33.*k+iSeed;
 a=.052;
 for(int i=0;i<10;i++){h+=a*(nfNoise(vec2(x,k))-.5);x*=2.04;a*=.56;}
h=.031+.56*(h-.031)+.012*nfNoise(uv*vec2(12.,.3)+k);
 if(h>uv.y)c=mix(c,vec3(.28,.371,.464)+vec3(.113,.074,.051)*(2.-k)+1.55*(h-uv.y)+.053*n+.043*nfNoise(uv*vec2(250,110)),smoothstep(0.,.0022,h-uv.y)*(.67+.084*k));
 }
 return c;
}
vec3 nfRoad(vec2 xz){
 float x=xz.x-nfRoute(xz.y),z=xz.y;
 float lane=floor(abs(x)/3.65),u=fract(abs(x)/3.65);
 float lamp=length(vec2(abs(x)-10.7,mod(z,32.)-16.));
 vec3 amber=vec3(1.,.48,.128);
 vec3 c=vec3(.095,.117,.139)+.23*amber*exp(-.16*lamp);
 c+=amber*1.6*exp(-lamp);
 if(abs(x)>11.||abs(x)<.36)return .8*c;
 c+=.22*step(u,.045)*step(fract(z*.14),.48);
 float v=z+sign(x)*iTime*(15.+2.*lane)+lane*61.;
 float r=siteHash(vec2(lane+sign(x)*5.,floor(v/19.)));
 float spacing=mod(v,19.)-9.5+(r-.5)*5.;
 float trail=abs(spacing)/(.89+2.7*r);
 c*=1.-.48*step(abs(spacing),2.36)*step(abs(u-.5),.26);
 c+=vec3(.51,.25,.102)*exp(-abs(spacing)*.41-abs(u-.5)*6.);
 
 float lights=abs(abs(u-.5)-.19);
 vec3 head=x>0.?vec3(1.,.87,.63):vec3(1.,.063,.012);
 c+=head*exp(-trail*trail)*(2.7*exp(-19.*lights)+.28);
 return c;
}
vec3 nfFacade(vec3 p,vec2 size,float h,float b,vec3 N,float pix){
 vec3 base=vec3(.176,.216,.265)*(.45+.6*fract(b*38.));
 if(N.y>.5){
 float edge=min(size.x-abs(p.x),size.y-abs(p.z));
 vec2 roof=fract(p.xz*.29);
 vec2 duct=abs(fract(p.xz*vec2(.21,.28)+b)-.5);
 float hvac=step(max(duct.x,duct.y),.32)*step(.58,siteHash(floor(p.xz*vec2(.21,.28)+b)));
 base*=.71+.41*nfNoise(p.xz*.46)+hvac*(.72-1.13*step(length(duct),.21));
 
 return base*(.75+.54*step(edge,.4)-.41*step(.45,roof.x)*step(.43,roof.y)+.17*siteHash(floor(p.xz*2.)));
 }
 bool side=N.x!=0.;
 float w=side?size.y:size.x;
 float x=(side?p.z:p.x)+w;
 float y=h-p.y;
 float office=step(.7,b);
 float cols=floor(2.*w/(2.3+1.4*fract(65.*b)));
 vec2 q=vec2(x*cols/(2.*w),y/(2.94+.54*b));
 vec2 uv=fract(q),id=floor(q)+floor(b*970.);
 float r=siteHash(id),s=siteHash(id+42.),column=siteHash(vec2(id.x,b));
 float ao=.31+.58*smoothstep(0.,68.,p.y);
 vec3 c=base*(side?.61:1.12)*ao*(.72+.35*column+.14*siteHash(floor(vec2(x*2.,p.y))));
 float runoff=nfNoise(vec2(x*1.65,p.y*.063));
 c*=.83+.29*runoff;
 float band=mod(floor(q.y),7.);
 if(office>.5&&band==0.)c*=.42+.36*step(.5,uv.y);
 float balcony=step(.46,column)*(1.-office);
 c*=1.-.58*balcony*(1.-uv.y);
 if(uv.y>.85&&balcony>.0)c+=base*.43;
 if(x<.49||x>2.*w-.49||y<1.1)return c*1.1;
 vec2 frame=abs(uv-.5)-vec2(.284+.158*office,.281+.051*office);
 if(office>.5)frame=abs(uv-.5)-vec2(.477,.391);
 float aa=clamp(pix*.3,.014,.48);
 float glass=1.-smoothstep(-aa,aa,max(frame.x,frame.y));
 float bar=step(.04,abs(uv.x-.49));
 float occupied=smoothstep(.69,.728,r+.29*office*(siteHash(vec2(id.y,b))-.12)-.18*column);
 float switchOn=5.+17.*b+.053*p.y+1.3*s;
 occupied=max(occupied,.94*step(.43,r)*smoothstep(switchOn,switchOn+.24,filmTime));
 vec3 tint=mix(vec3(1.,.504,.195),vec3(1.,.844,.601),s);
 if(s<.26)tint=vec3(.49,.85,1.);
 float curtain=.63+.37*step(uv.x,fract(r*32.));
 float blind=step(uv.y,.61*fract(r*19.));
 vec3 ambient=mix(vec3(.021,.034,.05),vec3(.13,.17,.23),smoothstep(.45,.98,s));
 ambient*=.64+.35*column+.41*blind;
 float refl=nfNoise(vec2(x*.071,p.y*.028)+b*12.);
 ambient+=vec3(.27,.17,.097)*office*smoothstep(.42,.93,refl)*smoothstep(18.,116.,p.y)*(side?.39:1.);
 vec3 room=ambient*.64+c*.21+tint*occupied*(.18+1.61*pow(fract(s*213.),3.))*curtain*(.52+.65*uv.y)*(.4+.6*bar);
 room*=.69+.31*bar-.24*blind;
 c=mix(c,room,glass);
 c+=base*.28*step(abs(frame.y),.061)*step(.5,uv.y)*step(frame.x,.02);
 c+=room*.32*exp(-7.*length(uv-.5));
 return c;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 float pan=shotProgress;
 vec3 ro=vec3(-54.+52.*pan,205.-19.*pan,-30.+56.*pan);
 vec3 look=vec3(.032,-.068,1.);
 if(shotIndex==1){
  ro=vec3(42.-56.*pan,152.,77.+44.*pan);
  look=vec3((nfRoute(439.)-ro.x)/(439.-ro.z),-100./(439.-ro.z),1.);
 }else if(shotIndex==2){
  ro=vec3(-30.+54.*pan,167.+28.*pan,155.);
  look=vec3(.135-.073*pan,-.087+.044*pan,1.);
 }else if(shotIndex==3){
  ro=vec3(43.-41.*pan,208.+32.*pan,-18.-71.*pan);
  look=vec3(-.098+.085*pan,-.132+.051*pan,1.);
 }
 vec3 rd=normalize(vec3(uv.x,uv.y,.1*uv.y)+2.86*look);
 vec3 c=nfSky(rd.xy/rd.z)*mix(vec3(1.16,1.04,.98),vec3(.34,.49,.72),smoothstep(0.,27.,filmTime));
 float limit=4600.,D=limit;
 if(rd.y<-.001){
 float ground=-ro.y/rd.y;
 if(ground<D){D=ground;c=vec3(.046,.065,.081)+vec3(.81,.45,.16)*pow(siteHash(floor((ro+D*rd).xz*.61)),25.);}
 float road=(52.-ro.y)/rd.y;
 vec2 xz=(ro+rd*road).xz;
 if(road<D&&abs(xz.x-nfRoute(xz.y))<11.8){D=road;c=nfRoad(xz);}
 }
 mat2 R=mat2(.866025,.5,-.5,.866025);
 ro.xz=R*ro.xz;rd.xz=R*rd.xz;
 vec3 inv=1./rd;
 float start=298./rd.z;
 vec2 cell=floor((ro+start*rd).xz/42.);
 vec2 delta=42.*abs(inv.xz),dir=sign(rd.xz);
 vec2 nextD=((cell+max(dir,vec2(0)))*42.-ro.xz)*inv.xz;
 for(int i=0;i<158;i++){
 vec2 id=cell+iSeed*13.;
 vec2 center=(cell+.5)*42.;
 vec2 world=transpose(R)*center;
 float b=siteHash(id),r=siteHash(id+62.);
 float district=siteHash(floor(id/4.));
 float h=11.+r*r*84.+53.*district;
 h*=.61+.52*district+.15*nfNoise(id*.27);
 
 h+=step(.952,b)*r*105.;
 h*=smoothstep(260.,550.,world.y)*.68+.32;
 float clearway=abs(world.x-nfRoute(world.y));
 if(clearway<38.)h=min(h,12.+r*27.);
 vec2 size=vec2(9.+10.*fract(b*23.),10.+9.*fract(r*12.));
 if(ro.y+rd.y*max(start,min(nextD.x,nextD.y))<h+18.){
 for(int j=0;j<6;j++){
 vec2 ext=size,ctr=center;
 float top=h,bot=0.;
 if(j==1){ext*=vec2(.18+.64*b,.23+.5*r);top+=2.+7.*fract(63.*b);bot=h;ctr+=(fract(62.*b)-.5)*(size-ext)*1.85;}
 if(j==2){ext=vec2(.14+.18*b);top+=7.+10.*fract(b*33.);bot=h; }
 if(j==2&&r<.69)continue;
 if(j==3){
 ext=vec2(19.3,18.7);
 top=min(21.+23.*fract(b*81.),h*.56);
 }
 if(j==4){
 ext*=vec2(.69,1.22);ext=min(ext,vec2(19.85));
 top=h*(.58+.37*r);
 }
 if(j==5){
 ext*=vec2(.29,.48);
 ctr+=(size-ext)*vec2(.92,-.93);
 top=h+4.+11.*r;
 if(b<.62)continue;
 }
 vec3 lo=(vec3(ctr.x-ext.x,bot,ctr.y-ext.y)-ro)*inv;
 vec3 hi=(vec3(ctr.x+ext.x,top,ctr.y+ext.y)-ro)*inv;
 vec3 nearD=min(lo,hi),farD=max(lo,hi);
 float d=max(nearD.x,max(nearD.y,nearD.z));
 if(d<min(D,min(farD.x,min(farD.y,farD.z)))){
 D=d;
 vec3 p=ro+rd*d;p.xz-=ctr;
 vec3 N=step(vec3(d),nearD);
 c=nfFacade(p,ext,top,b,N,d/(2.86*iResolution.y));
 if(j==1&&b>.91&&p.y>top-.85&&N.y<.5)c+=vec3(.58,.42,.25);
 if(j==2&&p.y>top-1.&&b>.42)c=vec3(1.8,.06,.02)*(.2+.8*pow(.5+.5*cos(iTime*3.7+b*32.),5.));
 }
 }
 }
 if(min(nextD.x,nextD.y)>D)break;
 vec2 axis=step(nextD,nextD.yx);
 cell+=axis*dir;nextD+=delta*axis;
 }
 if(D<limit){
 float a=airPocket(ro+rd*D,0.,117.);
 vec3 point=ro+rd*D;
  float cityLight=exp(-abs(point.y-55.)*.022)*exp(-abs(point.x-nfRoute(point.z))*.01);
  float wall=airPocket(point,75.,15.);
  c*=.88+.19*wall;
  c+=vec3(.166,.067,.029)*cityLight*wall;
  c+=vec3(.043,.026,.009)*smoothstep(.32,.81,c.r);
 c=scatterAir(c,ro,rd,D,vec3(.09,.07,1.),vec3(.205,.282,.38),vec3(.058,.034,.017),vec4(38.,77.,.00059,275.));
 float fog=1.-exp(-max(0.,D-295.)*(.00061+.00043*exp(-.022*abs((ro+rd*D).y)))*(.46+.54*hazeGain)*(.8+.4*a));
 c=mix(c,vec3(.38,.482,.585)+.146*(a-.5)+vec3(.082,.037,.011)*smoothstep(1050.,3700.,D),fog);
 }
 if(rd.y<-.01){
 float road=(52.-ro.y)/rd.y;
 vec2 xz=transpose(R)*(ro+road*rd).xz;
 float glow=exp(-abs(xz.x-nfRoute(xz.y))*.041-max(0.,road-D)*.029);
 c+=glow*vec3(.23,.075,.012)*(.58+.42*hazeGain);
 }
 if(iDebug==1)c=vec3(D/limit);
 c*=1.03-.124*dot(uv,uv);
 color=vec4(c+.026*(siteHash(fragCoord)-.5),1.);
}



