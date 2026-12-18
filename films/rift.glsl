float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),u.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),u.x),u.y);
}
float f(vec2 p){
 float v=0.,a=.52;
 for(int j=0;j<6;j++){v+=a*n(p);p=mat2(1.7,-1.22,1.22,1.7)*p+5.;a*=.49;}
 return v;
}
float bank(vec2 p){
 float x=p.x-4.9*sin(.143*p.y)-2.6*sin(.36*p.y+1.)+7.*(n(.24*p)-.5)+1.6*(n(.85*p)-.5);
 float y=abs(x)-1.1-3.8*n(.22*p+36.);
 float b=abs(x+8.*sin(.13*p.y+.45))-.3-1.6*n(.33*p);
 return min(min(y,b),abs(x-11.*sin(.178*p.y+1.6))-1.29);
}
float land(vec2 p){
 float d=bank(p);
 // Faulted clinker ridges. Keep coarse relief and collapsed channel rims separate.
 float ridge=abs(n(p*vec2(.36,.81)+.18*n(p*1.7))-.5);
 float h=smoothstep(.03,.34,ridge)*.59+.15*d+5.*n(p*.102+3.)+2.2*abs(n(.41*p)-.5)+.53*n(1.7*p)+.22*n(p*4.);
 return max(.046*n(2.*p),smoothstep(-1.,10.,d)*h+.44*smoothstep(-.42,1.2,d)+.48*(n(2.8*p)-.5)+.15*(n(p*8.)-.5));
}
float plates(vec2 p){
 vec2 m=vec2(8.);
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
 vec2 o=vec2(i,j),k=floor(p)+o;
 vec2 r=o-fract(p)+vec2(siteHash(k),siteHash(k+6.));
 float a=dot(r,r);m=vec2(min(a,m.x),min(m.y,max(a,m.x)));
 }
 return sqrt(m.y)-sqrt(m.x);
}
void mainImage(out vec4 color,in vec2 fc){
 vec2 uv=(fc-.5*iResolution)/iResolution.x;
 float run=shotProgress;
 vec3 ro=vec3(-11.+7.*run,16.-4.*run,-34.+9.*run);
 vec3 aim=vec3(0.,0.,-3.+5.*run);
 if(shotIndex==1){
  ro=vec3(9.-6.*run,11.,-12.+6.*run);
  aim=vec3(3.,0.,4.-3.*run);
 }else if(shotIndex==2){
  ro=vec3(-4.+8.*run,8.,-10.);
  aim=vec3(2.-5.*run,0.,-1.-4.*run);
 }else if(shotIndex==3){
  ro=vec3(4.-13.*run,14.+12.*run,-20.-14.*run);
  aim=vec3(-3.,0.,-8.+19.*run);
 }
 vec3 w=normalize(aim-ro),u=normalize(cross(vec3(0,1,0),w)),v=cross(w,u);
 vec3 rd=normalize(w+1.24*(uv.x*u+uv.y*v));
 float D=4.,lastD=D;
 for(int i=0;i<106;i++){
  vec3 q=ro+D*rd;
  float h=q.y-land(q.xz);
  if(h<0.)break;
  lastD=D;D+=max(.028,.36*h);
 }
 for(int j=0;j<7;j++){
 float m=.5*(D+lastD);vec3 q=ro+m*rd;
 if(q.y>land(q.xz))lastD=m;else D=m;
 }
 vec3 P=ro+D*rd;
 vec2 p=P.xz,e=vec2(.028,0.);
 vec3 N=normalize(vec3(land(p-e)-land(p+e),2.*e.x,land(p-e.yx)-land(p+e.yx)));
 float d=bank(p),px=D*1.24/iResolution.x;
 vec3 g=weatherRock(N,P,.051,px,3.5);
 float rock=smoothstep(.08,.83,g.r)*(.52+f(1.2*p));
 float ao=.35+.65*smoothstep(-.35,.65,P.y-.25*(land(p+.4)+land(p-.4)+land(p+vec2(.4,-.4))+land(p-vec2(.4,-.4))));
 vec3 L=normalize(vec3(.6,.45,1.));
 vec3 c=vec3(.45,.52,.6)*rock*ao*(.21+.47*max(0.,N.y)+max(dot(N,L),0.));
 c+=vec3(.23,.27,.31)*pow(max(0.,dot(N,normalize(L-rd))),15.)*ao;
 float shadow=1.;
 for(int j=1;j<=9;j++){
  float len=.09*float(j*j);
  float obstruction=land(p+len*L.xz)-P.y;
  shadow=min(shadow,smoothstep(-.13,.46,L.y-obstruction/len));
 }
 c*=.52+.48*shadow;
 float front=p.y-21.+1.36*filmTime;
 float breakout=exp(-.057*front*front);
 float hot=exp(-.83*max(0.,d)-.52*P.y);
 c+=vec3(1.,.213,.031)*hot*(.18+rock);
 vec2 q=p*vec2(1.2,.58)+vec2(0.,iTime*.23);
 q.y+=.24*sin(.38*iTime+q.x*1.3); q+=vec2(f(q*.87),f(q*.72+6.))*1.15;
 q+=vec2(f(q*3.2),f(q.yx*3.4))*.34;
 float vein=plates(q);
 float seam=plates(mat2(2.56,1.01,-1.01,2.56)*q+3.);
 vein=min(vein,.073+seam*.4+.09*n(q*3.));
 float heat=f(q*.86)+.18*(n(8.*q)-.5)-.075*d;
 float fire=smoothstep(.42,.95,heat-.26*vein)+.63*exp(-16.*vein);
 vec3 lava=vec3(.093,.071,.074)*(.4+rock)+vec3(1.38,.125,.005)*smoothstep(.0,.57,fire)+vec3(.07,.71,.196)*pow(min(fire,1.1),2.);
 // Fractured cooling skin with hotter incandescence along ruptures.
 float cooled=smoothstep(.036,.23,vein)*smoothstep(.29,.74,f(q*1.91)+.23*(g.g-.5));
 float crust=f(13.*q);
 vec3 glass=vec3(.066,.061,.065)*(.21+crust*1.07+ao*.32)+vec3(.15,.023,.007)*exp(-21.*seam);
 lava=mix(lava,glass,cooled*.94);
 lava+=vec3(.43,.207,.035)*exp(-36.*vein)*(.41+.77*crust);
 float molten=(1.-smoothstep(.08,.28,P.y))*(1.-smoothstep(-.25,.42,d));
 // Insulating crust rafts over a deforming, incandescent skin.
  float fracture=plates(q*4.23+crust*.18);
  float ash=exp(-32.*fracture)*smoothstep(.39,.8,crust);
  lava*=1.-.42*ash;
  lava+=vec3(.98,.28,.022)*exp(-73.*fracture)*(1.-smoothstep(.01,.17,vein))*(.32+.75*crust);
  c*=.85+.26*n(p*vec2(19.,25.));
 lava+=breakout*vec3(1.75,.59,.07)*(.27+.78*fire+.52*crust);
 c+=breakout*hot*vec3(1.2,.28,.03);
 c=mix(c,lava,molten);
 float faceLava=clamp(.5-.5*dot(N.xz,normalize(vec2(bank(p+.2*vec2(1,0))-d,bank(p+.2*vec2(0,1))-d)+.00001)),0.,1.);
 c+=hot*vec3(.39,.071,.009)*(.22+1.4*faceLava)*ao;
 c+=vec3(.22,.035,.005)*exp(-max(d,0.)*.45-P.y*.47)*rock;
 for(int i=0;i<28;i++){
 vec3 a=P-rd*D*(float(i)+.14+.72*siteHash(fc))/28.;
 float s=airPocket(a,1.,2.)*.69+.31*airPocket(a,0.,.64);
 float plumeCell=airPocket(vec3(a.x-.54*a.y,a.y-.43*iTime,a.z),.4,1.33);
  float k=smoothstep(.32,.82,s)*exp(-.26*a.y)*(.63+.82*plumeCell);
  k+=.57*exp(-.45*abs(a.y-1.5))*smoothstep(.38,.9,plumeCell)*exp(-.96*abs(bank(a.xz)));
 k*=1.+2.3*exp(-.13*abs(a.z-21.+1.36*filmTime));
 float r=exp(-.43*max(bank(a.xz-.46*a.y),0.)-.26*a.y);
 c=mix(c,vec3(.47,.46,.428)+vec3(.64,.025,-.173)*r,1.-exp(-.0079*D*k*hazeGain*(shotIndex==2?.52:.9)));
 }
 c=scatterAir(c,ro,rd,D,L,vec3(.43,.46,.5),vec3(.22,.18,.11),vec4(1.,7.,.024,19.));
 c*=1.06-.68*dot(uv,uv);
 c-=.81*max(c-.86,vec3(0.));
 if(iDebug==1)c=N*.5+.5;
 if(iDebug==2)c=vec3(molten,hot,ao);
 color=vec4(c+.018*(siteHash(fc)-.5),1.);
}

