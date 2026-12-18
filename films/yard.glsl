vec3 O,D,I,N,Q,B;
float T,M;
vec2 id;
void part(vec3 center,vec3 size,float m){
 vec3 r=(center-O)*I,h=size*abs(I),a=r-h,b=r+h;
 float t=max(a.x,max(a.y,a.z));
 if(t>0.&&t<T&&t<min(b.x,min(b.y,b.z))){
  T=t;M=m;B=size;Q=O+D*t-center;N=-sign(D)*step(vec3(t),a);
 }
}
const vec3 amber=vec3(1.,.36,.083),ice=vec3(.42,.79,1.);
vec3 lamp(vec2 k){return siteHash(k+1.72+iSeed)>.52?ice:amber;}
void crane(float z){
 float lift=z>0.?1.9*sin(iTime*.29+z):
  -4.3+9.1*smoothstep(5.,15.,filmTime)-1.7*smoothstep(23.,29.,filmTime);
 float trolley=z>0.?0.:3.9*smoothstep(15.,24.,filmTime);
 for(int j=0;j<2;j++){
 float s=float(j)*2.-1.,x=11.+19.*s;
 part(vec3(x,1.,z),vec3(.86,.68,8.),2.);
 for(int k=0;k<2;k++){
 float f=float(k)*2.-1.;
 part(vec3(x,10.8,z+4.*f),vec3(.47,10.,.48),2.);
 part(vec3(x,.54,z+6.*f),vec3(.98,.54,1.98),3.);
 part(vec3(x,20.,z+4.*f),vec3(1.4,1.3,1.1),2.);
 part(vec3(x,15.,z+4.8*f),vec3(.85,.11,1.),3.);
 part(vec3(x,15.4,z+5.64*f),vec3(.58,.23,.13),4.);
 // Inclined struts
 vec3 oo=O,dd=D;
 O.z-=f*(O.y-10.)*.41;D.z-=f*D.y*.41;I=1./D;
 part(vec3(x,10.,z),vec3(.27,8.,.23),2.);
 O=oo;D=dd;I=1./D;
 }
 for(int h=0;h<11;h++){
 float y=2.+1.57*float(h);
 part(vec3(x,y,z+4.),vec3(.53,.052,.54),2.);
 part(vec3(x-.72,y,z+4.),vec3(.21,.038,.54),5.);
 }
 for(int h=0;h<3;h++)part(vec3(x-.91+.14*float(h),10.,z+3.55),vec3(.031,9.43,.036),5.);
 part(vec3(x,18.,z),vec3(.79,.6,6.),2.);
 for(int k=0;k<5;k++)part(vec3(x+.82*s,10.,z+.33*(float(k)-2.)+4.),vec3(.044,9.,.04),3.);
 float a=z+4.*s;
 part(vec3(11.,21.,a),vec3(25.,.71,.56),2.);
 part(vec3(11.,22.,a),vec3(25.,.093,1.),3.);
 part(vec3(11.,20.25,a),vec3(25.,.078,.71),2.);
 for(int k=0;k<31;k++)part(vec3(-13.+1.61*float(k),21.,a),vec3(.046,.71,.63),2.);
 for(int k=0;k<3;k++)part(vec3(11.,22.3+float(k)*.39,a-.94),vec3(25.,.033,.036),5.);
 for(int k=0;k<26;k++)part(vec3(-14.+float(k)*2.,22.55,a-.94),vec3(.04,.57,.04),5.);
 for(int k=0;k<2;k++)part(vec3(trolley+2.+s*1.3,15.8+.5*lift,z+float(k)*5.-2.5),vec3(.043,6.-.5*lift,.043),3.);
 }
 for(int i=0;i<10;i++){
 float f=float(i);
 part(vec3(trolley+.3+f*.38,24.6,-3.76+z),vec3(.056,.65,.09),3.);
 part(vec3(trolley-1.34,23.3,z-4.+f*.82),vec3(.13,.63,.048),5.);
 part(vec3(trolley+2.+1.17*sign(f-4.5),15.6+.5*lift,z+mod(f,5.)*.23-2.64),vec3(.027,5.6-.5*lift,.027),3.);
 }
 for(int i=0;i<4;i++){
 float d=float(i);
 part(vec3(trolley+2.,25.4,-2.2+d*1.5+z),vec3(2.28,.055,.067),3.);
 part(vec3(trolley-.7,24.17,z-1.4+.48*d),vec3(.48,.68,.22),3.);
 part(vec3(-1.,18.04+.3*d,z-5.74),vec3(1.42,.024,.024),5.);
 part(vec3(trolley+2.,10.94+lift,z-4.5+3.*d),vec3(1.41,.22,.14),3.);
 }
 part(vec3(trolley+.4,25.8,z+1.),vec3(.17,.7,.17),3.);
 part(vec3(trolley+.4,26.55,z+1.),vec3(.132,.14,.132),7.);
 part(vec3(trolley+2.,22.9,z),vec3(3.,.68,5.3),3.);
 part(vec3(trolley+2.,24.3,z),vec3(2.15,1.1,3.7),5.);
 part(vec3(-1.,19.,z-4.),vec3(1.2,1.65,1.6),5.);
 part(vec3(-1.,19.4,z-4.),vec3(1.27,.66,1.66),6.);
 part(vec3(trolley+2.,10.3+lift,z),vec3(1.55,.48,6.),2.);
 part(vec3(trolley+2.,8.53+lift,z),vec3(1.23,1.28,6.),1.);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float move=shotProgress;
 O=vec3(-26.+16.*move,39.-8.*move,-53.);
 vec3 focus=vec3(4.,12.,0.);
 if(shotIndex==1){
  O=vec3(-5.+6.*move,16.+5.*move,-23.+4.*move);
  focus=vec3(2.,4.23+9.1*smoothstep(5.,15.,filmTime),0.);
 }else if(shotIndex==2){
  O=vec3(19.-7.*move,23.+3.*move,-21.);
  focus=vec3(2.+3.9*smoothstep(15.,24.,filmTime),15.,0.);
 }else if(shotIndex==3){
  O=vec3(22.+17.*move,34.+19.*move,-39.-22.*move);
  focus=vec3(5.,13.,12.+22.*move);
 }
 vec3 w=normalize(focus-O),u=normalize(cross(vec3(0,1,0),w));
 D=normalize(1.42*w+uv.x*u+uv.y*cross(w,u));I=1./D;
 T=min(780.,-O.y/D.y);M=0.;N=vec3(0,1,0);id=vec2(0);
 crane(0.);crane(98.);
 vec2 cell=vec2(2.65,12.5);
 vec2 k=floor((O.xz+D.xz*((14.-O.y)/D.y))/cell);
 vec2 ds=sign(D.xz),side=((k+.5+.5*ds)*cell-O.xz)*I.xz;
 for(int i=0;i<91;i++){
 float row=mod(k.x+7.,14.)-7.;
 if(row< -3.||row>=3.){
 float y=1.3*floor(1.+4.95*siteHash(k+.31+iSeed));
 float t=T;
 if(mod(k.y,9.)!=5.)part(vec3((k.x+.5)*cell.x,y,(k.y+.5)*cell.y),vec3(1.224,y,6.06),1.);
 if(T<t)id=k;
 }
 if(min(side.x,side.y)>T)break;
 vec2 next=step(side,side.yx);
 k+=ds*next;side+=cell*abs(I.xz)*next;
 }
 vec3 glow=vec3(0),beam=vec3(0);vec3 road=O-D*O.y/D.y;
 for(int j=-2;j<=3;j++)for(int l=-2;l<8;l++){
 vec2 g=vec2(j,l);
 float x=g.x*37.1;
 float z=g.y*50.+16.;
 part(vec3(x+7.,10.,z),vec3(.125,10.,.125),3.);
 part(vec3(x+7.,20.,z),vec3(1.06,.22,.42),4.);
 part(vec3(x+7.,20.27,z),vec3(1.13,.072,.54),3.);
 part(vec3(x+7.,19.61,z),vec3(.095,.23,.53),3.);
 float f=siteHash(vec2(g.x,.47))>.5?1.:-1.;
 vec3 a=vec3(x+f*2.8,0.,g.y*72.+(j==0?78.:siteHash(vec2(g.x,.3))*72.)-mod(iTime,14.4)*f*5.-36.);
 part(a+vec3(0,2.,0),vec3(1.2,1.27,5.),1.);
 part(a+vec3(0,.67,0),vec3(.86,.22,6.5),3.);
 part(a+vec3(0,2.45,-5.68*f),vec3(1.14,.29,.83),5.);
 part(a+vec3(0,1.55,-6.*f),vec3(1.12,1.21,1.),5.);
 part(a+vec3(0,1.88,-6.*f),vec3(1.13,.4,1.06),3.);
 
 vec3 b=road-a;
 float bz=-b.z*f-7.;
 if(bz>0.&&bz<25.)beam+=vec3(1.,.78,.47)*exp(-.13*bz)*(.38*exp(-b.x*b.x/(1.+.23*bz))+1.6*exp(-8.*pow(abs(abs(b.x)-.78),2.)));
 vec3 h=a+vec3(0,.8,-7.1*f)-O;
 vec3 hd=h-D*dot(h,D); float d=length(vec3(abs(hd.x)-.76,hd.yz));
 if(dot(h,D)>0.)glow+=smoothstep(-4.,1.,T-dot(h,D))*(f>0.?vec3(1,.84,.57):vec3(1,.03,.01))*.55/(.052+d*d);
 }
 vec3 p=O+D*T;
 float px=T/iResolution.y*.65;
 vec2 st=vec2(abs(N.z)>.5?p.x:p.z,N.y>.5?p.x:p.y);
 vec3 grain=grains(st*.045,px*.024);
 float tex=siteHash(floor(st*20.));
 vec3 c=vec3(.088);
 if(M==1.){
 float h=siteHash(id+floor((p.y-.01)/2.6)*4.74+iSeed);
 c=h<.32?vec3(.46,.075,.024):h<.56?vec3(.032,.123,.21):h<.74?vec3(.074,.23,.17):h<.91?vec3(.49,.47,.39):vec3(.78,.32,.037);
 float y=mod(p.y,2.6),x=abs(N.z)>.5?Q.x:Q.z;
 float rib=cos(x*22.);
 if(N.y>.5){
 rib=cos(Q.z*21.);
 float rimRoof=min(B.x-abs(Q.x),B.z-abs(Q.z));
 c*=.68+.27*smoothstep(.02,.23,rimRoof)+.28*step(rimRoof,.051);
 }
 if(abs(N.z)>.5){
 float seam=abs(abs(x)-.59);
 c*=.58+.42*smoothstep(.012,.087,abs(x));
 c+=.18*step(seam,.043)*step(.19,y)*step(y,2.4);
 c+=.29*step(abs(x-.84),.19)*step(abs(y-1.85),.23)*step(.27,tex);
 }
 float rim=min(min(y,2.6-y),abs(N.z)>.5?B.x-abs(Q.x):B.z-abs(Q.z));
 c*=.43+.65*siteHash(id+h);
 c*=.68+.32*smoothstep(.0,.14,rim)+.23*rib*(1.-smoothstep(.046,.19,px));
 if(N.y<.1){
 if(rim<.085)c*=.22;
 if(y>1.61&&y<2.16&&abs(x+2.)<1.8&&tex>.46)c+=.34;
 if(abs(N.z)>.5&&abs(sin(6.*x))<.23)c+=.19;
 c*=.05+.95*smoothstep(.0,12.,p.y);
 }
 }else if(M==2.)c=vec3(.64,.116,.025)*(.63+.37*smoothstep(.01,.12,min(B.y-abs(Q.y),B.x-abs(Q.x))+.2*abs(N.x)+.2*abs(N.y)));
 else if(M==3.)c=vec3(.036,.043,.049);
 else if(M==5.)c=vec3(.65,.55,.39);
 else if(M==0.){
 float x=abs(mod(p.x+18.55,37.1)-18.55);
 c=vec3(.04);
 if(abs(x-5.7)<.077||(x<.095&&mod(p.z,6.)<3.))c=vec3(.56,.39,.13);
 c*=.53+.72*smoothstep(.33,1.,abs(abs(x-2.8)-.83));
 c*=.52+.48*smoothstep(.01,.05,abs(mod(p.z+.07,7.)-.08));
 if(x>7.)c*=.23;
 }
 if(M==2.){
 float web=min(B.y-abs(Q.y)+abs(N.y),B.z-abs(Q.z)+abs(N.z));
 float stain=grains(st*vec2(.45,.021),px*.08).g;
 c=mix(c,vec3(.15,.063,.037),smoothstep(.45,.75,stain));
 c+=.18*step(web,.056)*tex;
 }
 c*=pow(.26+1.45*grain.r,2.)*(.84+.31*tex);
 vec3 col=c*vec3(.024,.041,.072);
 for(int j=0;j<4;j++){
 vec2 pitch=vec2(37.1,50.);
 vec2 g=floor((p.xz-vec2(7,16))/pitch)+vec2(j%2,j/2);
 vec3 L=vec3(g.x*37.1+7.,20.,g.y*50.+16.)-p;
 float spec=max(0.,dot(reflect(D,N),normalize(L)));
 float vis=1.;
 for(int k=1;k<=5;k++){
 vec3 test=p+L*(.105*float(k));
 vec2 stack=floor(test.xz/cell);
 float aisle=mod(stack.x+7.,14.)-7.;
 if((aisle< -3.||aisle>=3.)&&mod(stack.y,9.)!=5.){
 float top=2.6*floor(1.+4.95*siteHash(stack+.31+iSeed));
 vis=min(vis,.093+.907*smoothstep(-1.6,1.1,test.y-top));
 }
 }
 if(M==0.)vis*=.33+.67*smoothstep(1.5,4.,abs(p.x-2.)+.29*max(0.,abs(p.z)-6.));
 col+=vis*lamp(g)*max(.0,dot(N,normalize(L)))*(c+(M==0.?2.9:.53)*pow(spec,83.)*(.11+grain.b))*310000./pow(100.+dot(L,L),2.);
 }
 if(M==0.)col+=beam*(.06+1.5*grain.r*grain.r); if(M==4.)col=vec3(8.)*(abs(Q.x)<.044||abs(Q.y)>.28?.012:1.);
 if(M==4.)col*=.49+.51*step(.17,fract(Q.x*2.8));
 if(M==7.)col=vec3(9.,.04,.01)*(.15+.85*pow(.5+.5*cos(iTime*4.),5.)); if(M==6.)col=vec3(.27,.58,.64)*(.4+grain.r)*(abs(sin(st.x*3.))<.18?.05:1.);
 // Broken reflections in lanes of water between the tyre paths.
  if(M==0.){
   float pool=smoothstep(.46,.66,grain.g+.13*airPocket(O+D*T,0.,2.7));
   col+=pool*(.68*beam+.35*col)*(.56+.84*grain.b);
  }
  col*=.83+.22*grain.g;
 vec3 mist=vec3(0);
 for(int i=0;i<36;i++){
 vec3 a=O+D*T*(float(i)+siteHash(fragCoord))/36.;
 vec3 r=a-vec3(7,20,16);
 vec2 g=round(r.xz/vec2(37.1,50.));
 r.xz-=g*vec2(37.1,50.);
 mist+=lamp(g)*22./(.48+dot(r,r))*airPocket(a,10.,7.);
 }
 float fog=hazeGain*.0063*T;
  float low=airPocket(O+D*T,1.,10.);
  fog+=hazeGain*.151*low*smoothstep(21.,77.,T)*exp(-max(.0,(O+D*T).y)*.176);
  mist*=.94+.84*low;
 col=mix(col,vec3(.033,.063,.095)+mist/23.,1.-exp(-fog))+glow;
 if(iDebug==7)col=.5+.5*N;
 col=pow(max(vec3(0.),col*1.36-.012),vec3(1.25))*(1.37-.4*dot(uv,uv));
 color=vec4(pow(col/(1.+col),vec3(.49))+.024*(siteHash(fragCoord)-.5),1.);
}





