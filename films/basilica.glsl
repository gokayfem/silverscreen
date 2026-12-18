uniform highp sampler2D geology,evergreen,deciduous;
uniform float divider;
bool revised(){return true;}
float siteHash(vec2 p){vec3 q=fract(p.xyx*vec3(.109,.113,.105));q+=dot(q,q.yzx+34.3);return fract((q.x+q.y)*q.z);}
vec3 grains(vec2 p,float footprint){
 float lod=clamp(log2(max(.8,1024.*footprint)),0.,9.);
 vec3 a=textureLod(geology,p,lod).rgb;
 vec3 b=textureLod(geology,mat2(1.71,-1.32,1.32,1.71)*p+.24,lod+1.1).rgb;
 return mix(a,b,.31);
}
vec3 weatherRock(inout vec3 N,vec3 P,float freq,float px,float relief){
 vec3 k=N*N;k*=k;k/=max(.001,dot(k,vec3(1.)));
 vec3 a=textureLod(geology,P.zy*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 b=textureLod(geology,P.xz*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 c=textureLod(geology,P.xy*freq,clamp(log2(max(1.,freq*px*1024.)),0.,9.)).rgb;
 vec3 m=k.x*a+k.y*b+k.z*c;
 vec3 g=vec3(a.r-a.b,b.r-b.b,c.r-c.b);
 N=normalize(N+relief*(g-N*dot(N,g)));
 return m;
}
vec4 stand(highp sampler2D tex,vec2 coord,float index,float px){
 if(min(coord.x,coord.y)<.004||max(coord.x,coord.y)>.996)return vec4(0.);
 vec2 uv=(vec2(mod(index,4.),1.-floor(index*.25))+coord)*vec2(.25,.5);
 vec4 tree=textureLod(tex,uv,clamp(log2(max(1.,px*940.)),0.,5.));
 tree.rgb/=max(.01,tree.a);
 tree.a=smoothstep(.21,.59,tree.a);
 return tree;
}

uniform highp sampler3D airVolume;
uniform float hazeGain;
// A continuous periodic density field in world units with horizontal advection.
float airPocket(vec3 p,float height,float scale){
 vec3 q=(p-vec3(0.,height,0.))/scale;
 q*=vec3(.094,.27,.094);
 q+=vec3(-.0031,.00015,.0011)*iTime+vec3(.31,.49,.11)+iSeed*.029;
 float a=textureLod(airVolume,q,0.).r;
 float b=textureLod(airVolume,vec3(q.z,q.x,q.y)*2.43+vec3(.16,a*.28,.13),0.).r;
 return smoothstep(.17,.84,.72*a+.28*b);
}
// Integrate aerial perspective from the eye towards the nearest occluder.
// cfg = base height, scale height, extinction, length of the clear near field.
vec3 scatterAir(vec3 rgb,vec3 eyePos,vec3 viewRay,float D,vec3 lightDir,vec3 ambientAir,vec3 sunAir,vec4 cfg){
 if(hazeGain<=0.||D<=cfg.w)return rgb;
 float H=cfg.y;
 float len=min(D-cfg.w,95.*H);
 float stepLen=len/10.;
 float cosine=clamp(dot(normalize(viewRay),normalize(lightDir)),-1.,1.);
 float phase=.112/pow(max(.076,1.49-1.4*cosine),1.5);
 float T=1.;
 vec3 scatter=vec3(0.);
 for(int k=0;k<10;k++){
  float along=cfg.w+(float(k)+.5)*stepLen;
  vec3 P=eyePos+viewRay*along;
  float variation=airPocket(P,cfg.x,H);
  float base=(P.y-cfg.x)/H;
  float level=exp(-max(.0,base+.76*(.5-variation)));
  float density=.13+level*(.17+1.63*variation*variation);
  float attenuation=exp(-cfg.z*stepLen*hazeGain*density);
  float light=.58+.42*smoothstep(.1,.86,variation+.24*base);
  vec3 source=ambientAir*(.74+.26*light)+sunAir*phase*light;
  scatter+=T*(1.-attenuation)*source;
  T*=attenuation;
 }
 return T*rgb+scatter;
}

float repA(float x,float w){return abs(mod(x+.5*w,w)-.5*w);}
float opening(vec2 p){
 float x=3.-repA(p.x,6.);
 return min(p.y-12.2,1.84-length(vec2(x,max(p.y-15.4,0.))));
}
vec2 solarAngle(){return mix(vec2(.34,1.45),vec2(.87,.82),smoothstep(2.,28.,filmTime));}
float lightA(vec3 p,float b){
 vec2 q=p.zy+(8.-p.x)*solarAngle();
 float f=smoothstep(-b,b,opening(q));
 float x=3.-repA(q.x,6.);
 return (.12+.88*smoothstep(0.,8.,filmTime*3.-q.x+5.))*f*smoothstep(.055-b,.10+b,x)*smoothstep(.043-b,.063+b,abs(q.y-15.4));
}
vec3 shelves(vec2 p,float px){
 float tier=mod(p.y,4.);
 float row=floor(p.y/.4);
 float v=mod(p.y,.4);
 float a=siteHash(vec2(floor(p.x/1.5),row)+iSeed);
 float u=(p.x+.016*sin(row)*v*10.)*(9.+6.*a)+a;
 float n=siteHash(vec2(floor(u),row+iSeed));
 float h=.217+.106*a+.048*n;
 float r=fract(n*76.);
 float edge=abs(fract(u)-.5);
 vec3 leather=mix(vec3(.058,.018,.009),vec3(.41,.125,.034),r*r);
 if(n<.28) leather=mix(vec3(.014,.021,.019),vec3(.075,.115,.098),r);
 if(n>.87) leather*=vec3(1.8,2.6,3.);
 float band=repA(v-.069,.074);
 float gold=1.-smoothstep(.001,.004+px*.34,band);
 if(abs(v-.195)<.025&&edge<.32)gold+=step(.47,fract(230.*v))*step(.43,fract(n*260.+floor(u*7.)));
 leather+=vec3(.77,.44,.12)*gold*(.14+.86*n);
 leather*=.25+.85*smoothstep(0.,.28,.49-edge);
 leather*=smoothstep(.005,.05,v)*(1.-smoothstep(h-.005,h+.003,v));
 if(fract(a*43.)>.92&&n>.45)leather*=.08;
 vec3 wood=vec3(.215,.076,.022);
 if(v<.033)leather=wood*(v<.008?.19:v>.024?1.9:.67);
 float x=repA(p.x,1.5);
 if(x<.073)leather=wood*(.48+.7*cos(114.*x)+.74*step(.031,x));
 if(tier<.19||tier>3.86)leather=wood*(.55+.34*cos(54.*tier)+.6*step(.87,cos(123.*tier)));
 return max(vec3(.006),leather)*(.39+.65*smoothstep(.05,.32,x))*(.45+.55*smoothstep(0.,.68,tier));
}
bool ironA(vec2 p){
 float y=mod(p.y,4.);
 if(y>1.04&&y<3.72)return false;
 if(y>1.04||y<.06||y>.966||abs(y-.18)<.022)return true;
 float x=repA(p.x,.36);
 return x<.017||repA(p.x,1.8)<.048||abs(length(vec2(.18-x,repA(y-.37,.38)))-.149)<.013;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 o,f;
 if(shotIndex==0){o=vec3(-5.16,4.7+1.7*uShot,3.+8.*uShot);f=vec3(.33,.23,1);}
 else if(shotIndex==1){o=vec3(-4.6+.92*uShot,8.,12.+7.*uShot);f=vec3(-.38+.2*uShot,.15-.17*uShot,1);}
 else if(shotIndex==2){o=vec3(-2.+2.*uShot,6.+3.*uShot,17.+4.*uShot);f=vec3(.85,.59-.22*uShot,1);}
 else {o=vec3(.53-.53*uShot,8.-5.9*uShot,25.-14.*uShot);f=vec3(-.035+.035*uShot,.075+.14*uShot,1);}
 f=normalize(f);
 
 vec3 r=normalize(cross(vec3(0.,1.,0.),f));
 vec3 d=normalize(f*.95+r*uv.x+cross(f,r)*uv.y);
 float t=(54.-o.z)/d.z;
 int mat=0;
 vec3 N=vec3(0.,0.,-1.);
 float side=sign(d.x);
 float w=(side*8.-o.x)/d.x;
 if(w<t){t=w;mat=1;N=vec3(-side,0.,0.);}
 float g=-o.y/d.y;
 if(g>0.&&g<t){t=g;mat=2;N=vec3(0.,1.,0.);}
 // Barrel vault, with transverse stone ribs
 vec2 oc=o.xy-vec2(0.,16.);
 float aa=dot(d.xy,d.xy),bb=dot(d.xy,oc);
 float c=(-bb+sqrt(max(0.,bb*bb-aa*(dot(oc,oc)-64.))))/aa;
 if(c<t&&o.y+c*d.y>16.){t=c;N=vec3(-normalize(oc+c*d.xy),0.);mat=3;}
 for(int k=0;k<8;k++){
  float z=12.+6.*float(k);
  float l=(z-.3-o.z)/d.z;
  vec3 p=o+l*d;
  if(l<t&&p.y>15.8&&length(p.xy-vec2(0.,16.))>7.32){t=l;mat=4;N=vec3(0.,0.,-1.);}
  for(int j=0;j<2;j++){
   vec2 center=vec2(j==0?-6.37:6.37,z);
   vec2 delta=o.xz-center;
   float A=dot(d.xz,d.xz),B=dot(delta,d.xz);
   float radius=.36;
   for(int h=0;h<2;h++){
    float disc=B*B-A*(dot(delta,delta)-radius*radius);
    float s=(-B-sqrt(max(0.,disc)))/A;
    float y=o.y+s*d.y;
    float m=repA(y,4.);
    radius=.36+.113*(1.-smoothstep(.28,.55,m))+.044*step(.76,cos(52.*m))+.16*smoothstep(15.,16.,y);
    if(h==1&&disc>0.&&s>0.&&s<t&&y<16.2){t=s;mat=5;N=vec3(normalize(delta+d.xz*s).x,0.,normalize(delta+d.xz*s).y);}
   }
  }
 }
 for(int k=1;k<=3;k++){
  float s=(float(k)*4.-o.y)/d.y;
  vec3 p=o+s*d;
  if(s>0.&&s<t&&(abs(p.x)>5.89||p.z>52.)){t=s;mat=6;N=vec3(0.,-sign(d.y),0.);}
 }
 float s=(side*5.89-o.x)/d.x;
 vec3 p=o+s*d;
 if(s>0.&&s<t&&p.y>3.71&&p.y<13.05&&ironA(p.zy)){t=s;mat=7;N=vec3(-side,0.,0.);}
 s=(52.-o.z)/d.z;p=o+s*d;
 if(s<t&&p.y>3.71&&p.y<13.05&&ironA(p.xy)){t=s;mat=7;N=vec3(0.,0.,-1.);}
 // banks of oak reading desks
 s=(.89-o.y)/d.y;p=o+s*d;
 if(s>0.&&s<t&&abs(p.x)<4.4&&repA(p.x,3.)<.86&&repA(p.z,6.)<2.54){t=s;mat=8;N=vec3(0.,1.,0.);}
 p=o+d*t;
 float px=t/iResolution.y;
 vec2 q=mat==1?p.zy:p.xy+vec2(9.,0.);
 vec2 tex=p.xy+p.z*vec2(.72,.29);
 vec3 grit=grains(tex*.27,px*.27);
 vec3 albedo=vec3(.32,.218,.132);
 vec3 emit=vec3(0.);
 float ao=1.;
 if(mat<=1){
  if(p.y<12.05)albedo=shelves(q,px);
  else {
   float win=opening(q);
   float x=3.-repA(q.x,6.);
   albedo*=.65+.32*cos(47.*win);
   if(win>0.){
    float bar=min(repA(x,.613)-.044,abs(p.y-15.4)-.061);
    float lead=min(repA(q.x+q.y,.31),repA(q.x-q.y,.31));
    albedo=vec3(.027,.018,.009);
    if(bar>0.)emit=vec3(1.,.827,.56)*(mat==1&&p.x>0.?14.:.38)*(.16+.84*smoothstep(.0,.023,lead))*(.36+grit.r);
   }
  }
  ao*=.45+.55*smoothstep(.0,.9,repA(q.x,6.));
 }else if(mat==2){
  float m=min(repA(p.x,1.),repA(p.z,1.));
  albedo*= (.74+.18*cos(3.14159*(floor(p.x)+floor(p.z))))*(.46+.54*smoothstep(.0,.026,m));
  ao*=.23+.77*smoothstep(.66,1.32,repA(p.x,3.));
  if(abs(p.x)>4.5)ao*=.27;
 }else if(mat==3){
  float a=atan(p.y-16.,p.x)*8.;
  float m=min(repA(a,1.57),repA(p.z,1.5));
  albedo=vec3(.118,.067,.039)*(.5+.46*cos(m*14.)+.51*step(.1,m));
  ao*=.46+.54*smoothstep(.23,.9,repA(p.z,6.));
 }else if(mat==5){
  float a=atan(N.x,N.z);
  albedo*=.68+.32*cos(20.*a);
  ao*=.35+.65*smoothstep(.16,.64,repA(p.y,4.));
 }else if(mat>=6){
  albedo=vec3(.117,.039,.009);
  if(mat==7){
   float y=mod(p.y,4.);
   albedo=y>.04&&y<.96?vec3(.024,.019,.014):vec3(.245,.124,.041)*(.62+.51*cos(y*104.));
  }
  if(mat==8&&siteHash(floor(p.xz*vec2(1.,1.88)))>.7&&repA(p.x,1.)<.32&&repA(p.z,.532)<.17)albedo=vec3(.78,.58,.31);
 }
 albedo*=.47+1.16*grit.r+.26*grit.b;
 vec3 sun=normalize(vec3(1.,solarAngle().yx));
 float direct=lightA(p,.074)*max(0.,dot(N,sun));
 vec3 amb=mix(vec3(.25,.179,.138),vec3(.43,.459,.51),smoothstep(2.,15.,p.y));
 vec3 col=emit+albedo*ao*(amb*(.65+.43*max(N.x,0.))+direct*vec3(11.,7.43,3.92));
 // single scattering through clerestory
 float jitter=siteHash(fragCoord);
 float fog=0.;
 for(int j=0;j<42;j++){
  float a=(float(j)+jitter)*t/42.;
  vec3 b=o+d*a;
  fog+=lightA(b,.12+.023*(8.-b.x))*exp(-a*.051)*max(.23,1.+hazeGain*(airPocket(b,4.,3.5)-.34));
 }
 float trans=exp(-t*.026);
 col=scatterAir(col,o,d,t,sun,vec3(.103,.082,.061),vec3(.47,.287,.143),vec4(2.,7.,.014,3.));
 col=col*trans+vec3(.087,.095,.11)*(1.-trans)+fog*t/42.*vec3(.053,.033,.014)*(.62+pow(max(dot(d,sun),0.),5.)*2.);
 col*=1.37/(1.+.28*dot(uv,uv));
 col=clamp((col*(2.51*col+.03))/(col*(2.43*col+.59)+.14),0.,1.);
 color=vec4(pow(col,vec3(.4545))+.026*(jitter-.5),1.);
}

