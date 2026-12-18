// The Copper Delta. Ground coordinates in kilometres.
float dn(vec2 p){
 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);
 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),
 mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y)-.5;
}
float df(vec2 p){
 float f=0.,a=.6;
 for(int i=0;i<6;i++){
  f+=dn(p)*a;p=mat2(1.69,1.26,-1.26,1.69)*p+14.2;a*=.51;
 }
 return f;
}
float veins(vec2 p){
 vec2 a=floor(p),b=fract(p);vec2 ds=vec2(8.); vec2 xx=vec2(0.);
 for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
  vec2 k=vec2(i,j);
  vec2 v=k+.09+.82*vec2(siteHash(a+k),siteHash(a+k+13.))-b;
  float d=dot(v,v);
  if(d<ds.x)xx=vec2(v.x,xx.x);else if(d<ds.y)xx.y=v.x;
  ds=vec2(min(ds.x,d),min(ds.y,max(d,ds.x)));
 }
 return (ds.y-ds.x)/max(.075,abs(xx.x-xx.y));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime-4., arc=shotProgress;
 float roll=.12*sin(3.14159*arc);
 float pitch=.57+.18*arc,yaw=.65-.23*arc;
 vec3 eye=vec3(-.1+.17*arc,.92-.16*arc,-.23+.41*arc);
 if(shotIndex==1){
  pitch=1.29+.2*arc; yaw=.34-.46*arc;
  eye=vec3(.52+.14*arc,.72,.82+.39*arc);
 }else if(shotIndex==2){
  pitch=.59-.11*arc; yaw=.04+.25*arc;
  eye=vec3(.59,.34-.08*arc,.6+.3*arc);
 }else if(shotIndex==3){
  pitch=1.12-.58*arc; yaw=.21+.34*arc;
  eye=vec3(.52-.32*arc,.59+.55*arc,.78-.6*arc);
  roll=-.079*sin(3.14159*arc);
 }
 vec2 u=mat2(cos(roll),sin(roll),-sin(roll),cos(roll))*uv;
 
 vec3 f=vec3(sin(yaw),0,cos(yaw)),r=vec3(f.z,0,-f.x);
 vec3 rd=normalize(f*(1.44*cos(pitch)+u.y*sin(pitch))+r*u.x+vec3(0,u.y*cos(pitch)-1.44*sin(pitch),0));
 
 vec2 originDelta=vec2(8.36,2.11)+mod(iSeed*vec2(13.73,5.87),80.);
 eye.xz+=originDelta;
 float d=-eye.y/rd.y;
 vec2 p=eye.xz+rd.xz*d;
 float px=d/(1.44*iResolution.y);
 vec2 q=p;
 q.x+=.38*df(p*vec2(1.35,1.06))+.32*sin(p.y*1.67);
 q.y+=.24*df(p*3.1+3.)+.082*df(p*10.5)+.17*sin(8.4*q.x);
 // Stream capture and abandonment: progressively finer tributaries follow the valley.
 q.x+=.032*df(q*vec2(13.,6.))+.009*df(p*vec2(69.,23.));
 vec2 s=q*vec2(4.6,.98);
 s.x+=.39*df(s*1.72)+.082*df(s*9.);
 vec3 rock=grains(p*.62,px*.62);
 float dust=rock.g+rock.b-1.;
 float bars=df(s*vec2(.54,.88));
 float lava=df(s*vec2(2.7,1.32)+11.);
 float a=veins(s)+.048*df(s*13.)-.189-.52*bars;
 float b=veins(s*vec2(2.64,1.53)+4.)-.077+.24*lava;
 float c=veins(s*vec2(6.8,3.9))-.031+.17*df(s*3.);
 float h=min(a,min(.39*b,.15*c+.056*max(0.,a)))+.021*dust;
 float tributary=veins(vec2(13.*s.x+df(q*15.)*4.,s.y*3.7));
 float cap=1.-smoothstep(.045,.22,abs(a));
 h=min(h,.048*(tributary-.049)+.016*(1.-cap)+.006*df(p*49.));
 h+=.0055*dn(p*124.)+.003*dn(p*376.);
 float surge=p.y-originDelta.y-2.14+.069*filmTime+.074*df(p*5.);
 h-=.017*smoothstep(-.13,.09,surge)*(.5+.5*cap);
 float w=clamp(.46*fwidth(h),.001,.029);
 float water=1.-smoothstep(-w,w,h);
 float streak=df(s*vec2(17.,5.));
 float terrace=df(vec2(17.*a+streak,2.*s.y));
 float pigment=smoothstep(-.14,.26,lava+bars*.44+terrace*.35+streak*.44+dust*.16);
 vec3 bank=mix(vec3(.009,.009,.011),vec3(.29,.102,.024),pigment*pigment);
 bank+=vec3(.13,.085,.034)*smoothstep(.06,.31,streak+terrace*.57)*pigment;
 bank*=exp(1.45*dust+.64*df(p*142.));
 float shore=smoothstep(-.09,.24,streak+lava*.47+.4*dust);
 bank*=.43+.57*smoothstep(.0,.035+shore*.093,h);
 bank+=vec3(.112,.069,.032)*exp(-48.*abs(h-.038-.016*streak))*shore*exp(1.8*dust);
 // Wet gravel terraces, bleached sediment and scalloped strandlines.
 float silt=df(vec2(63.*h+streak*2.,s.y*3.))+dust*.47;
 float hummock=grains(q*vec2(3.,.7),px*1.3).r;
 float shell=exp(-62.*abs(h-.012-.021*streak));
 bank=mix(bank,vec3(.25,.174,.085)*(.71+hummock),smoothstep(.065,.39,silt)*.55);
 bank*=.7+.58*hummock;
 bank+=shell*vec3(.084,.069,.047)*smoothstep(-.29,.26,silt);
 float flood=smoothstep(.0,.15,-a+.13*streak);
 vec3 sea=mix(vec3(.038,.088,.102),vec3(.23,.405,.45),.37+.55*flood+streak+.32*terrace+.14*dust);
 float flow=df(vec2(s.x*49.+streak*1.3,s.y*3.8+t*.042));
 sea*=vec3(.74,.865,.936)*(.81+.72*flow+.16*flood);
 sea+=vec3(.44,.54,.62)*pow(1.+rd.y,3.);
 vec3 sun=normalize(vec3(.29,.245,1.));
 float glint=dot(reflect(rd,vec3(0,1,0)),sun);
 // Wind streaks cross the flow. Filter capillary waves beyond the near banks.
 vec2 wind=vec2(p.x-.26*p.y,p.y+.26*p.x);
 wind.y+=.006*df(p*28.)+.001*df(p*97.);
 float gust=smoothstep(-.21,.19,df(p*11.+.04*t)+streak*.5);
 float ripple=dn(wind*vec2(82.,479.)+vec2(.17,-.87)*t);
 ripple+=.62*dn(wind*vec2(134.,985.)-t*1.2)*(1.-smoothstep(.001,.0026,px));
 ripple*=.42+.93*gust;
 float flash=smoothstep(.22,.65,ripple);
 sea*=.78+.25*gust+.27*ripple;
 sea+=vec3(.54,.69,.75)*(.141*gust+.19*flash)*(.9+rd.y*.71);
 sea+=vec3(.61,.45,.26)*flash*exp(6.*(glint-1.));
 vec3 light=vec3(1.,.602,.285)*(2.2*exp(102.*(glint-1.))+.19*exp(13.*(glint-1.)));
 sea+=light*exp(2.6*ripple+.56*dust);
 bank+=light*(.018+.21*exp(-54.*max(0.,h)))*exp(2.7*dust);
 vec2 uvG=vec2(dFdx(h),dFdy(h))/max(px,.0001);
 vec3 nBar=normalize(vec3(-uvG*.096,1.));
 float shade=max(0.,dot(nBar,normalize(vec3(-.45,.87,.3))));
 bank*=.71+.97*shade;
 float slick=exp(-max(h,0.)*89.);
 bank+=slick*(vec3(.022,.029,.038)+light*.16);
 sea+=vec3(1.2,.78,.38)*smoothstep(.27,.58,ripple)*pow(max(0.,glint),67.);
 // Fine glacial flour carried in eddies along slack water.
  float edgeBand=exp(-abs(h)*35.);
  float silk=df(vec2(s.x*32.+1.25*streak+flow,s.y*5.-.023*t));
  sea=mix(sea,vec3(.158,.235,.223)+light*.3,.53*edgeBand*smoothstep(-.2,.22,silk));
  sea*=.84+.16*flood;
  bank+=vec3(.032,.026,.019)*pow(max(0.,hummock),2.)*shade;
 sea+=vec3(.29,.37,.36)*exp(-54.*abs(surge))*(.5+gust);
 vec3 col=mix(bank,sea,water);
 col*=.72+.39*smoothstep(-.14,.16,df(p*1.87+12.));
 float mist=0.;
 for(int i=0;i<5;i++){
  vec2 v=eye.xz+rd.xz*d*(.77+.045*float(i));
  v.x-=t*.006;
  mist+=smoothstep(.106,.37,df(v*vec2(2.,7.)+df(v*5.)*.53));
 }
 col=mix(col,vec3(.54,.433,.344)+light*.24,1.-exp(-hazeGain*(.032*d*d+.083*mist*d)));
 col=scatterAir(col,eye,rd,d,normalize(vec3(.29,.18,1.)),vec3(.32,.382,.45),vec3(.25,.15,.068),vec4(.02,.16,.227,.914));
 col*=1.15-.17*dot(uv,uv);
 if(iDebug==1)col=vec3(water);
 col=col*(2.51*col+.03)/(col*(2.43*col+.59)+.14);
 color=vec4(pow(clamp(col,0.,1.),vec3(.4545)),1.);
}



