float h(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);
 return mix(mix(h(a),h(a+vec2(1,0)),b.x),mix(h(a+vec2(0,1)),h(a+1.),b.x),b.y);
}
float cloud(vec2 p){
 float s=0.,w=.53;
 for(int i=0;i<7;i++){s+=w*n(p); p=mat2(1.75,1.13,-1.13,1.75)*p+32.;w*=.51;}
 return s;
}
// Ten metres per world unit. Alternating spurs close off the river valley.
float sat(float x){return clamp(x,0.,1.);}
float ridge(vec2 p){
 float a=21.8+.38*p.x-.51*abs(p.y-21.+.32*p.x);
 float b=25.-.26*p.x-.41*abs(p.y-47.-.29*p.x);
 float c=28.+.17*p.x-.53*abs(p.y-75.+.41*p.x);
 float d=32.-.12*p.x-.37*abs(p.y-101.-.18*p.x);
 float e=38.+5.*sin(.086*p.x)-.35*abs(p.y-153.);
 return max(5.,max(max(a,b),max(max(c,d),e)));
}
float land(vec2 p){
 float f=n(p*.073)*4.6+n(p*.147+31.)*1.82+n(p*.317)*.89;
 return ridge(p)+f-3.57;
}
vec3 sun=normalize(vec3(-.62,.198,1.));
float stature(vec2 cell){
 float cohort=smoothstep(.22,.77,n(cell*.27+14.+iSeed*.37));
 return 1.12+1.92*h(cell+21.)+.96*cohort;
}
// Project the three nearest sunward crowns onto the receiving branch.
float canopy(vec2 cell,vec3 point){
 float light=1.;
 vec2 axis=normalize(sun.xz);
 for(int k=0;k<3;k++){
  vec2 other=cell+vec2(k==1?0.:-1.,k==2?2.:1.);
  vec2 root=.764*(other+.38*(vec2(h(other),h(other+7.))-.5));
  vec2 delta=root-point.xz;
  float height=stature(other);
  float y=(point.y+.198*dot(axis,delta)-land(root))/height;
  float side=abs(dot(delta,vec2(axis.y,-axis.x)));
  float radius=.15*height*pow(sat(1.-y),.62);
  light*=.18+.82*smoothstep(-.13,.12,side-radius+.48*max(0.,y-1.));
 }
 return light;
}
// Sample an actual volume of stacked branch whorls around a vertical bole.
float crown(vec3 p,float seed,float px,out vec3 spray){
 p.xz-=p.y*p.y*vec2(.032*sin(seed*47.)-.011,.019*cos(seed*13.));
 p.x-=.006*sin(6.*p.y+seed);
 float r=length(p.xz);
 float az=atan(p.x,p.z);
 float habit=sin(seed*4.);
 float ring=p.y*(15.+.55*seed)+seed+(5.9+2.*habit)*r+.24*sin(az*3.+seed+p.y*22.)+.79*n(vec2(p.y*16.,seed));
 // Follow each bough outwards. Fade unresolved needle clusters into the spray.
 float detail=1.-smoothstep(.003,.023,px);
 float tuft=n(p.xz*91.+vec2(seed,p.y*118.));
 float limb=.5+.5*sin(az*6.+floor(ring)*14.96+seed);
 float fray=n(p.xz*48.+floor(ring)*1.7);
 float layer=fract(ring)-.5;
 float whorl=(1.-smoothstep(.32,.50,abs(layer)))*(1.-smoothstep(.018,.056,px));
 limb=mix(.5,limb,whorl);
 fray=mix(.5,fray,whorl);
 float radius=(.155+.032*sin(seed*66.))*pow(max(0.,1.-p.y),.625+.19*habit)*smoothstep(.028,.26+.09*habit,p.y);
 radius*=.68+.53*n(vec2(az*1.5,seed+8.*p.y));
 radius*=.165+.52*limb+.59*fray+.57*(tuft-.5)*detail-(1.22-.52*smoothstep(.01,.04,px))*abs(layer);
 spray=vec3(mix(.5,smoothstep(-.22,.22,layer),whorl),fray,(tuft-.5)*detail);
 return min(r-radius,r-.007*max(0.,1.-p.y));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-5.+4.*travel,34.-4.*travel,-2.+5.*travel);
  bearing=vec2(.18-.16*travel,-.36+.14*travel);
 }
 else if(shotIndex==1){
  ro=vec3(1.+4.*travel,30.-1.5*travel,.7+3.*travel);
  bearing=vec2(.43-.24*travel,-.32+.17*travel);
 }
 else if(shotIndex==2){
  ro=vec3(3.-4.*travel,29.+2.*travel,1.+4.*travel);
  bearing=vec2(-.22-.28*travel,-.18+.21*travel);
 }
 else {
  ro=vec3(-2.-3.*travel,30.+6.*travel,4.-7.*travel);
  bearing=vec2(-.34+.26*travel,-.02-.28*travel);
 }
 vec3 rd=normalize(vec3(uv+bearing,1.19));
 float clearing=smoothstep(9.,19.,filmTime);
 float glow=pow(sat(dot(sun,rd)),9.);
 vec3 haze=vec3(.452,.586,.613)+vec3(.65,.354,.12)*glow;
 float sky=cloud(rd.xy*vec2(4.,18.)+vec2(.014*t,8.));
 vec3 c=mix(vec3(.866,.822,.735),vec3(.277,.44,.56),smoothstep(.0,.28,rd.y));
 c=mix(c,vec3(.775,.749,.69),smoothstep(.39,.73,sky));
 c+=vec3(.396,.192,.034)*glow;
 float dist=2.,id=0.;
 vec2 inv=1./(abs(rd.xz)+.000001);
 for(int i=0;i<277;i++){
  vec3 a=ro+rd*dist;
  if(a.y>53.||dist>203.)break;
  float gap=a.y-ridge(a.xz);
  if(gap>8.5){dist+=(gap-7.9)*.83;continue;}
  // Jump to the next grid boundary after testing the current tree.
  float stride=.764;
  vec2 tile=floor(a.xz/stride);
  vec2 exitD=(.5*stride+sign(rd.xz)*((tile+.5)*stride-a.xz))*inv;
  float farT=dist+min(exitD.x,exitD.y);
  float best=farT;
  for(int k=0;k<4;k++){
  vec2 cell=tile+vec2(k%2,k/2);
  float seed=h(cell);
  vec2 root=stride*(cell+.0+.38*(vec2(seed,h(cell+7.))-.5));
  float base=land(root);
  float size=stature(cell);
  float u=clamp(dot(root-ro.xz,rd.xz)/dot(rd.xz,rd.xz),dist,farT);
  vec3 q=(ro+rd*u-vec3(root.x,base,root.y))/size;
  if(q.y<1.05 && q.y>-.04 && length(q.xz)<.204*(1.35-q.y)){
   float start=max(dist,u-.192*size*(1.24-q.y));
   for(int j=0;j<21;j++){
    float s=start+float(j)*size*(.019*(1.24-q.y)+.0003);
    if(s>best)break;
    vec3 v=(ro+rd*s-vec3(root.x,base,root.y))/size;
    if(v.y>1.||v.y<0.)continue;
    float px=s/(1.19*iResolution.y*size);
    vec3 spray;
    float d=crown(v,seed*21.,px,spray);
    if(d<min(.014,.23*px)){
     float lit=sat(dot(normalize(v.xz),sun.xz)*.72+.34+.29*spray.z);
     float shadow=smoothstep(-.1,1.4,base+v.y*size+1.21-land(root+sun.xz*5.)-3.25);
     float vigor=.68*n(root*.52+iSeed*.61)+.32*h(cell+43.);
     float brightness=(.29+.69*sat(v.y))*(.74+.36*spray.x+.16*spray.y+.36*spray.z);
     vec3 needles=mix(vec3(.027,.079,.094),vec3(.071,.135,.081),vigor)*(.68+.58*seed);
     vec3 tips=mix(vec3(.295,.29,.17),vec3(.495,.372,.134),vigor);
     float exposure=.36+.73*spray.x+.35*spray.y;
     float openSky=canopy(cell,ro+rd*s);
     float outer=smoothstep(.021,.14,length(v.xz)+.082*v.y);
     float rim=pow(sat(1.+dot(normalize(v.xz),normalize(rd.xz))),2.);
     vec3 direct=tips*lit*exposure*(.55+.64*seed);
     direct+=vec3(.79,.482,.187)*outer*rim*(.18+.82*lit)*(.55+spray.z);
     float skylight=.41+.37*openSky+.45*outer+.17*spray.y;
     c=brightness*(needles*skylight+direct*shadow*openSky);
     best=s;id=1.;break;
    }
   }
  }
  
  }
  if(id>0.){dist=best;break;}
  if(a.y<land(a.xz)+.26){
   c=vec3(.039,.094,.081)*(.31+cloud(a.xz*3.));id=2.;break;
  }
  dist=farT+.0001;
 }
 if(id<.5)dist=211.;
 float fog=1.-exp(-.011*dist);
 c=mix(c,haze,fog*.61);
 // Bend the fog around broad folds of cold air before adding fine wisps.
 vec2 drift=vec2(.73,-.49)*iSeed;
 float stepSize=min(117.,dist)/68.;
 for(int j=0;j<68;j++){
  vec3 p=ro+rd*stepSize*(67.5-float(j));
  vec2 air=p.xz+drift;
  float fold=n(air*vec2(.082,.048)+vec2(.019*t,8.))-.5;
  float eddy=cloud((air+vec2(.32*t,fold*3.))*.165);
  float altitude=p.y-23.72-4.9*fold-4.1*(eddy-.5);
  float level=exp(-.42*abs(altitude))*smoothstep(12.,35.,p.z);
  float w=cloud((air+vec2(t*.49,p.y*1.42))*.064);
  float mist=level*smoothstep(.42,.69,w)*.29+.0026;
  float low=exp(-.61*abs(altitude-1.7*(eddy-.5)));
  mist+=.135*low*smoothstep(.28,.68,w)*smoothstep(5.,13.,p.z)*(1.-smoothstep(23.,30.,p.z));
  float breakThrough=smoothstep(5.,16.,filmTime-.24*p.x- .045*p.z);
  float amount=1.-exp(-mist*stepSize*(1.45-.91*breakThrough));
  vec2 beam=p.xz-p.y*sun.xz/sun.y;
  float shaft=n(beam*.142+vec2(.025*filmTime,0.))*.68+n(beam*.347)*.32;
  float sunlit=smoothstep(-2.,2.,p.y+4.23-land(p.xz+sun.xz*20.)-3.);
  vec3 scatter=vec3(.387,.501,.547)+vec3(.756,.501,.249)*sunlit*(.22+glow)*(.15+( .54+2.1*breakThrough)*shaft);
  vec2 plume=vec2(air.x-.76*t+.28*p.z,p.y-.115*p.z-3.6*fold+1.38*(eddy-.5));
  float tendril=cloud(plume*vec2(.229,.57));
  amount*=.38+1.21*smoothstep(.32,.68,tendril);
  amount+=level*.65*stepSize*smoothstep(.51,.77,tendril)*smoothstep(.34,.72,w);
  amount+=.063*low*stepSize*smoothstep(.51,.66,tendril)*smoothstep(.38,.64,eddy)*smoothstep(6.,15.,p.z);
  amount=sat(amount);
  c=mix(c,scatter,amount);
  c+=vec3(.96,.662,.34)*glow*sunlit*stepSize*(.009+.05*clearing)*smoothstep(.49,.82,shaft)*smoothstep(15.,21.,p.y)*(1.-smoothstep(32.,40.,p.y));
 }
 c*=1.04-.188*dot(uv,uv);
 c-=.67*max(c-.859,vec3(0.));
 c+=.019*(h(fragCoord)-.5);
 if(iDebug==1)c=vec3(dist*.006);
 if(iDebug==2)c=.5+.39*cos(vec3(1.,3.,5.)+id*1.81);
 color=vec4(c,1.);
}
