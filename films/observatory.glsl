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



float onoi(vec2 p){

 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);

 return mix(mix(siteHash(i),siteHash(i+vec2(1,0)),u.x),mix(siteHash(i+vec2(0,1)),siteHash(i+1.),u.x),u.y);

}

float ofbm(vec2 p){

 float f=0.,a=.5;

 for(int i=0;i<6;i++){f+=a*onoi(p);p=mat2(1.7,1.16,-1.16,1.7)*p+7.;a*=.52;}

 return f;

}

const vec4 ob[3]=vec4[3](vec4(25,0,0,16),vec4(-21,-3,28,11),vec4(-55,-6,44,7.8));

vec3 localObs(vec3 p,int i){

 vec3 q=(p-ob[i].xyz)/ob[i].w;

 float a=i==0?.57:i==1?-.36:.22;

 if(i==0&&q.y>.8)a-=1.02*smoothstep(6.,17.,filmTime);
 q.xz=mat2(cos(a),sin(a),-sin(a),cos(a))*q.xz;

 if(i==1) q.y-=.22;

 return q;

}

float roadDist(vec2 p){

 float d=p.y+.58*p.x-14.;

 return abs(p.x+9.+26.*sin((d+14.)*.156))/length(vec2(1.,4.*cos((d+14.)*.156)));

}

float mountain(vec2 p){

 float d=p.y+.58*p.x-14.;

 float r=roadDist(p);

 float s=smoothstep(2.,6.,r);

 vec2 uv=p+iSeed*.31;

 float h=min(0.,(p.x-12.)*.09)-max(0.,abs(d)-15.)*.47;

 h+=s*((onoi(uv*.067)-.5)*6.+(onoi(uv*.31)-.5)*1.7+(onoi(uv*1.45)-.5)*.5+(onoi(uv*5.)-.5)*.175);

 h-=max(0.,abs(p.x)-63.)*.65;

 for(int i=0;i<3;i++){

  float l=length(p-ob[i].xz)/ob[i].w;

  h=mix(ob[i].y,h,smoothstep(1.21,1.95,l));

 }

 return h;

}

float boxO(vec3 p,vec3 b){vec3 d=abs(p)-b;return max(d.x,max(d.y,d.z));}

vec2 modelObs(vec3 p){

 vec2 hit=vec2(1000.,0.);

 for(int i=0;i<3;i++){

  vec3 q=localObs(p,i);

  float l=length(q.xz);

  float h=q.y-.8;

  float d=max(l-.928,abs(q.y-.19)-.61);

  d=min(d,max(l-1.015,abs(h+.045)-.055));

  d=min(d,max(l-.984,abs(h+.16)-.023));

  float sp=length(vec3(q.x,h,q.z));

  float dome=max(sp-1.,-h);

  if(i!=1)dome=max(dome,min(.162-abs(q.x),min(-q.z+.24,h-.135)));

  dome=min(dome,max(sp-.89,-h));

  dome=min(dome,max(max(abs(abs(q.x)-.205)-.037,sp-1.047),max(-h,-q.z-1.)));

  if(i==2){

   d=boxO(q-vec3(0,.31,0),vec3(.84,.47,.85));

   d=min(d,boxO(q-vec3(0,.83,0),vec3(.97,.063,.95)));

   d=min(d,boxO(vec3(abs(q.x)-.55,h-.33,q.z),vec3(.37,.318,.91)));

   d=min(d,max(sp-.62,-h));

  }else d=min(d,dome);

  if(i==1){

   d=min(d,max(l-1.12,abs(q.y+.069)-.136));

   d=min(d,max(l-1.06,abs(h+.274)-.046));

   d=min(d,boxO(q-vec3(.82,.09,-.54),vec3(.24,.44,.32)));

  }

  if(i==0){

   // Instrument baffle with raised aperture lip

   vec2 axial=mat2(.8,.6,-.6,.8)*vec2(h,-q.z);

   float bore=length(vec2(q.x,axial.x));

   d=min(d,max(bore-.135,abs(axial.y-.886)-.193));

   d=min(d,max(abs(bore-.132)-.018,abs(axial.y-1.091)-.039));

   // Annular access deck, two rails and radial supports

   d=min(d,max(l-1.082,abs(h+.199)-.016));

   float an=atan(q.z,q.x)*7.63944;

   float post=.131*abs(fract(an)-.5);

   d=min(d,max(abs(l-1.068)-.005,min(max(post-.005,abs(h+.136)-.056),abs(abs(h+.123)-.021)-.004)));

   d=min(d,max(max(l-.982,abs(q.y-.284)-.302),.393*abs(fract(an/3.)-.5)-.022));

   d=min(d,boxO(q-vec3(.091,.189,-.952),vec3(.119,.203,.066)));

   d=min(d,boxO(q-vec3(.091,.398,-.975),vec3(.134,.012,.079)));

   d=min(d,boxO(q-vec3(-1.282,.416,-.72),vec3(.006,.325,.006)));

   d=min(d,boxO(q-vec3(-1.282,.63,-.72),vec3(.06,.005,.007)));

   d=min(d,boxO(q-vec3(-1.031,.39,-.71),vec3(.009,.125,.009)));

   d=min(d,boxO(q-vec3(-.85,.314,-.878),vec3(.588,.005,.005)));

  }

  if(i!=1){

  d=min(d,boxO(q-vec3(-.94,.068,-.64),vec3(.525,.204,.26)));

  d=min(d,boxO(q-vec3(-1.18,.29,-.62),vec3(.138,.046,.163)));

  d=min(d,boxO(q-vec3(-.94,.275,-.64),vec3(.54,.014,.27)));

  }

  d*=ob[i].w;

  if(d<hit.x)hit=vec2(d,float(i+1));

 }

 return hit;

}

