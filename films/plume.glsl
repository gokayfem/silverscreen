// Telephoto elevation. The vehicle stays in focus while the pad falls away.
float vap(vec3 p){return textureLod(airVolume,p,0.).r-.5;}
float steam(vec3 p,bool fine){
 float r=length(p.xz);
 float cap=.21+.20*sin(p.x*5.+4.)-.35*abs(p.z-.23)-.277*smoothstep(.25,.86,p.x);
 float edge=min(cap-p.y,r-.38-.49*p.y);
 edge=min(edge,.48-abs(p.z-.18));
 edge=max(edge,-.355-p.y-.35*abs(p.z+.14)+.12*sin(9.*p.x));
 vec3 q=p*.62+vec3(.28,.63,.21)+iSeed*.14;
 q-=iTime*vec3(.012*p.x,.008+.004*sin(6.*p.x),.003);
 // Shear and roll at the outer edge of the exhaust cloud.
 vec2 radial=p.xy-vec2(sign(p.x)*.49,-.22);
 q.xy+=vec2(radial.y,-radial.x)*sign(p.x)*.16*exp(-dot(radial,radial)*3.);
 q+=.097*vec3(vap(q.zxy*.91),vap(q.yzx*.74),vap(q*.8));
 float a=vap(q), b=vap(q.zxy*2.4+.15*a);
 edge+=.37*a+.155*b+.051*(.35-abs(b*3.));
 if(fine){
  vec3 f=q*6.4+b*.16;
  edge+=.081*vap(f)+.031*vap(f.yzx*2.89)+.013*vap(f*9.3);
  edge+=.012*(.18-abs(vap(f*17.5)));
 }
 return smoothstep(-.061,.077,edge)*(.82+.32*b);
}
vec3 banks(vec2 uv,float j,float endZ,out float trans){
 vec3 sum=vec3(0.);
 trans=1.;
 for(int i=0;i<81;i++){
  float z=-.56+.016*(float(i)+j);
  if(z>endZ||trans<.008)break;
  vec3 p=vec3(uv,z);
  float d=steam(p,true)*(.015+.985*smoothstep(3.6,8.5,filmTime));
  if(d<.003)continue;
  vec3 L=vec3(-.78,.54,.32);
  float s=steam(p+.035*L,true)*1.35+steam(p+.096*L,false)*1.65+steam(p+.21*L,false)*2.2;
  s+=.52*steam(p+.014*L,true);
  float sun=.83*exp(-1.13*s)+.22*exp(-.36*s);
  float a=1.-exp(-d*1.49);
  float h=length(vec3(p.x,p.y+.23,z));
  vec3 toFire=vec3(0,-.19,0)-p;
  float soot=steam(p+.18*toFire,false)+steam(p+.44*toFire,false);
  float hot=smoothstep(3.5,5.,filmTime)*exp(-h*6.1-.94*soot);
  vec3 c=vec3(.033,.045,.065)*(1.06+p.y)+vec3(.83,.67,.51)*sun;
  c+=vec3(4.,.85,.095)*hot;
  float edgeScatter=max(.0,d-steam(p+L*.022,true));
  float sootNoise=vap(p*7.+vec3(.1,-.024*iTime,0.));
  c*=.865+.105*sun+.18*sootNoise;
  c+=vec3(.26,.19,.144)*edgeScatter*exp(-.35*s);
  c+=vec3(.53,.12,.02)*hot*(1.-sun);
 sum+=trans*a*c;
  trans*=1.-a;
 }
 return sum;
}
float rib(float x,float n){return abs(fract(x*n)-.5);}
void mast(inout vec3 c,vec2 p,float w,float f){
 float h=-p.y;
 if(h<-.12)return;
 float u=abs(p.x);
 float k=w*(1.+.45*h);
 float a=rib(h,.52/w);
 float b=rib(h,1.04/w);
 float line=min(abs(u-k),abs(u-.59*k));
 bool pole=u<.0011&&h<0.;
 bool cable=abs(u-.36*(h+.087))<.00092;
 if(!pole&&!cable&&(h<0.||u>k*1.21))return;
 float id=floor(h*.52/w);
 float rand=siteHash(vec2(id,w));
 bool bar=line<.049*w||a<.031||abs(a*2.-u/k)<.055||abs(b*2.-u/k)<.028;
 bool unit=(u<.36*k||h<.016||abs(p.x/k-.42)<.24*rand);
 if(bar||unit||pole||cable){
  vec3 m=mix(vec3(.009,.012,.016),vec3(.16,.056,.024),step(.43,rand));
  m*=.39+.88*siteHash(floor(p*332.));
  if(line<.013*w||a<.006)m+=.17;
  c=mix(m,c,f);
 }
 if(pole&&h<-.115)c=vec3(4.,.07,.01);
}
void stage(inout vec3 c,vec2 p,float w,float ht,bool core){
 float y=p.y,x=p.x;
 if(y<0.||y>ht)return;
 float r=w;
 if(core){
   r*=1.+.123*smoothstep(.362,.375,y);
   r*=sqrt(max(0.,1.-pow(max(0.,(y-.438)/.062),2.)));
 }else r*=sqrt(max(0.,1.-pow(max(0.,(y-.272)/.051),1.45)));
 if(y<.014)r*=.51+.32*abs(y-.010)/.010;
 // Feed line, separation collar and engine skirt.
 if(!core)x+=sign(p.x)*.001*smoothstep(.24,.318,y);
 if(abs(y-(core?.334:.248))<.0025||abs(y-.022)<.003)r+=.0013;
 if(y<.011)r+=.0012*cos(y*510.);
 if(x>r&&x<r+.0018&&y>.024&&y<(core?.322:.23)){c=vec3(.083,.095,.11);return;}
 if(abs(x)>=r)return;
 float u=x/r;
 float z=sqrt(max(0.,1.-u*u));
 float l=max(0.,-.935*u+.34*z);
 vec3 tint=vec3(.91,.89,.82);
 if(core&&(abs(y-.352)<.017||abs(y-.035)<.009||abs(y-.228)<.004)||!core&&(abs(y-.254)<.006||y<.023))tint*=vec3(.068,.081,.092);
 float frost=vap(vec3(u*.16,y*2.,.79))+ .42*vap(vec3(u*.87,y*15.,.19));
 tint*=.97+.16*frost;
 if(core&&y>.156&&y<.234&&abs(u+.31)<.17&&rib(y,78.)<.30)tint*=.29;
 if(core&&y>.392&&y<.404&&abs(u+.14)<.31)tint*=vec3(.47,.072,.026);
 float conduit=abs(u-.49);
 if(y<.342&&conduit<.085)tint*=.29+smoothstep(.01,.06,conduit);
 if(y<.33&&abs(u+.765)<.042)tint*=.74;
 if(rib(y,core?38.:57.)<.027)tint*=.79;
 if(y<.034||abs(y-.35)<.012)tint*=.78+.21*cos(u*42.);
 if(y<.045)tint*=mix(vec3(.52,.38,.31),vec3(1.),smoothstep(.009,.039,y+.012*frost));
 if(y<.018)tint*=.12;
 if(!core&&p.x>-.009&&y<.27&&u<.18)l*=.15+.85*smoothstep(.19,.30,y);
 if(core&&y<.32)tint*=.62+.38*smoothstep(.0,.49,z);
 c=tint*(vec3(.082,.112,.16)+vec3(1.55,1.19,.82)*l);
 c+=vec3(.39,.33,.29)*pow(max(0.,-.58*u+.815*z),48.);
 c*=.9+.2*siteHash(floor(p*vec2(1100,630)));
 c+=vec3(.38,.10,.015)*exp(-y*67.);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float j=siteHash(fragCoord);
 float t=iTime;
 float rise=max(filmTime-6.,0.);
 float ignition=smoothstep(3.4,5.3,filmTime);
 float fall=.0033*rise*rise;
 float climb=shotProgress;
 vec2 p=uv+vec2(-.11+.082*climb,.206-.062*climb);
 if(shotIndex==1)p=uv*.42+vec2(-.048+.076*climb,-.019-.038*climb);
 if(shotIndex==2)p=uv*.74+vec2(.093-.139*climb,.318-.154*climb);
 if(shotIndex==3)p=uv*(1.04+.48*climb)+vec2(-.052,-.014-.263*climb);
 
 p+=ignition*.00076*vec2(sin(11.*t),sin(14.*t));
 vec3 sky=mix(vec3(.56,.56,.49),vec3(.044,.12,.19),smoothstep(-.31,.61,uv.y));
 sky+=vec3(.58,.41,.24)*exp(-length(uv-vec2(-.89,.36))*2.6);
 sky*=1.+.22*vap(vec3(uv*vec2(.46,1.6),.4));
 sky=mix(sky,vec3(.072,.212,.386)+.14*uv.y,smoothstep(.46,1.78,fall));
 vec2 pad=p+vec2(0.,fall-.28);
 mast(sky,pad-vec2(.45,-.11),.012,.36);
 mast(sky,pad-vec2(-.52,-.054),.014,.34);
 float trans;
 vec3 smoke=banks(p+vec2(0.,.77*fall-.11+.26*(1.-ignition)),j,.73,trans);
 vec3 c=smoke+trans*sky;
 mast(c,pad+vec2(.187,0.),.048,.095);
 mast(c,pad+vec2(.231,.072),.017,.18);
 if(pad.x>-.19&&pad.x<-.074&&pad.y<0.&&pad.y>-.4&&rib(pad.y,9.)<.107){
  float arm=siteHash(vec2(floor(pad.y*9.),2.));
  if(pad.x<-.074-.047*arm&&(rib(pad.y,9.)>.066||rib(pad.x,63.)<.073||abs(rib(pad.y,9.)-.22*rib(pad.x,32.))<.023))c=vec3(.034,.037,.038);
 }
 // Pad service platform and launch cradle, attached to the fixed tower.
 vec2 deck=p+vec2(0.,fall);
 if(abs(deck.x)<.147&&deck.y<.002&&deck.y>-.437){
  float X=abs(deck.x),Y=-deck.y;
  float grate=step(.43,fract(deck.x*67.));
  if(Y<.042||abs(X-.111)<.014||abs(fract(Y*14.)-.5)<.054||abs(X-.128+.032*abs(sin(Y*36.)))<.003)
   c=vec3(.044,.052,.064)*(.68+.3*grate+.32*j);
  if(abs(Y-.009)<.002)c+=vec3(.55,.15,.026);
 }
 if(deck.x<-.04&&deck.x>-.17&&deck.y<.19&&deck.y>.17)c=vec3(.064,.062,.058);
 if(abs(p.x)<.032&&(abs(p.y-.267)<.006||abs(p.y-.045)<.007))c=vec3(.04,.036,.029);
 stage(c,p,.024,.50,true);
 for(int i=-1;i<=1;i+=2)stage(c,p-vec2(float(i)*.037,0.),.013,.323,false);
 float h=-p.y;
 vec3 fire=vec3(1.,.225,.025)*ignition;
 if(h>0.){
  float eddy=vap(vec3(p*vec2(12.,4.)+vec2(0,t*2.),t*.81));
  for(int i=-1;i<=1;i++){
   float x=p.x-float(i)*.037;
   float w=(i==0?.012:.0065)+h*(.091+.065*eddy);
   float d=abs(x)/w;
   float shear=vap(vec3(p*vec2(27.,5.)+vec2(0,t*1.27),.43));
   d*=1.+smoothstep(.01,.16,h)*.59*shear;
   float shock=1.+.19*cos(h*180.+eddy)*exp(-12.*h);
   c+=ignition*shock*mix(vec3(1.,.70,.42),fire,smoothstep(.008,.17,h))*exp(-d*d*1.19)*8.*exp(-4.85*h)*(1.+1.24*eddy);
  }
  c+=fire*exp(-abs(p.x)*12.-h*2.5)*(.10+1.13*smoothstep(0.,.105,h));
 }
 c+=fire*exp(-11.*length(p*vec2(1.,1.5)))*.40;
 // Refractive exhaust shimmer, localized to the supersonic core.
  float shimmer=vap(vec3(p.x*12.,p.y*4.-iTime*2.3,iTime*.4));
  c*=1.+.42*shimmer*exp(-abs(p.x)*9.)*smoothstep(.0,.12,h);
  c/=1.+.112*max(c-1.4,vec3(0.));
 c=mix(c,smoke,(1.-trans)*smoothstep(.18,.38,h));
 c+=hazeGain*(vec3(.013,.019,.026)+fire*.16*exp(-4.*length(p)));
 float exhaust=ignition*exp(-5.*length(p*vec2(1.,.71)))*smoothstep(-.16,.26,h);
  float vaporLane=airPocket(vec3(p*18.,iTime*.092),.7,1.16);
  vec3 litVapor=mix(vec3(.42,.51,.65),vec3(2.35,.97,.39),exhaust);
  c=mix(c,litVapor,1.-exp(-hazeGain*(.032+.32*exhaust)*(.42+1.26*vaporLane)));
 if(iDebug==8)c=vec3(trans);
 c*=.91-.21*dot(uv,uv);
 c=c*(2.51*c+.03)/(c*(2.43*c+.59)+.14);
 fragColor=vec4(pow(clamp(c,0.,1.),vec3(.48))+.023*(j-.5),1.);
}



