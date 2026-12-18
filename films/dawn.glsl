// First Ascent. The envelope is a fluted surface of revolution.
// At the equator a round cap meets a tapering skirt; the lower frame
// is cut separately so the flame can light the translucent fabric.
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 u=fract(p),i=floor(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float fb(vec2 p){
 float a=.51,s=0.;
 for(int i=0;i<6;i++){s+=a*n(p);p=mat2(1.64,1.27,-1.27,1.64)*p+7.32;a*=.50;}
 return s;
}
float sat(float x){return clamp(x,0.,1.);}
vec3 sun=normalize(vec3(-.481,.083,1.));
const vec3 gold=vec3(1.,.556,.24);
float balloon(vec3 v){
 float r=length(v.xz);
 float a=atan(v.z,v.x)*24.;
 float y=v.y;
 float g=length(vec2(r,y*.97))-1.;
 if(y<-.58)g=(r-.827-.805*(y+.58))*.779;
 g=max(g,-1.435-y);
 return g+min(1.,r*2.6)*(.011*cos(a)+.003*cos(2.*a));
}
float burner(float seed,float t){
 float pulse=smoothstep(.34,.95,cos((t-4.)*1.32+(seed-.11)*42.));
 pulse=max(pulse,smoothstep(14.,15.8,filmTime)*(1.-smoothstep(18.,20.,filmTime)));
 return (.022+.978*pulse)*(.93+.046*sin(31.*t)+.024*sin(54.*t));
}
// Integrate narrow tape marks across the projected pixel footprint.
float stripe(float offset,float radius,float width){
 return min(radius/width,sat((radius+width-abs(offset))/(2.*width)));
}
vec3 weave(vec3 v,vec3 ray,float seed,float t,float px){
 vec2 e=vec2(.002,0.);
 vec3 N=normalize(vec3(balloon(v+e.xyy)-balloon(v-e.xyy),balloon(v+e.yxy)-balloon(v-e.yxy),balloon(v+e.yyx)-balloon(v-e.yyx)));
 float u=atan(v.z,v.x)*3.81972+12.;
 float y=v.y;
 float lat=y<-.58 ? -3.88+(y+.58)*7.83 : asin(clamp(y*.97,-.999,.999))*6.5;
 float foreshorten=max(.22,-dot(N,ray));
 float du=min(.49,1.94*px/(max(.15,length(v.xz))*foreshorten));
 float dy=.5*px/foreshorten;
 u+=.011*sin(19.*y+u*3.)+.007*sin(41.*y-u*2.);
 float panel=floor(u); float style=mod(floor(seed*19.),4.);
 float q=abs(fract(u)-.5);
 float diamond=abs(y+.385)+q*.54;
 float rib=1.-stripe(.5-q,.022,du);
 float light=max(0.,dot(N,sun));
 float trans=pow(max(0.,dot(ray,sun)),4.);
 float side=pow(1.-sat(-dot(N,ray)),1.6);
 vec3 dye=seed<.57?vec3(.57,.032,.009):vec3(.008,.073,.095);
 vec3 cloth=mix(dye,dye*.39,step(1.,mod(panel,3.)));
 if(mod(panel,4.)<1.)cloth=mix(cloth,vec3(.89,.453,.128),.72);
 if(style<1.)cloth=mix(vec3(.64,.273,.077),vec3(.73,.51,.24),step(1.,mod(panel,2.)));
 if(style==1.)cloth=mix(vec3(.011,.049,.085),vec3(.52,.153,.063),step(.37,fract(y*1.8+floor(u)*.5)));
 if(style==3.)cloth=mix(vec3(.068,.09,.11),vec3(.96,.34,.042),step(.51,fract(y*3.)));
 float edge=dy+.54*du;
 float cream=style==2.?1.-smoothstep(.39-edge,.39+edge,diamond):0.;
 float piping=style==2.?stripe(diamond-.36,.028,edge):0.;
 cloth=mix(cloth,vec3(.93,.63,.28),max(cream,max(stripe(y-.61,.046,dy),stripe(y+.87,.04,dy))));
 cloth=mix(cloth,dye*.16,max(piping,max(stripe(y-.678,.015,dy),stripe(y+.942,.014,dy))));
 if(y< -1.21 || y>.93)cloth=vec3(.023,.014,.018);
 float course=lat+.34*q*q+.043*sin(2.*u+lat*.4)+.018*sin(6.*u-lat);
 float seam=1.-stripe(fract(course)-.5,.032,min(.49,7.6*dy));
 float grain=mix(fb(vec2(u*5.,y*51.)),.5,smoothstep(.008,.038,dy));
 float folds=n(vec2(32.*u+grain*2.,lat*2.));
 float tape=(.45+.55*rib)*(.70+.30*seam);
 cloth*=(.85+.27*grain+.39*(folds-.5)*pow(2.*q,3.)*(1.-smoothstep(.015,.065,du)))*(.85+.27*hash(vec2(panel,floor(course+.5))));
 float flame=burner(seed,t);
 float through=sat(-dot(N,sun));
 vec3 c=cloth*(vec3(.073,.12,.181)*(.84+.47*N.y)+gold*(3.65*light+trans*(.16+.63*through+.88*side)));
 // The broad flame tip is inside the skirt. Its finite radius limits
 // irradiance near the throat, where the reinforcement blocks most light.
 vec3 delta=v-vec3(.016*sin(8.*t),-1.13+.035*sin(13.*t),0.);
 float d2=dot(delta,delta);
 float incident=.28+.72*sat(dot(N,delta)*inversesqrt(.01+d2));
 vec3 filterColor=vec3(.105+cloth.r,.022+.23*cloth.r+.31*cloth.g,.006+.067*cloth.g);
 c+=flame*filterColor*incident*.99/(.072+d2)*mix(.34,1.,smoothstep(-1.30,-1.18,y));
 return c*tape+gold*pow(side,3.)*(.066+1.5*light);
}
float bank(vec3 p){
 vec2 a=p.xz+iSeed*.317;
 return 1.72-p.y+.96*fb(a*.58+p.y*.3)+.83*n(a*.27);
}
float cloud(vec3 p){
 vec2 a=p.xz+iSeed*.317;
 float body=bank(p);
 if(body<-.40)return body;
 return body+.24*fb(a*2.9-p.y*.72)+.145*fb(a*6.27+p.y*.72);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime,k=sin((t-4.)*.154);
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.32+1.04*travel,3.81+.68*travel,-.89+1.31*travel);
  bearing=vec2(.16-.19*travel,.14-.19*travel);
 }
 else if(shotIndex==1){
  ro=vec3(-1.78+.79*travel,4.41+.51*travel,.76+1.48*travel);
  bearing=vec2(-.29+.19*travel,-.08+.13*travel);
 }
 else if(shotIndex==2){
  ro=vec3(.01+1.56*travel,4.61+.51*travel,2.28+.42*travel);
  bearing=vec2(.41-.37*travel,-.19+.26*travel);
 }
 else {
  ro=vec3(1.38-2.17*travel,4.86+1.47*travel,.97-2.71*travel);
  bearing=vec2(.06-.14*travel,.11-.29*travel);
 }