vec2 obsMap(vec3 p){

 vec2 m=modelObs(p);

 float y=p.y-mountain(p.xz);

 float d=y*.56;

 float s=p.z+.58*p.x-14.;

 if(s< -17.&&s> -49.&&y<2.){

  float b=abs(roadDist(p.xz)-1.79);

  float guard=max(b-.056,min(abs(y-.68)-.062,max(abs(y-.33)-.37,abs(mod(s,1.55)-.775)-.059)));

  if(guard*.48<min(m.x,d)) return vec2(guard*.48,4.);

 }

 return d<m.x?vec2(d,0.):m;

}

vec3 obsSky(vec3 v){

 float y=max(v.y,0.);

 float w=exp(-3.*abs(v.x+.57));

 vec3 c=vec3(.038,.055,.128)+vec3(.24,.245,.36)*exp(-y*9.);

 c+=vec3(.7,.265,.074)*exp(-y*31.)*(.6+.55*w)+vec3(.21,.071,.033)*w*exp(-y*7.);

 vec2 uv=v.xy/v.z;

 vec2 m=uv*vec2(1.,1.)+iSeed;

 float flight=filmTime-16.7;
 vec2 track=normalize(vec2(1.,-.43));
 vec2 offset=uv-vec2(-.39,.39)-track*.27*flight;
 float along=dot(offset,track);
 float dist=length(offset-track*clamp(along,-.25,0.));
 c+=vec3(.71,.91,1.)*smoothstep(0.,.32,flight)*(1.-smoothstep(1.69,2.3,flight))
    *exp(-abs(along)*13.)*(4.*exp(-430.*dist)+.48*exp(-64.*dist));
 float band=uv.y-.235-.42*uv.x;

 float dust=ofbm(m*27.);

 float neb=ofbm(m*8.+dust);

 c+=vec3(.17,.155,.185)*smoothstep(.05,.21,y)*exp(-abs(band)*15.)*max(0.,neb*1.65-dust*.72);

 for(int i=0;i<3;i++){

  vec2 u=uv*(i==0?95.:i==1?205.:427.)+iSeed;

  float b=siteHash(floor(u));

  vec2 a=fract(u)-.5;

  c+=vec3(.84,.89,1.)*smoothstep(.04,.21,y)*pow(b,68.)*exp(-dot(a,a)*(75.-float(i)*27.))*(.54-.2*float(i));

 }

 if(v.y<0.){

  vec2 p=v.xz/max(.008,-v.y)*.31;

  vec2 base=vec2(iSeed)+.003*iTime;

  float alt=.32;

  for(int k=0;k<10;k++){

   float bank=ofbm(base+p*(1.-alt));

   alt-=max(0.,alt-.38*bank)*.44;

  }

  p=base+p*(1.-alt);

  float f=ofbm(p);

  float g=ofbm(p+vec2(-.074,.025));

  float occ=ofbm(p+vec2(-.24,.095));

  float rim=smoothstep(.39,.75,f)*smoothstep(-.08,.15,f-g)*smoothstep(-.13,.17,f-occ);

  vec3 cloud=mix(vec3(.097,.113,.205),vec3(.49,.38,.485),smoothstep(.18,.92,f));

  cloud+=vec3(.47,.219,.12)*rim;

  c=mix(c,cloud,smoothstep(.001,.071,-v.y));

 }

 return c;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 float a=sin((iTime-4.)*.09);

 // The main dome slews to the east. A bolide cuts across the new field of view.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(-10.+14.*beat,18.-4.*beat,-112.+18.*beat):
 shotIndex==1?vec3(-3.+19.*beat,7.+5.*beat,-53.+6.*beat):
 shotIndex==2?vec3(22.+9.*beat,15.,-70.+5.*beat):
 vec3(18.-20.*beat,21.+7.*beat,-82.-41.*beat);
 vec3 aim=shotIndex==1?vec3(25.,16.,0.):shotIndex==2?vec3(15.,24.+7.*beat,0.):vec3(0.,10.,0.);
 vec3 look=normalize(aim-ro),side=normalize(cross(vec3(0,1,0),look));
 vec3 rd=normalize(look*1.21+side*uv.x+cross(look,side)*uv.y);
 vec3 sky=obsSky(rd),c=sky;

 float t=1.,id=-1.;

 for(int i=0;i<165;i++){

  vec3 p=ro+t*rd;

  if(t>235.||p.y>34.)break;

  vec2 d=obsMap(p);

  if(d.x<.00015*t){id=d.y;break;}

  t+=d.x*.875;

 }

 if(id>=0.){

  vec3 p=ro+t*rd;

  vec2 e=vec2(t*.00022,0.);

  vec3 n=normalize(vec3(obsMap(p+e.xyy).x-obsMap(p-e.xyy).x,obsMap(p+e.yxy).x-obsMap(p-e.yxy).x,obsMap(p+e.yyx).x-obsMap(p-e.yyx).x)+1.e-7);

  vec3 sun=normalize(vec3(-.96,.17,.26));

  float ao=1.,sh=1.;

  for(int j=1;j<=4;j++){

   float h=.22*float(j*j);

   ao-=.155*clamp(1.-1.45*obsMap(p+n*h).x/h,0.,1.);

   sh=min(sh,smoothstep(.01,.36,modelObs(p+sun*h*4.+n*.06).x/h));

  }

  float light=max(0.,dot(n,sun))*sh;

  vec3 warm=vec3(1.,.49,.17);

  if(id==4.){

   c=vec3(.25,.234,.259)*(.72+.48*n.y)+warm*light*.4;

  }else if(id==0.){

   float r=roadDist(p.xz);

   vec3 m=weatherRock(n,p,.048,t/iResolution.y,.98);

   vec3 rock=mix(vec3(.128,.086,.101),vec3(.39,.178,.134),m.r);

   rock*=.49+.8*m.b+.32*onoi(p.xz*.38);

   c=mix(vec3(.14,.13,.155)*(.78+.5*m.r),rock,smoothstep(1.53,1.94,r));

   c*=ao*(vec3(.61,.68,.86)*(.5+.5*n.y)+light*vec3(1.3,.72,.47));

   float d=p.z+.58*p.x-14.;

   if(d< -12.)c+=warm*1.6*exp(-2.*abs(r-1.83)-3.*abs(mod(d,5.)-2.5));

   c*=1.-.35*exp(-5.*abs(r-1.78));

  }else{

   int i=int(id)-1;

   vec3 q=localObs(p,i);

   float h=q.y-.8,l=length(q.xz);

   float ang=atan(q.z,q.x)*5.09296;

   float sp=length(vec3(q.x,h,q.z));

   float f=.9;

   vec3 emit=vec3(0.);

   if(h>0.){

    vec2 u=vec2(ang,asin(clamp(h/sp,0.,1.))*6.);

    f*=.78+.22*siteHash(floor(u));

    f*=.73+.27*smoothstep(.0,.047,min(abs(fract(u.x+.5)-.5),abs(fract(u.y+.5)-.5)));

    if(sp<.952)f=.063;

    if(i==0&&abs(q.x)<.159&&q.z<-.33&&h>.138){

     vec2 axis=mat2(.8,.6,-.6,.8)*vec2(h,-q.z);

     f=axis.y>1.084?.47:axis.y>1.065?.018:sp>.925?.29:.056;

    }

    if(i==1&&abs(q.x)<.16)f*=.56;

    if(i==2)f=.63+.086*cos(q.x*110.);

    if(abs(q.x)<.25&&abs(q.x)>.16)f*=.8;

   }else if(q.x<-.41&&q.z<-.37&&h<-.46&&l>.92){

    f=.49;

    float win=abs(fract(q.x*19.+q.z*17.)-.5);

    if(abs(q.y-.157)<.042&&win<.324){

     f=.052;

     emit=warm*pow(siteHash(floor(q.xz*vec2(19.,17.))),2.)*2.6;

    }

    if(q.y>.259)f=.22;

   }else{

    f=.69+.077*cos(ang*12.566);

    if(l>.94||q.y<.08)f=.226;

    if(abs(h+.115)<.024||abs(h+.24)<.018)f=.084;

    if(i==0&&q.z<-.973&&abs(q.x-.091)<.127&&q.y<.385){

     f=.282+.072*cos(q.y*248.);

     if(abs(q.x-.091)>.098)f=.64;

    }

    if(i==1)f*=.69;

    if(abs(q.y-.458)<.039&&fract(ang*1.5)<.65&&l<.939){

     f=.078;

     emit=warm*1.45*smoothstep(.76,.96,siteHash(vec2(floor(ang*1.5),id)));

    }

   }

   c=f*ao*(vec3(.365,.438,.589)*(.77+.46*n.y)+light*vec3(.86,.414,.18)+.11*pow(1.-abs(dot(n,rd)),3.))+emit;

  }

  for(int i=0;i<3;i++){

   vec3 q=localObs(p,i);

   float g=length(q-vec3(-1.34,.21,-.949));

   c+=warm*.034/(.017+g*g*3.);

  }

  c=mix(c,vec3(.59,.432,.523),smoothstep(66.,222.,t)*.38);

 c=scatterAir(c,ro,rd,t,sun,vec3(.205,.204,.311),vec3(.642,.236,.144),vec4(3.,7.,.003,30.));

 }

 c*=1.-.151*dot(uv,uv);

 color=vec4(c+(siteHash(fragCoord)-.5)*.014,1.);

}

