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

const vec3 fire=vec3(1.,.51,.18);
const float tau=6.283185;
float noiseH(vec2 p){
 vec2 u=fract(p);u=u*u*(3.-2.*u);p=floor(p);
 return mix(mix(siteHash(p),siteHash(p+vec2(1,0)),u.x),mix(siteHash(p+vec2(0,1)),siteHash(p+1.),u.x),u.y);
}
float mist(vec2 p){
 float f=0.,a=.52;
 for(int i=0;i<6;i++){f+=a*noiseH(p);p=mat2(1.8,1.,-1.,1.8)*p+8.;a*=.51;}return f;
}
vec3 heaven(vec3 d){
 float x=d.x/d.z;
 vec3 c=mix(vec3(.11,.30,.56),vec3(1.2,.75,.43),exp(-max(d.y,0.)*9.));
 float cir=mist(vec2(x*3.,d.y*26.)+iSeed);
 c=mix(c,vec3(1.3,.87,.57),smoothstep(.53,.82,cir)*.62);
 for(int j=0;j<3;j++){
 float k=float(j);
 float h=mist(vec2(x*(6.+k*4.),iSeed+k*15.));
 float ht=.005-.025*k+.104*pow(h,2.)+.008*mist(vec2(x*51.,k));
 if(d.y<ht)c=mix(vec3(.77,.53,.41),vec3(.155,.19,.26),k*.38+.13)*(.46+.71*mist(vec2(x*73.+d.y*38.,d.y*9.)))+.037*noiseH(vec2(x*110.,d.y*36.));
 }
 vec2 v=vec2(x*11.,d.y*62.)+iSeed;
 float f=mist(v);
 float cloud=1.-smoothstep(-.047,-.016,d.y-.088*(f-.42));
 return mix(c,mix(vec3(.35,.37,.46),vec3(1.46,1.03,.65),smoothstep(.25,.73,f+d.y*3.+.14)),cloud);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 ro,aim;
 if(shotIndex==0){ro=vec3(-66.+42.*uShot,39.-15.*uShot,-201.);aim=vec3(33.,23.,0.);}
 else if(shotIndex==1){ro=vec3(43.-25.*uShot,9.+5.*uShot,-116.+24.*uShot);aim=vec3(-4.,6.,-53.);}
 else if(shotIndex==2){ro=vec3(51.+24.*uShot,34.+17.*uShot,-59.+25.*uShot);aim=vec3(-6.,47.+4.*uShot,0.);}
 else {ro=vec3(42.-48.*uShot,38.+45.*uShot,-166.-65.*uShot);aim=vec3(-9.,24.,0.);}
 vec3 fw=normalize(aim-ro),rt=normalize(cross(vec3(0,1,0),fw));
 float powerUp=smoothstep(11.,17.,filmTime);
 
 vec3 d=normalize(fw*1.83+rt*uv.x+cross(fw,rt)*uv.y);
 vec3 sun=normalize(vec3(.38,.41,-.84));
 vec3 core=vec3(0,51,0);
 vec3 c=heaven(d);
 float dist=1e4;
 float g=ro.y/max(.001,-d.y);
 vec3 p=ro+d*g;
 float r=length(p.xz);
 float rim=304.+48.*mist(p.xz*.035+iSeed);
 if(r<rim){
 dist=g;
 vec3 sand=grains(p.xz*.044,g*.000029);
 float road=min(abs(r-140.),abs(r-245.));
 float spoke=abs(sin(atan(p.x,p.z)*4.))*r*.25;
 road=min(road,spoke);
 float v=mix(.65+noiseH(p.xz*.13)*.35,1.22,1.-smoothstep(2.,3.8,road));
 c=vec3(.237,.132,.076)*v*(.46+sand.r)*(.68+.5*mist(p.xz*.022));
 c*=1.-.4*smoothstep(290.,rim,r);
 c*=.33+.67*smoothstep(2.,4.,length(p.xz-sun.xz*clamp(dot(p.xz,sun.xz)/dot(sun.xz,sun.xz),-127.,0.)));
 c*=.42+.58*smoothstep(3.,8.,r);
 }
 // Walk through the narrow elevation band occupied by the radial array.
 if(g<570.){
 float start=(ro.y-6.7)/(-d.y);
 float shade=1.;
 for(int i=0;i<47;i++){
 float s=start+float(i)*2.85;
 if(s>min(g+2.,dist+5.))break;
 vec2 q=ro.xz+s*d.xz;
 float row=floor(length(q)/10.5+.5),rad=row*10.5;
 if(rad<24.||rad>285.||row==13.||row==23.)continue;
 float count=floor(rad*tau/10.);
 float stagger=siteHash(vec2(row,iSeed));
 float ix=floor(atan(q.x,q.y)*count/tau-stagger+.5);
 float a=(ix+stagger)*tau/count;
 if(abs(sin(a*4.))*rad<29.)continue;
 vec3 center=vec3(rad*sin(a),3.36,rad*cos(a));
 float rnd=siteHash(vec2(mod(ix,count),row+iSeed));
 if(rnd<.018)continue;
 float focus=smoothstep(-2.,1.,filmTime-14.+length(center.xz)*.055);
 vec3 n=normalize(normalize(core-center)+sun+vec3(.4,.62,0.)*(1.-focus)+vec3(.018*(rnd-.5),0.,.012*(rnd-.5)));
 vec3 u=normalize(cross(n,vec3(0,1,0))),w=cross(n,u);
 vec3 b=center-ro;
 float hit=dot(b,n)/dot(d,n);
 vec3 local=d*hit-b;
 vec2 st=vec2(dot(local,u),dot(local,w));
 vec2 edge=vec2(3.85,2.63)-abs(st);
 if(min(edge.x,edge.y)>0.&&hit>0.&&hit<dist){
 dist=hit;
 vec3 refl=reflect(d,n);
 vec2 cell=fract(st/vec2(1.28333,1.315));
 float seam=min(min(cell.x,cell.y),min(1.-cell.x,1.-cell.y));
 float y=refl.y+.065*(rnd-.5)+.014*(cell.y-.5);
 float glint=length(refl-sun);
 vec3 glass=mix(vec3(1.22,.72,.34),vec3(.025,.115,.29),smoothstep(-.03,.48,y));
 glass+=vec3(.28,.27,.23)*smoothstep(.5,.76,noiseH(refl.xz*17.+rnd*.3));
 if(y<0.)glass=mix(glass,vec3(.105,.085,.075),smoothstep(0.,.09,-y));
 glass+=fire*(6.*focus*(1.-focus)+3.5*exp(-glint*17.)+8.*exp(-glint*70.));
 glass*=.36+.69*rnd;glass+=fire*pow(clamp(1.-length(refl-vec3(.13,.06,-.99)),0.,1.),18.)*.5;
 if(dot(n,d)>0.)glass=vec3(.105,.125,.15)*(.84+.23*rnd);
 c=mix(vec3(.047,.054,.062),glass,smoothstep(.006,.021,seam));
 if(min(edge.x,edge.y)<.054)c=vec3(.53,.39,.27)*(.4+abs(dot(u,sun)));
 }
 float post=dot(b.xz,d.xz)/dot(d.xz,d.xz);
 vec3 h=d*post-b;
 if(post<dist&&length(h.xz)<.15&&h.y<.12&&h.y>-3.36){dist=post;c=vec3(.095,.083,.073);}
 }
 if(dist==g){
 vec2 q=p.xz+sun.xz*3.36/sun.y;
 float row=floor(length(q)/10.5+.5),rad=row*10.5;
 float count=max(1.,floor(rad*tau/10.));
 float stagger=siteHash(vec2(row,iSeed));
 float a=(floor(atan(q.x,q.y)*count/tau-stagger+.5)+stagger)*tau/count;
 if(rad>=24.&&rad<=285.&&row!=13.&&row!=23.&&abs(sin(a*4.))*rad>=29.){
 vec2 offset=q-rad*vec2(sin(a),cos(a));
 shade=.27+.73*smoothstep(3.,3.8,max(abs(offset.x),abs(offset.y)*.83));
 }
 c*=shade;
 }
 }
 // Receiver casing, service levels and shaft.
 for(int j=0;j<9;j++){
 vec3 spec=vec3(2.12,0.,45.);
 if(j==1)spec=vec3(3.,43.,47.);
 if(j==2)spec=vec3(3.45,46.,46.6);
 if(j==3)spec=vec3(2.9,47.,55.);
 if(j==4)spec=vec3(3.28,55.,56.6);
 if(j==5)spec=vec3(2.46,56.6,57.3);
 if(j==6)spec=vec3(.12,57.,60.);
 if(j==7)spec=vec3(2.43,36.,36.5);
 if(j==8)spec=vec3(3.7,0.,5.);
 float k=dot(ro.xz,d.xz)/dot(d.xz,d.xz);
 vec2 nearP=ro.xz-k*d.xz;
 float disc=spec.x*spec.x-dot(nearP,nearP);
 if(disc<0.)continue;
 float hit=-k-sqrt(disc/dot(d.xz,d.xz));
 vec3 h=ro+hit*d;
 if(hit>dist||h.y<spec.y||h.y>spec.z)continue;
 dist=hit;
 float light=max(0.,dot(normalize(h.xz),sun.xz));
 float l=atan(h.x,h.z);
 c=vec3(.09,.107,.14)+vec3(.82,.56,.34)*light;
 c*=.65+.35*noiseH(vec2(l*67.,h.y*.8));
 if(j==0){
 float service=abs(fract(l*2.4)-.53);
 c*=.33+.67*smoothstep(.018,.042,service);
 c*=.41+.59*smoothstep(.04,.22,abs(mod(h.y,6.)-3.));
 float ladder=1.-smoothstep(.033,.084,abs(l-2.92));
 c=mix(c,vec3(.024,.022,.02),ladder*(.53+.43*step(.54,fract(1.91*h.y))));
 c*=.32+.68*smoothstep(1.,6.,h.y);
 }
 if(j!=0)c*=.17;
 if(j==3)c=vec3(.13)+powerUp*vec3(7.,3.4,1.15)*(.81+.19*cos(l*42.));
 if(j==0)c*=.68+.32*smoothstep(0.,.07,fract(h.y*.48));
 }
 if(dist<999.)c=mix(c,vec3(.42,.341,.29),1.-exp(-dist*.00056));
 c=scatterAir(c,ro,d,min(dist,480.),sun,vec3(.296,.30,.324),vec3(.96,.61,.38),vec4(4.,17.,.00235,48.));
 float halo=length(cross(core-ro,d));
 c+=powerUp*fire*(1.37*exp(-halo*.24)+.21*exp(-halo*.056));
 c*=.50-.078*dot(uv,uv);
 c=c*(2.51*c+.03)/(c*(2.43*c+.59)+.14);
 color=vec4(pow(clamp(c,0.,1.),vec3(.48))+.016*(siteHash(fragCoord)-.5),1.);
}
