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



float kh(vec2 p){return siteHash(p+iSeed*.29);}

float kn(vec2 p){

 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);

 return mix(mix(kh(i),kh(i+vec2(1,0)),f.x),mix(kh(i+vec2(0,1)),kh(i+1.),f.x),f.y);

}

float kf(vec2 p){return kn(p)*.53+kn(p*2.12)*.26+kn(p*4.41)*.14+kn(p*9.07)*.07;}

vec2 yard(vec2 p){

 float row=round(p.y/39.);

 p.x-=mod(row,2.)*18.;

 return vec2(mod(p.x+21.,42.)-21.,p.y-row*39.);

}

float rise(vec2 p){

 float d=max(abs(p.x)*.84,-p.y*.65)+kn(p*.033)*10.;

 float h=max(0.,(d-32.)*.113);

 return 2.7*(floor(h)+smoothstep(.58,1.,fract(h)));

}

float port(vec2 q,float y){

 float a=atan(q.x,q.y);

 float u=(fract(a*2.546479+.5)-.5)*4.32;

 return length(vec2(u,max(0.,y-1.27)))-.69;

}

float field(vec3 p){

 vec2 q=yard(p.xz);

 float g=rise(floor(p.xz-q+.5));

 float y=p.y-g,r=length(q);

 float d=(p.y-rise(p.xz)-.32*kn(p.xz*.73)-.08*kn(p.xz*3.))*.64;

 float v=kh(floor(p.xz-q+.5)+vec2(.1));

 float H=13.+8.*v;

 float chimney=max(r-1.65+.052*y,max(y-H,-y-2.));

 chimney=min(chimney,max(r-1.86+.052*H,abs(y-H+.39)-.29));

 chimney=min(chimney,max(r-1.72+.052*y,max(abs(mod(y,2.4)-1.2)-.055,y-H)));

 chimney=max(chimney,min(y-H+1.4,.94-.024*H-r));

 float body=max(abs(r-7.9)-3.05,max(-y-1.,y-4.+.43*abs(r-7.9)));

 body=max(body,min(r-9.95,-port(q,y)));

 body=min(body,max(abs(r-10.88)-.26,abs(y-2.89)-.16));

 float a=atan(q.x,q.y);

 float u=abs(fract(a*2.546479)-.5)*4.32;

 body=min(body,max(abs(r-10.91)-.42,max(u-.24,y-2.94)));

 body=min(body,max(abs(r-8.4)-.29,max(u-.31,abs(y-4.)-.64)));

 if(p.z>19.5||abs(p.x)>83.||p.z< -100.){body=100.;chimney=100.;}

 vec2 b=vec2(abs(q.x)-16.4,q.y);

 float h=kh(floor((p.xz+vec2(0.,1.95))/vec2(42.,3.9)));

 float pile=max(abs(b.x)-2.42,max(abs(mod(b.y+1.95,3.9)-1.95)-1.21,y-.4-2.35*h));

 pile=max(pile,abs(q.y)-15.);

 return min(min(chimney,body),min(d,pile));

}

