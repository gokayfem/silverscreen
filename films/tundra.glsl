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

float tn(vec2 p){
 vec2 a=floor(p),b=fract(p);b=b*b*(3.-2.*b);
 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y);
}
float tf(vec2 p){
 float f=0.,a=.51;
 for(int i=0;i<6;i++){f+=a*tn(p);p=mat2(1.64,1.23,-1.23,1.64)*p+12.1;a*=.5;}
 return f;
}
float axisT(float z){return .42*sin(1.45*z+2.)+.19*sin(.69*z);}
float fieldT(vec2 p){
 float x=abs(p.x-.6*axisT(p.y));
 float m=max(0.,x-.93+.65*(tn(p*1.2)-.5)+.26*(tn(p*4.1)-.5)+.067*(tn(p*13.2)-.5));m*=smoothstep(.0,.31,m);
 float ice=smoothstep(7.,16.,p.y);
 if(m==0.&&ice==0.)return 0.;
 vec2 q=p*.88+vec2(.001*iSeed,18.);
 float a=.6,r=0.;
 for(int i=0;i<8;i++){
 float n=1.-abs(2.*tn(q)-1.);
 r+=a*n*n;
 q=mat2(1.79,1.03,-1.03,1.79)*q+3.1;a*=.51;
 }
 return min(1.7,m*.85)*(.15+r)+ice*(1.34+.43*r);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 ro,fw;
 if(shotIndex==0){ro=vec3(-.48+.37*uShot,1.8-.52*uShot,-.5+1.1*uShot);fw=vec3(.14,-.42,1);}
 else if(shotIndex==1){ro=vec3(.43-.48*uShot,.57,1.+1.49*uShot);fw=vec3(-.22+.27*uShot,-.27,1);}
 else if(shotIndex==2){ro=vec3(-.3+.65*uShot,1.4,3.+1.3*uShot);fw=vec3(.18-.54*uShot,-1.37,1);}
 else {ro=vec3(.33-.65*uShot,1.+1.29*uShot,3.-2.5*uShot);fw=vec3(-.08+.16*uShot,-.32-.13*uShot,1);}
 fw=normalize(fw);vec3 rt=normalize(cross(vec3(0,1,0),fw));
 
 vec3 rd=normalize(1.29*fw+uv.x*rt+uv.y*cross(fw,rt));
 vec3 sun=normalize(vec3(-.83,.36,.47));
 float d=.12,prev=0.;
 for(int i=0;i<148;i++){
 vec3 b=ro+rd*d;
 float h=b.y-fieldT(b.xz);
 if(h<=0.||d>24.)break;
 prev=d;d+=max(.002*d,min(.075*d,.36*h));
 }
 for(int j=0;j<9;j++){
 float e=.5*(prev+d);vec3 b=ro+rd*e;
 if(b.y>fieldT(b.xz))prev=e;else d=e;
 }
 vec3 P=ro+d*rd;
 vec2 p=P.xz;
 float px=d/(1.29*iResolution.y);
 vec2 e=vec2(max(.001,px*.62),0.);
 vec3 N=normalize(vec3(fieldT(p-e)-fieldT(p+e),2.*e.x,fieldT(p-e.yx)-fieldT(p+e.yx)));
 float vis=1.,s=.014;
 for(int i=0;i<19;i++){
 vec3 b=P+s*sun;
 vis=min(vis,clamp(.55+6.*(b.y-fieldT(b.xz))/s,0.,1.));s*=1.39;
 }
 float cloud=tf(p*.48+vec2(.016*(iTime-4.),23.6));
 vis*=mix(.11,1.,smoothstep(.325,.53,cloud));
 float slope=N.y;
 vec3 rock=weatherRock(N,P,3.,px,.58);
 float grit=grains(mat2(4.96,3.71,-3.71,4.96)*p+.21*rock.r,px*7.).r;
 float detail=.55*rock.r+.45*grit;
 float lichen=tf(6.*p+4.1+.54*rock.r)+.29*(detail-.5);
 vec3 moss=mix(vec3(.27,.075,.027),vec3(.58,.333,.085),smoothstep(.28,.68,lichen));
 moss=mix(moss,vec3(.23,.22,.071),smoothstep(.44,.66,tf(p*2.25)));
 float z=p.y;
 vec2 q=vec2(p.x-axisT(z),z);
 q.x+=.14*(tf(p*4.)-.5)+.045*(tf(p*19.)-.5);
 float edge=abs(q.x)+.36*(tf(p*3.)-.5);
 vec2 u=q*vec2(6.,1.62)+vec2(2.6,.002*iSeed);
 u.x+=1.55*(tf(u*.74)-.5);
 float bars=tf(u),alluv=tf(u*vec2(4.,1.73));
 float x=q.x+.085*(bars-.5);
 float a=abs(x-.27*sin(3.2*z+.5))-.038-.062*bars;
 float b=abs(x+.31*sin(2.6*z+2.3))-.017-.057*alluv;
 float c=abs(x-.49*sin(1.97*z+4.6))-.029*bars;
 float cuts=min(a,min(b,c));
 float v=abs(bars-.485);
 cuts=min(cuts,max(edge-.64,.28*(v-.042)));
 float freshet=filmTime+2.8*p.y-32.;
 cuts-=.049*smoothstep(-1.,2.,freshet);
 cuts+=.024*(alluv-.5)+.008*(detail-.5);
 float meadow=smoothstep(.47,.78,edge+.22*(bars-.5)+.14*(alluv-.5));
 float snow=smoothstep(1.03,1.58,P.y+.43*(lichen-.45)+.47*smoothstep(7.,10.,z)-.88*(1.-slope));
 vec3 basalt=mix(vec3(.027,.025,.024),vec3(.141,.126,.11),smoothstep(.26,.78,alluv+.07*sin(97.*bars)));
 basalt*=.5+.5*smoothstep(.0,.037,cuts);
 vec3 albedo=mix(basalt,moss,meadow*smoothstep(.68,.96,slope)*smoothstep(.27,.47,lichen+.1));
 albedo*=clamp(.19+1.56*detail,.32,1.45);
 albedo=mix(albedo,vec3(.74,.84,.91),snow);
 vec3 ambient=vec3(.226,.297,.39)*(.38+.62*slope);
 N=normalize(N+vec3(rock.g-.15,.0,grit-.5)*.56*meadow);
 vec3 direct=vec3(2.24,1.72,1.14)*vis;
 vec3 col=albedo*(ambient+direct*max(0.,dot(N,sun)));
 float aa=clamp(fwidth(cuts)*.54,.0006,.018);
 if(cuts<aa&&P.y<.001){
 float variance;
 vec3 nw=seaNormal(p*1000.+vec2(0.,iTime*2.),px*1000.,variance);
 float glint=pow(max(0.,dot(nw,normalize(sun-rd))),74.);
 float silk=tf(u*vec2(7.,1.5));
 vec3 water=mix(vec3(.18,.39,.38),vec3(.045,.22,.24),smoothstep(.0,.059,-cuts+.039*(silk-.5)));
 water+=vec3(.29,.32,.27)*exp(-abs(freshet))*silk;
 water*=.79+.4*silk;
 water*=vec3(.32,.42,.51)+direct*.39;
 water+=vec3(.48,.62,.74)*(.045+.59*pow(1.-abs(dot(nw,rd)),4.))+direct*glint*.72;
 col=mix(col,water,1.-smoothstep(-aa,aa,cuts));
 }
 vec3 haze=mix(vec3(.44,.56,.68),vec3(1.,.79,.52),pow(max(0.,dot(rd,sun)),4.));
 col=mix(col,haze,1.-exp(-.062*max(0.,d-1.3)));
 col=scatterAir(col,ro,rd,d,sun,vec3(.32,.423,.534),vec3(1.22,.76,.36),vec4(.05,.46,.104,1.57));
 col=col*(1.42*col+.26)/(col*(1.4*col+.77)+.18);
 col*=1.-.098*dot(uv,uv);
 color=vec4(pow(max(vec3(0),col),vec3(.48)),1.);
 if(iDebug==1)color.rgb=vec3(d/16.);
 if(iDebug==2)color.rgb=.5+.5*N;
}

