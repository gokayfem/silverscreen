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



const vec3 sun=vec3(-.129,.165,.9778);

float hashK(vec2 p){return siteHash(p+mod(iSeed,37.));}

float noiseK(vec2 p){

 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);

 return mix(mix(hashK(i),hashK(i+vec2(1,0)),u.x),mix(hashK(i+vec2(0,1)),hashK(i+1.),u.x),u.y);

}

float cloudsK(vec2 a){

 mat2 m=mat2(1.7,1.23,-1.23,1.7);

 float v=0.,b=.53;

 for(int j=0;j<6;j++){v+=b*noiseK(a);a=m*a;b*=.495;}

 return v;

}

vec3 skyK(vec3 r){

 float mu=max(dot(r,sun),0.);

 vec3 base=mix(vec3(.91,.811,.675),vec3(.129,.31,.454),smoothstep(.0,.42,r.y));

 vec2 q=vec2(r.x,r.y*2.4)/max(.6,r.z)*3.9+vec2(.008*iTime,1.);

 float f=cloudsK(q),edge=cloudsK(q+vec2(.01,.038));

 vec3 cl=mix(vec3(.71,.675,.61),vec3(.116,.178,.226),smoothstep(.39,.74,f));

 cl+=vec3(1.2,.84,.51)*max(0.,f-edge)*2.4;

 float a=smoothstep(.365,.535,f)*smoothstep(.0,.07,r.y);

 vec3 c=mix(base,cl,a);

 c+=vec3(1.,.693,.384)*(pow(mu,14.)*.21+pow(mu,156.)*.83+pow(mu,3900.)*4.)*(1.-.82*a);

 return c*.46;

}

vec2 jointK(vec2 p){

 vec2 s=vec2(1.,1.73205);

 vec2 a=mod(p,s)-s*.5,b=mod(p+s*.5,s)-s*.5;

 vec2 h=dot(a,a)<dot(b,b)?a:b;

 float id=hashK(floor((p-h)*4.+.13));

 h=abs(h);

 return vec2(.5-max(h.x,dot(h,vec2(.5,.866))),id);

}

float towerK(vec3 p){

 p-=vec3(7.5,6.,68.);

 float l=length(p.xz);

 float d=max(l-1.18+.068*p.y,abs(p.y-2.4)-3.4);

 d=min(d,max(l-1.01,abs(p.y-5.82)-.16));

 d=min(d,max(l-.61,abs(p.y-6.35)-.54));

 d=min(d,max(l-.86+max(0.,p.y-6.94)*1.4,abs(p.y-7.12)-.34));

 return min(d,max(l-.053,abs(p.y-7.6)-.67));

}

float fieldK(vec3 p){

 vec2 u=p.xz;

 float f=noiseK(u*.81+vec2(.14,.035)*p.y);

 float g=noiseK(u*2.55+p.y*.38);

 float chip=textureLod(geology,(u+vec2(.51,-.67)*p.y)*.22,2.).r-.47;

 float rag=.37*(f-.5)+.103*(g-.5)+chip*.119;

 vec2 h=jointK((u+vec2(.112,-.032)*p.y+.065*g)*1.46);

 float joint=.061-h.x*.44;

 float arch=max(abs(p.z-10.+p.x*.24)-3.03,6.58-length(vec2(p.x+.72+p.y*.33,(p.y+.19)*1.26)));

 arch+=rag*2.54+.43*(h.y-.5)+.69*(noiseK(vec2(p.z+p.x*.51,p.y)*.44)-.5);

 arch+=.08*(1.-smoothstep(.0,.055,h.x));

 float a=length((u-vec2(-9.,28.))*vec2(.91,1.));

 float b=length(u-vec2(-4.3,24.));

 float c=length(u-vec2(12.5,36.));

 float col=min(min(max(a-4.1+p.y*.203,p.y-9.8+a*.62),max(b-1.66+p.y*.21,p.y-4.6)),max(c-2.32+.24*p.y,p.y-4.7));

 col=max(col+rag*1.5+(h.y-.5)*1.7,joint-.065);

 float island=length((u-vec2(12.5,69.))*vec2(.79,1.));

 float land=max(island-12.+p.y*.81,p.y-7.34+.023*island*island)+rag*2.+(h.y-.5)*.78;

 float shelf=p.y+.235+.088*max(0.,p.z-7.)-.9*(noiseK(u*vec2(.44,.87))-.5)+rag-.17*h.y;

 shelf=max(shelf,joint-.12+p.y*.079);

 return min(min(min(arch,col),min(land,shelf)),towerK(p));

}