vec3 normK(vec3 p,float e){

 vec2 a=vec2(e,-e);

 return normalize(a.xyy*field(p+a.xyy)+a.yyx*field(p+a.yyx)+a.yxy*field(p+a.yxy)+a.xxx*field(p+a.xxx));

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 // A wave of ignition travels from west to east, followed by rising smoke.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(4.+10.*beat,17.-5.*beat,44.-6.*beat):
 shotIndex==1?vec3(-13.+11.*beat,8.-3.*beat,27.-5.*beat):
 shotIndex==2?vec3(-3.+9.*beat,3.4+.9*beat,19.+beat):
 vec3(7.+13.*beat,8.+20.*beat,26.+21.*beat);
 vec3 subject=shotIndex==2?vec3(1.,2.7,10.):shotIndex==1?vec3(0.,4.,6.):vec3(4.,5.,-2.);
 vec3 f=normalize(subject-ro),s=normalize(cross(f,vec3(0,1,0)));
 vec3 rd=normalize(f*1.36+s*uv.x+cross(s,f)*uv.y);

 vec3 L=normalize(vec3(.34,.153,-1.));

 float sun=max(0.,dot(rd,L));

 vec3 haze=mix(vec3(.49,.38,.33),vec3(1.45,.72,.31),pow(sun,9.));

 vec3 col=haze*(1.17-.65*smoothstep(.01,.24,rd.y)) + vec3(1.,.71,.38)*(pow(sun,130.)+8.*smoothstep(.99989,.99996,sun));

 for(int j=0;j<3;j++){

 float h=.16-.044*float(j)+.022*(kf(vec2(rd.x*78.,float(j)*2.))-.5)+.17*(kf(vec2(rd.x*6.,float(j)*23.))-.52);

 col=mix(col,haze*(1.14-.087*float(j)),1.-smoothstep(h,h+.002,rd.y));

 }

 float t=1.,px=.001;bool hit=false;

 for(int i=0;i<174;i++){

 vec3 p=ro+t*rd;float d=field(p);

 px=t/iResolution.y*.72;

 if(d<px*.49){hit=true;break;}

 t+=min(d*.88,6.);if(t>163.)break;

 }

 if(hit){

 vec3 p=ro+t*rd;vec2 q=yard(p.xz);float r=length(q),y=p.y-rise(p.xz-q);

 vec3 n=normK(p,max(.018,px)),N=n;

 float ao=clamp(.24+.42*field(p+.38*n)/.38+.34*field(p+n*1.65)/1.65,.12,1.);

 float sh=1.,u=.09+px;

 for(int i=0;i<42;i++){

 float d=field(p+n*(px+.05)+L*u);

 sh=min(sh,16.*d/u);u+=clamp(d,.08,3.);if(sh<.02||u>42.)break;

 }

 vec3 rock=weatherRock(N,p,.095,px,1.7);

 float grain=grains(p.xz*.43,px*.43).r;

 vec3 al=mix(vec3(.17,.061,.032),vec3(.46,.244,.124),kf(p.xz*.34));

 float emit=0.,spill=0.;

 bool ground=p.y-rise(p.xz)<.46&&n.y>.47;

 if(ground){

 float track=abs(r-12.67);

 float marks=1.-smoothstep(.035,.11,abs(track-.49));

 al*=1.-.36*(1.-smoothstep(.63,.82,track));

 al*=1.-.38*step(.54,fract(atan(q.x,q.y)*122.))*step(track,.76);

 al=mix(al,vec3(.068,.052,.042)+.54*pow(max(dot(reflect(rd,N),L),0.),12.),marks);

 }else{

 vec2 st=abs(n.y)>.65?p.xz:vec2(abs(n.x)>abs(n.z)?p.z:p.x,p.y);

 if(r<11.45&&abs(n.y)<.65)st.x=atan(q.x,q.y)*(r<3.?1.3:10.95);

 st*=vec2(2.8,6.4);st.x+=.5*mod(floor(st.y),2.);

 vec2 edge=abs(fract(st)-.5);

 float bond=smoothstep(.39,.5,max(edge.x,edge.y));

 al=mix(vec3(.127,.036,.017),vec3(.54,.187,.068),kh(floor(st)));

 al*=1.-.42*bond;

 al*=.46+.87*kf(p.xy*.58+p.z*.17);

 if(r<3.)al*=1.-.72*smoothstep(7.,17.,y);

 if(r<11.5&&r>5.)al*=mix(.37,1.,smoothstep(.1,2.1,port(q,y)));

 }

 if(p.z<19.5&&r>9.4&&r<14.){

 float h=kh(floor(atan(q.x,q.y)*2.546479+.5)*vec2(5.,2.)+floor(p.xz-q+.1));

 float fire=smoothstep(.18,.45,h)*(.65+.6*kn(vec2(p.x*3.,y*2.-iTime*3.)));

 float ignition=filmTime-14.-.49*p.x+.08*p.z;
 fire=(fire+.21)*(.12+1.43*smoothstep(0.,.9,ignition)+2.3*exp(-abs(ignition-1.)*1.7));
 emit=fire*step(r,10.3)*(1.-smoothstep(-.1,.06,port(q,y)));

 spill=fire*exp(-1.8*max(0.,port(q,y))-1.05*abs(r-10.4));

 }

 al*=clamp(.18+1.26*rock.r+.36*grain,.25,1.5);

 col=al*(vec3(.37,.39,.48)*ao*(.71+.31*N.y)+vec3(3.65,1.99,.85)*max(0.,dot(N,L))*max(0.,sh));

 col+=vec3(1.,.17,.012)*(emit*6.+spill*1.47);

 col=mix(col,haze,1.-exp(-.004*max(0.,t-18.)-.000038*t*t));

 col=scatterAir(col,ro,rd,t,L,vec3(.343,.267,.227),vec3(.55,.247,.072),vec4(3.,7.,.007,14.));

 if(iDebug==1)col=N*.5+.5;

 if(iDebug==2)col=vec3(ao);

 }

 for(int j=0;j<3;j++){

 float z=-39.*float(2-j);

 float d=(z-ro.z)/min(-.01,rd.z);if(d>t+1.)continue;

 vec3 p=ro+rd*d;vec2 q=yard(p.xz);

 vec2 c=floor(p.xz-q+.5);

 float h=p.y-rise(c)-13.-8.*kh(c+.1);

 float w=1.12+.32*max(0.,h);

 float a=kf(vec2(p.x,h-iTime*.85)*.47);

 float b=(q.x+h*.96+(a-.5)*w*3.)/w;

 float smoke=exp(-b*b-max(0.,h)*.065)*smoothstep(-.32,.4,h)*smoothstep(.14,.72,a);

 col=mix(col,mix(vec3(.094,.071,.064),haze,.29+.51*a),clamp(smoke*(.39+.76*smoothstep(14.,20.,filmTime-.23*p.x-h*.49)),0.,1.));

 }

 col*=1.-.23*dot(uv,uv);

 col=pow(1.-exp(-1.39*max(col,vec3(0.))),vec3(.49));

 color=vec4(col+.022*(siteHash(fragCoord)-.5),1.);

}