vec3 fw=normalize(vec3(bearing,1.));
 vec3 right=normalize(cross(vec3(0,1,0),fw));
 vec3 rd=normalize(fw*1.38+uv.x*right+uv.y*cross(fw,right));
 vec2 p=rd.xy/rd.z;
 float r=length(rd-sun);
 float high=fb(p*vec2(4.,14.)+iSeed*.131+vec2(.006*t,0.));
 vec3 fog=mix(vec3(.39,.249,.244),vec3(1.35,.65,.241),exp(-r*2.53));
 vec3 c=mix(fog,vec3(.049,.117,.237),smoothstep(.012,.327,p.y+.23*(high-.5)));
 c+=vec3(.9,.41,.21)*smoothstep(.48,.76,high)*.47;
 c+=gold*(.54*exp(-5.*r)+1.49*exp(-r*14.)+5.*(1.-smoothstep(.034,.036,r)));
 float depth=100.,id=0.;
 for(int i=0;i<5;i++){
  float j=float(i);
  float x=iSeed*.077+rd.x/rd.z*(5.+j*1.4)+j*17.+ro.x*(.019+j*.006);
  float h=fb(vec2(x,j+.37))*.234-.058-j*.041-.111*exp(-abs(p.x+.45)*5.);
  if(p.y<h){
   vec3 hill=mix(vec3(.043,.058,.11),fog,.79-.134*j);
   c=hill+gold*.36*exp(-r*4.);
   depth=55.-j*5.;id=1.;
  }
 }
 // Balloon positions are in world space. Bounding spheres keep empty sky cheap.
 for(int i=0;i<15;i++){
  float j=float(i),seed=hash(vec2(j,11.7+iSeed*.67));
  float lane=(j-3.)/11.;
  float zz=17.+16.*seed;
  float row=hash(vec2(j,7.+iSeed*.53));
  float x=-.811+lane*1.57+.032*(row-.5);
  float y=.188*(hash(vec2(j,1.+iSeed*.82))-.49)+.04;
  if(i>4&&(abs(x-.256)<.194||abs(x-.582)<.067||abs(x+.48)<.05||abs(x+.23)<.064||abs(x+.04)<.06))continue;
  vec3 b=vec3(x,y,1.)*zz+vec3(0.,4.42,0.);
  float size=.29+.47*hash(vec2(j,8.+iSeed*.273));
  if(i==0){b=vec3(1.67,4.81,6.34);size=.85;}
  if(i==1){b=vec3(-2.13,4.16,9.);size=.64;}
  if(i==2){b=vec3(5.,4.06,8.6);size=.48;}
  if(i==3){seed=fract(.682+iSeed*.177);b=vec3(-7.46,5.18,10.52);size=1.03;}
  if(i==4){b=vec3(-.47,4.87,12.63);size=.39;}
  if(i==0)b.y+=1.54*smoothstep(16.,28.,filmTime);
  b.y+=.1*sin(t*.42+j)+.07*k;
  b.x+=.13*k;
  vec3 o=(ro-b)/size;
  float nearT=-dot(o,rd);
  vec3 u=o+nearT*rd;
  if(dot(u,u)>4.2||size*(nearT-1.7)>depth)continue;
  float d=nearT-1.66;
  bool hit=false;
  vec3 a;
  for(int l=0;l<38;l++){
   a=o+d*rd;
   float g=balloon(a);
   if(g<.00056){hit=true;break;}
   d+=g*.87;
   if(d>nearT+1.6)break;
  }
  if(i==0&&iSeed==0.)seed=.11;
  vec3 paint;
  float coverage=1.;
  if(hit)paint=weave(a,rd,seed,t,.71*d/iResolution.y);
  else{
   // Intersect the vertical plane through the suspension axis.
   d=-dot(o.xz,rd.xz)/dot(rd.xz,rd.xz);
   a=o+d*rd;
   float xx=dot(normalize(vec2(rd.z,-rd.x)),a.xz);
   float X=abs(xx),h=a.y+1.75;
   if(X>.19||h<-.165||h>.34)continue;
   float pixel=max(.002,.65*d/iResolution.y);
   float fire=burner(seed,t);
   float rope=min(abs(X-.085-.15*h),abs(X-.061+.119*h));
   float line=(1.-smoothstep(.002,.004+pixel,rope))*min(1.,.006/pixel);
   paint=vec3(.016,.009,.007);
   float lip=h+.012*(1.-sat(X/.108));
   if(lip<.022&&X<.108+.093*lip){
    float wicker=.76+.24*sin(lip*184.+.55*sin(xx*175.))*(1.-smoothstep(.009,.022,pixel));
    float leather=1.-max(stripe(lip+.004,.011,pixel*.5),stripe(X-.067,.007,pixel*.5));
    float facing=.94-3.7*xx-.52*smoothstep(.066,.072,xx);
    paint+=vec3(.164,.067,.017)*wicker*leather*facing*smoothstep(-.16,-.119,h);
    paint+=gold*(.09+fire*.27)*stripe(lip-.014,.006,pixel*.5);
   }else if(h>.0){
    float metal=step(abs(h-.159),.014)*step(X,.087);
    coverage=max(line,metal);
    if(h>.17&&fire>.001){
     float jet=abs(xx+.008*sin(t*17.+h*49.))/(.016+.22*(h-.17));
     float glow=fire*exp(-jet*jet);
     paint+=vec3(5.,1.75,.27)*glow;
     coverage=max(coverage,sat(glow*3.));
    }
    if(coverage<.005)continue;
   }else continue;
  }
  d*=size;
  if(d>depth)continue;
  float haze=max(0.,d-4.)*(.021+.023*smoothstep(12.,30.,d));
  haze+=.26*smoothstep(9.,24.,d)*(1.-smoothstep(2.9,4.6,ro.y+rd.y*d));
  c=mix(c,mix(paint,fog,1.-exp(-haze)),coverage);
  depth=d;id=2.;
 }
 if(rd.y<.012){
  float ds=.084+max(.0,.15+rd.y)*1.08;
  float start=max(0.,(ro.y-3.51)/max(.003,-rd.y));
  float tr=1.;vec3 scatter=vec3(0.);
  for(int j=0;j<64;j++){
   float z=start+(float(j)+hash(fragCoord))*ds;
   if(z>min(depth,34.))break;
   vec3 pos=ro+rd*z;pos.x+=.028*t;
   float density=cloud(pos);
   if(density>.0){
    float facing=sat(.38+3.72*(density-cloud(pos+.23*sun)));
    float shade=max(0.,bank(pos+1.06*sun)+.18);
    float lit=facing*exp(-3.9*shade-2.65*density);
    float a=1.-exp(-density*ds*13.);
    vec3 ambient=mix(vec3(.029,.038,.089),vec3(.145,.134,.205),sat(.6+1.4*(pos.y-2.86)));
    vec3 light=ambient+vec3(1.92,.924,.358)*lit;
    scatter+=tr*a*mix(light,fog,1.-exp(-.022*z));
    tr*=1.-a;
    if(tr<.018)break;
   }
  }
  c=scatter+c*tr;
 }
 c+=gold*.19*exp(-4.9*r);
 c*=1.13-.168*dot(uv,uv);
 c=pow(1.-exp(-max(c,0.)*1.63),vec3(.489));
 if(iDebug==1)c=vec3(depth*.028);
 if(iDebug==2)c=vec3(.37,.28,.15)*id;
 color=vec4(c+.018*(hash(fragCoord)-.5),1.);
}