vec3 normK(vec3 p,float eps){

 vec2 e=vec2(eps,-eps);

 return normalize(e.xyy*fieldK(p+e.xyy)+e.yyx*fieldK(p+e.yyx)+e.yxy*fieldK(p+e.yxy)+e.xxx*fieldK(p+e.xxx));

}

float shadeK(vec3 p){

 float d=.065,v=1.;

 for(int i=0;i<30;i++){

 float h=fieldK(p+sun*d);v=min(v,8.*h/d);

 d+=clamp(h*.73,.05,3.2);if(v<.01||d>21.)break;

 }

 return clamp(v,0.,1.);

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 // Ride the surge under the arch and emerge as the rotating lantern sweeps past.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(-.9+beat,1.37,-2.+4.*beat):
 shotIndex==1?vec3(-1.7+.8*beat,.56+.17*sin(filmTime*2.),2.+4.*beat):
 shotIndex==2?vec3(-1.+beat,1.33,7.+5.*beat):
 vec3(.2+3.*beat,1.4+2.5*beat,12.+9.*beat);
 vec3 aim=shotIndex==1?vec3(-.5,.53,11.):shotIndex==2?vec3(7.5,11.,68.):vec3(1.,3.,30.);
 vec3 look=normalize(aim-ro),side=normalize(cross(vec3(0,1,0),look));
 vec3 r=normalize(look*1.31+side*uv.x+cross(look,side)*uv.y);
 float t=.61,lim=r.y<0.?min(110.,-ro.y/r.y):110.;

 bool hit=false;

 for(int i=0;i<156;i++){

 vec3 p=ro+r*t;

 float d=fieldK(p);

 if(d<.0011+t*.00043){hit=true;break;}

 t+=max(.004,d*.59);

 if(t>=lim)break;

 }

 vec3 sky=skyK(r);

 vec3 col=sky;

 if(hit||lim<110.){

 if(!hit)t=lim;

 vec3 p=ro+r*t;

 float pix=t*.75/iResolution.y;

 vec3 fog=mix(vec3(.29,.405,.469),vec3(.73,.527,.366),pow(max(0.,dot(r,sun)),21.));

 if(hit){

 vec3 n=normK(p,max(.003,pix*.55));

 float sh=shadeK(p+n*.047);

 float ao=clamp(.46*fieldK(p+n*.32)/.32+.54*fieldK(p+n*1.32)/1.32,.085,1.);

 vec3 g=weatherRock(n,p,.27,pix,.73);

 vec3 m=weatherRock(n,p,1.93,pix,.39);

 float wet=1.-smoothstep(.11,.77,p.y+.32*g.r);

 float shell=smoothstep(.5,.81,g.r*.48+m.r*.66)*wet;

 vec3 stone=mix(vec3(.043,.051,.059),vec3(.255,.216,.165),g.r*g.r*1.7)*(.34+m.r*1.2);

 stone=mix(stone,stone*vec3(.56,.664,.52),wet)+shell*vec3(.39,.347,.26);

 float occ=smoothstep(-.85,.8,n.y);

 vec3 amb=mix(vec3(.12,.174,.215),vec3(.49,.674,.846),occ)*ao;

 float v=pow(1.-max(0.,dot(n,-r)),4.);

 col=stone*(amb+vec3(3.58,2.18,1.04)*max(0.,dot(n,sun))*sh);

 col+=wet*(.022+.32*v)*amb*max(.05,reflect(r,n).y);

 col+=vec3(4.,3.,2.)*pow(max(0.,dot(reflect(r,n),sun)),88.)*sh*(.16+wet);

 if(towerK(p)<.052&&p.y>6.58){

 col=vec3(.43,.41,.348)*(.52+.42*n.x);

 if(p.y>11.52)col=vec3(.047,.032,.029);

 if(p.y>12.02&&p.y<12.78)col=vec3(3.,1.67,.53);

 }

 }else{

 float variance,v2;

 vec2 u=p.xz;

 vec3 swell=seaNormal(u*2.27,pix*2.27,variance);

 vec3 ripple=seaNormal(u*9.5+vec2(3.2,-6.7),pix*9.5,v2);

 float dist=max(0.,fieldK(p));

 float deep=smoothstep(.08,.74,dist);

 vec2 cap=grains(u*.87+vec2(.12,.06)*iTime,pix).rb-vec2(.47,.505);

 vec2 slope=swell.xz*(.39+.39*deep)+ripple.xz*.28+cap*.147;

 vec3 n=normalize(vec3(slope.x,1.,slope.y));

 vec3 refl=reflect(r,n);

 float sh=shadeK(p+vec3(0,.087,0));

 float facing=clamp(dot(-r,n),0.,1.);

 float f=.021+.76*pow(1.-facing,5.);

 float visible=smoothstep(-.022,.095,refl.y);

 float travel=.055;

 for(int i=0;i<32;i++){

   vec3 q=p+refl*travel;

   float h=fieldK(q);

   visible=min(visible,smoothstep(.0,.105,h/travel));

   travel+=max(.035,h*.76);

   if(visible<.005||travel>45.)break;

 }

 vec3 env=mix(vec3(.018,.032,.044),skyK(refl)*vec3(.51,.66,.79),visible);

 vec3 sea=mix(vec3(.018,.057,.048),vec3(.004,.045,.057),deep);

 sea*=.54+.58*sh+.24*swell.z;

 col=mix(sea,env,f);

 col+=vec3(3.,2.3,1.55)*sh*visible*pow(max(0.,dot(refl,sun)),1650.);

 vec2 w=u+vec2(.031,.091)*iTime+n.xz*.18;

 float eddy=cloudsK(w*3.9);

 vec3 bubbles=grains(w*.9,pix);

 float film=eddy*.68+bubbles.g*.37+bubbles.r*.37;

 float seam=(1.-smoothstep(.006,.146,dist+.09*(eddy-.5)));

 float breaker=exp(-1.8*abs(p.z-25.+filmTime*1.49+.32*p.x+1.3*eddy));
 float crest=smoothstep(.75,.857,film+seam*.295);

 crest*=max(seam,smoothstep(.09,.24,swell.z)*.57);

 crest=max(crest,breaker*smoothstep(.39,.81,film));
 col=mix(col,vec3(.26,.34,.37)+sh*vec3(.32,.235,.145),crest);

 col*=.53+.47*smoothstep(0.,.105,dist);

 }

 col=mix(col,fog,1.-exp(-t*.0046));

 col=scatterAir(col,ro,r,t,sun,vec3(.26,.38,.45),vec3(.234,.161,.081),vec4(.45,2.48,.0086,7.));

 }

 vec3 lamp=vec3(7.5,12.4,68.)-ro;
 float flare=length(cross(lamp,r));
 float sweep=pow(max(0.,cos((filmTime-17.)*.89)),38.);
 if(!hit||t>length(lamp)-2.)col+=vec3(1.,.62,.24)*sweep*(5.*exp(-2.1*flare)+.26*exp(-.25*flare));
 col*=1.13*(1.-.16*dot(uv,uv));

 col=col*(2.51*col+.03)/(col*(2.43*col+.59)+.14);

 color=vec4(pow(clamp(col,0.,1.),vec3(.4545)),1.);

}



