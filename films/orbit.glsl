mat2 spin(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float vapor(vec3 p){return textureLod(airVolume,p,0.).r-.5;}
float storm(vec2 pos,float h){
 vec2 p=pos-vec2(-65,413);
 float r=length(p);
 // The wall tilts and scallops with height.
 vec2 center=vec2(5.,-2.)*smoothstep(0.,18.,h);
 vec2 wind=spin(-iTime*.019)*(p-center);
 float wall=length(wind*vec2(.94,1.05))+7.4*vapor(vec3(wind/138.,.82));
 vec2 q=spin(2.4*log(1.+r*.013)-.017*iTime/(1.+r*.009)+iSeed)*p;
 vec3 w=vec3(q/450.,.26+iSeed*.07);
 float outer=smoothstep(160.,520.,r); float v=mix(vapor(w),vapor(vec3(p/720.,iSeed*.05+.1)),outer);
 float core=exp(-.006*r);
 float spiral=dot(q,vec2(.021,.012));
 float flank=vapor(vec3(q/267.,.32));
 float band=sin(spiral+v*3.1+flank*1.5)*.78+.72*flank;
 float cover=-.079+core*.97+v*.98+(.288-.227*outer)*band+.46*vapor(w*2.7)+outer*(-.05+.51*vapor(vec3(p/260.,.2)));
 vec2 a=spin(-.016*iTime/(1.+.004*r))*p;
 vec3 b=vec3(a,h)+iSeed*16.;
 float n=vapor(b*.019)+.54*vapor(b.yzx*.059)+.25*vapor(b.zxy*.18);
 float eye=wall-23.-1.20*h+8.*v+5.*n;
 float tower=vapor(b/57.+.14*flank);
 float ice=vapor(vec3(a/7.,h/16.));
 float top=1.+cover*13.+n*4.6+1.2*ice+6.7*max(-.14,tower)+2.*vapor(b/110.)+(4.3+5.*flank)*exp(-.024*abs(wall-48.));
 float base=smoothstep(-2.,3.,min(eye,top-h))*smoothstep(-1.,4.,h);
 if(h<6.){
  float low=vapor(b/136.)+.5*n+.4*vapor(b/430.);
  base=max(base,smoothstep(0.,1.,h)*smoothstep(-1.,1.,-1.25+low*7.-h)*(.29+.71*smoothstep(9.,160.,r)));
 }
 // High cloud diffuses into an ice veil.
 return base*mix(.96,.36,smoothstep(12.,22.,h))*(.94+.37*ice);
}
void mainImage(out vec4 o,in vec2 fc){
 vec2 uv=(fc-.5*iResolution)/iResolution.y;
 float sweep=shotProgress;
 float roll=-.19+.26*sweep,tilt=-.46-.11*sweep;
 float altitude=362.-44.*sweep;
 vec2 track=vec2(-73.+65.*sweep,-33.);
 if(shotIndex==1){
  roll=.34-.26*sweep; tilt=-.72;
  altitude=294.-27.*sweep; track=vec2(-155.+126.*sweep,66.+33.*sweep);
 }else if(shotIndex==2){
  roll=.29+.56*sweep; tilt=-1.13-.11*sweep;
  altitude=231.-34.*sweep; track=vec2(-81.+36.*sweep,294.+33.*sweep);
 }else if(shotIndex==3){
  roll=-.26+.28*sweep; tilt=-.68+.183*sweep;
  altitude=342.+69.*sweep; track=vec2(28.+112.*sweep,-69.);
 }
 uv=spin(roll)*uv;
 vec3 d=normalize(vec3(uv,1.28));
 d.zy=spin(tilt)*d.zy;
 vec3 origin=vec3(0,6371.+altitude,0);
 float nearest=-origin.y*d.y;
 float impact=origin.y*length(d.xz);
 float limb=impact-6371.;
 vec3 sky=vec3(.003,.006,.013);
 vec3 blue=vec3(.049,.29,.82);
 sky+=blue*exp(-max(0.,limb-7.)*.046)*hazeGain;
 sky+=vec3(.42,.48,.24)*exp(-max(0.,limb-7.)*.108)*hazeGain;
 if(limb>23.){o=vec4(sky,1);return;}
 float t0=nearest-sqrt(max(0.,(23.-limb)*(6394.+impact)));
 float t1=nearest-sqrt(max(0.,-limb*(6371.+impact)));
 vec2 drift=track;
 float stormFlash=exp(-8.*abs(filmTime-11.3))+1.7*exp(-7.*abs(filmTime-17.61))+.83*exp(-10.*abs(filmTime-18.02));
 vec3 sun=normalize(vec3(-1.,.112,.42));
 float dt=min(8.,(t1-t0)/42.);
 float t=t0+dt*siteHash(fc);
 float trans=1.;
 vec3 c=vec3(0);
 for(int i=0;i<42;i++,t+=dt){
  vec3 p=origin+d*t;
  float h=length(p)-6371.;
  vec2 x=p.xz+drift;
  float rho=storm(x,h);
  if(rho<.005)continue;
  float s=0.,k=1.;
  float slope=dot(sun,p)/6371.;
  for(int j=0;j<6;j++){
   s+=storm(x+sun.xz*k,h+k*slope)*sqrt(k);
   k*=2.18;
  }
  // Short path for sunlit cloud rims and a broad diffuse tail.
  float local=storm(x+sun.xz*.44,h+.44*slope);
  float light=.81*exp(-.74*s-.31*local)+.29*exp(-.18*s)+.082*exp(-.041*s);
  vec3 amb=mix(vec3(.036,.064,.121),vec3(.14,.21,.34),smoothstep(2.,20.,h));
  vec3 col=amb+light*vec3(1.29,.96,.65);
  col+=vec3(.42,.61,1.1)*stormFlash*exp(-.033*length(x-vec2(-37.,397.))-.064*h);
  float alpha=1.-exp(-rho*dt*1.05);
  c+=col*alpha*trans;
  trans*=1.-alpha;
  if(trans<.01)break;
 }
 if(trans>.005){
  vec3 ground=origin+d*t1;
  vec2 x=ground.xz+drift;
  float shade=0.;
  for(int i=1;i<=8;i++){
   float k=float(i)*11.;
   shade+=storm(x+sun.xz*k,k*dot(ground,sun)/6371.);
  }
  float glint=pow(max(0.,dot(reflect(d,normalize(ground)),sun)),9.);
  c+=trans*(vec3(.002,.012,.032)+exp(-shade)*(.023+vec3(.47,.30,.14)*glint));
 }
 vec2 high=(origin+d*t0).xz+drift-vec2(-65.,413.);
 float R=length(high);
 vec2 ray=spin(-R*.0028+-iTime*.006)*high/max(R,1.);
 vec3 hair=vec3(ray*1.21+vapor(vec3(high/480.,.7))*.053,R/238.+iSeed);
 hair.xy+=.045*vec2(vapor(hair*.71),vapor(hair.yzx*.74));
 float outflow=vapor(hair)+.48*vapor(hair*2.3)+.28*vapor(hair*5.1);
 c=mix(c,vec3(1.38,1.14,.91),.245*smoothstep(-.14,.52,outflow)*smoothstep(60.,160.,R)*(1.-smoothstep(220.,620.,R)));
 // Scatter at ice crystal altitude over the tilted eyewall.
  float tendril=vapor(hair*vec3(8.,10.,2.3)+.41*outflow);
  float cirrus=smoothstep(.09,.42,tendril+.58*outflow)*smoothstep(44.,133.,R)*(1.-smoothstep(355.,712.,R));
  c=mix(c,vec3(.96,.953,1.12),cirrus*.24);
  c*=.966+.062*smoothstep(.0,.78,trans);
 float fog=1.-exp(-hazeGain*(.014+1.2*pow(t0*.00078,3.)));
 c=mix(c,vec3(.118,.335,.74),fog);
 float depthAir=pow(clamp(t0*.00085,0.,1.),2.);
  vec3 extinction=exp(-vec3(.31,.19,.082)*depthAir*hazeGain);
  c=c*extinction+vec3(.247,.539,1.13)*(1.-extinction);
 c=sqrt(1.-exp(-1.04*c));
 c=mix(c,sky,smoothstep(-19.,15.,limb));
 // Debug views isolate the optical depth and limb.
 if(iDebug==1)c=vec3(1.-trans);
 if(iDebug==2)c=vec3(fog);
 o=vec4(c,1);
}





