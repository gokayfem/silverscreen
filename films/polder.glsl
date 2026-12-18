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



float pn(vec2 p){

 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);

 return mix(mix(siteHash(a),siteHash(a+vec2(1,0)),b.x),mix(siteHash(a+vec2(0,1)),siteHash(a+1.),b.x),b.y);

}

float pf(vec2 p){

 float f=0.,w=.52;

 for(int i=0;i<7;i++){f+=w*pn(p);p=mat2(1.61,1.32,-1.32,1.61)*p+3.;w*=.49;}

 return f;

}

vec3 lightP=normalize(vec3(.205,.159,1));

vec3 clouds(vec3 d){

 float s=length(d-lightP);

 vec2 p=d.xz/(max(.0,d.y)+.09)*1.33+vec2(iTime*.014,iSeed);

 float a=pf(p),b=pf(p*2.1+2.*a);

 float f=smoothstep(.28,.68,.67*a+.33*b+.105-.19*exp(-s*s*8.));

 vec3 c=mix(vec3(.53,.659,.737),vec3(.125,.17,.222),f);

 c+=vec3(1,.80,.54)*(.45*(1.-f)*exp(-3.*s)+.23*exp(-9.*s)+.64*exp(-35.*s));

 return mix(vec3(.934,.838,.679),c,smoothstep(-.045,.125,d.y));

}

float bankP(vec2 p){return abs(p.x-.11*p.y-2.35*sin(p.y*.125)+1.)-6.85+.82*pn(p*.59)+.29*pn(p*2.8);}

vec3 fogP(vec3 c,float t,vec3 o,vec3 d){return scatterAir(mix(c,vec3(.849,.805,.688),1.-exp(-.000033*t*t-.0013*t)),o,d,t,vec3(.34,.136,1.),vec3(.50,.57,.62),vec3(.49,.325,.147),vec4(.63,3.93,.0081,12.));}

void millP(vec3 o,vec3 d,vec3 base,float ang,inout float t,inout vec3 c){

 vec3 r=o-base;

 float h=-r.z/d.z;

 vec3 q=r+d*h;

 if(h<0.||h>t+8.||abs(q.x)>15.||q.y>29.||q.y< -2.)return;

 float l=h-7.;

 for(int i=0;i<45;i++){

  vec3 p=r+d*l;

  float y=p.y;

  float a=atan(p.x,-p.z)+.244;

  float side=cos(mod(a+.3927,.7854)-.3927);

  float radius=length(p.xz)*side;

  float dist=max(radius-4.65+.158*y,max(-y,y-13.2));

  dist=min(dist,max(radius-4.94,max(-y,y-2.4)));

  dist=min(dist,max(radius-3.12,max(13.12-y,y-13.49)));

  dist=min(dist,max(length(p.xz)-3.25+.29*pow(max(0.,y-14.),2.),13.47-y));

  dist=min(dist,max(length(p.xy-vec2(0,14.55))-.42,abs(p.z+4.)-2.65));

    float u=mod(a+.3927,.7854)-.3927;

  float around=radius*tan(u);

  float post=abs(mod(around+.58,1.16)-.58);

  float deck=max(radius-5.70,abs(y-3.22)-.14);

  float fence=max(max(abs(radius-5.59)-.058,abs(y-3.86)-.59),

               min(post-.053,abs(mod(y-3.245,.46)-.23)-.05));

  float brace=max(max(abs(radius-3.58-.663*y)-.13,abs(y-2.1)-1.),

              abs(mod(around+.57,1.14)-.57)-.074);

  float beams=min(deck,min(fence,brace));

  dist=min(dist,beams);

  if(l>t||l>h+6.)break;

  if(dist<.018){

   t=l;

   vec2 uv=vec2(a*3.8,y);

   float n=pf(uv*vec2(3.,.47));

   vec3 m=vec3(.286,.207,.123)*(.30+n)*(.58+grains(uv*vec2(.47,.12),.008).r);

   if(y<2.41){

    vec2 brick=uv*vec2(3.,7.);

    brick.x+=.5*floor(mod(brick.y,2.));

    m=vec3(.39,.229,.149)*(.58+siteHash(floor(brick))*.37+.17*step(.89,max(fract(brick.x),fract(brick.y))));

    if(abs(a)<.156&&y<2.18)m=vec3(.055,.07,.057);

   }

   if(y>13.1)m=vec3(.075,.093,.099)*(.52+n)+.042*step(.9,fract(y*5.));

   else if(y>2.4){

        m*=1.-.66*smoothstep(.35,.39,abs(u));

    m*=.57+.43*smoothstep(.02,.24,fract(y*4.+n*.25));

    m+=.054*step(.92,fract(y*4.+n*.25));

    if(abs(u)>.373||abs(y-12.61)<.116||abs(y-7.81)<.09)m=vec3(.062,.058,.044)+.04*n;

    if(cos(a-u)>.43&&abs(u)<.102&&abs(mod(y,4.)-1.42)<.61)

      m=abs(u)>.083||abs(mod(y,4.)-1.42)>.51||abs(u)<.008?vec3(.47,.419,.32):vec3(.063,.076,.078);

   }

      float sun=smoothstep(-.06,.72,sin(a-u-.79));

   float ambient=(.37+.63*smoothstep(3.3,5.,y))*(.33+.67*smoothstep(.05,.87,13.2-y));

   if(y>13.09)ambient=.87;

   if(beams<.019){

    m=vec3(.132,.096,.063)*(.68+.51*n);

    if(y>4.23||y>3.2&&y<3.27)m=vec3(.63,.53,.396);

    ambient=.68+.23*sin(around*4.);

    sun+=.57*step(.01,y-4.38);

   }

   m*=ambient;

   c=fogP(m*(vec3(.61,.687,.755)+sun*vec3(1.8,1.43,.92))*(.46+.54*smoothstep(0.,1.,y)),l,o,d);

   break;

  }

  l+=dist*.84;

 }

 vec3 axis=normalize(vec3(.23,.095,-1.));

 vec3 x=normalize(cross(axis,vec3(0,1,0)));

 float j=dot(vec3(0,14.55,-6.42)-r,axis)/dot(d,axis);

 if(j>t)return;

 vec3 v=r+d*j-vec3(0,14.55,-6.42);

 vec2 p=vec2(dot(v,x),dot(v,cross(x,axis)));

 float rot=ang+.105*filmTime+3.8*smoothstep(7.,25.,filmTime);

 p=mat2(cos(rot),sin(rot),-sin(rot),cos(rot))*p;

 if(abs(p.y)>abs(p.x))p=vec2(p.y,-p.x);

 if(p.x<0.)p=-p;

 float w=p.y+.032*p.x;

 bool beam=abs(p.y)<.195-.007*p.x;

 bool rung=abs(fract(p.x*2.22)-.5)<.079;

 bool rail=abs(fract(w*2.38)-.5)<.062;

 bool cloth=w>.18&&w<1.47&&p.x>3.75+sin(ang)*1.8;

 if(p.x<12.35&&(beam||(p.x>1.75&&w>-.31&&w<1.65&&(rung||rail||cloth))||length(p)<.61)){

  t=j;

  vec3 m=vec3(.079,.061,.043)+.059*pn(p*14.);

  if(cloth&&!beam)m=vec3(.685,.593,.434)*(.63+.27*pf(p*2.)+.082*sin(w*15.+p.x*.57)+.15*step(.93,fract(p.x*.74))-(rung||rail?.105:0.));

  if(beam&&p.y>.094)m+=.153;if(length(p)<.62)m=vec3(.36,.14,.062)*(.38+p.y);

  c=fogP(m,j,o,d);

 }

}

vec3 landP(vec3 o,vec3 d,bool mirror){

 vec3 c=clouds(d);

 float t=900.;

 if(d.y<-.0001&&!mirror){

  t=-o.y/d.y;

  float lo=(1.35-o.y)/d.y,hi=t;

  for(int k=0;k<9;k++){

   float j=(lo+hi)*.5;

   vec3 p=o+d*j;

   if(p.y<1.35*smoothstep(-.2,3.,bankP(p.xz)))hi=j;else lo=j;

  }

  vec3 p=o+d*hi;

  float b=bankP(p.xz);

  if(b>-.19){

   t=hi;

   float a=pf(p.xz*vec2(.4,1.3)),g=grains(p.xz*.27,t/iResolution.x*.46).r;

   c=mix(vec3(.125,.147,.083),vec3(.69,.587,.229),smoothstep(.27,.89,a*.74+g*.45));

   c*=.46+.54*smoothstep(.18,2.2,b);

   c*=.5+.5*smoothstep(3.,6.,length((p.xz-vec2(-18.,42.))*vec2(1.,.67)));

      float shade=pn(p.xz*.107)+.18*pn(p.xz*.413);

   c*=mix(vec3(.216,.26,.339),vec3(.95,.83,.62),smoothstep(.44,.74,shade));

   c*=.42+.58*smoothstep(1.,4.,abs(mod(p.z-40.,17.)-8.5)+2.*pn(p.xz*.34));

   c=fogP(c,t,o,d);

  }else t=900.;

 }

 for(int k=0;k<12;k++){

  float z=226.-float(k)*17.;

  float j=(z-o.z)/d.z;

  if(j>=t||j<0.)continue;

  vec3 p=o+d*j;

  float id=floor(p.x/9.);

  float r=siteHash(vec2(id,z+iSeed));

  float x=mod(p.x,9.)-4.5;

  float y=p.y-1.12;

  if(bankP(p.xz)<1.||y>14.)continue;

  if(y<.16*pn(p.xz*3.)){

   c=fogP(vec3(.24,.248,.116),j,o,d);t=j;

  }else if(k<8&&r<.046&&y<4.87-.84*abs(min(0.,x+1.62))-.81*max(0.,x-2.)&&abs(x)<3.94){

      vec3 hut=y>2.76+.075*x?vec3(.197,.089,.048):vec3(.39,.362,.298);

   hut*=.46+.54*pn(p.xy*5.);

   if(abs(fract(x*.67)-.5)<.14&&y<2.&&y>.31)hut*=.23;

   c=fogP(hut,j,o,d);t=j;

  }else if(r>.28&&k<9||k==0||k>=9&&abs(p.x)>21.&&r>.25){

   float size=2.2+7.1*fract(r*17.);

   vec4 a=stand(deciduous,vec2(x/size+.5,y/size),floor(fract(43.*r)*8.),j/iResolution.x/size);

   if(a.a>.38){c=fogP(a.rgb*vec3(.56,.48,.31)*(.32+.68*smoothstep(.2,5.,y))+.018,j,o,d);t=j;}

  }

 }

 millP(o,d,vec3(42,1,163),1.7,t,c);

 millP(o,d,vec3(49,1,101),-.12,t,c);

 millP(o,d,vec3(-17,1,49),.26,t,c);

 if(d.y<0.&&!mirror&&t>=-o.y/d.y)return vec3(-1.);

 return c;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;

 // From the reeds up to the sails as the wind catches, then follow the canal.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 o=shotIndex==0?vec3(-3.+3.*beat,5.2-1.9*beat,-6.+8.*beat):
 shotIndex==1?vec3(-5.-4.*beat,4.+3.*beat,3.+10.*beat):
 shotIndex==2?vec3(-11.+5.*beat,8.+7.*beat,16.+4.*beat):
 vec3(-2.+5.*beat,3.2+5.*beat,-3.+8.*beat);
 vec3 aim=shotIndex==1?vec3(-16.,11.+4.*beat,49.):shotIndex==2?vec3(-17.,15.,49.):vec3(0.,10.,56.);
 vec3 look=normalize(aim-o),side=normalize(cross(vec3(0,1,0),look));
 vec3 d=normalize(look*1.23+uv.x*side+uv.y*cross(look,side));
 vec3 c=landP(o,d,false);

 if(c.r<0.){

  float t=-o.y/d.y;

  vec3 p=o+d*t;

  float v;

  vec3 n=seaNormal(p.xz*2.,2.*t/iResolution.x,v);

  vec3 rd=reflect(d,normalize(mix(vec3(0,1,0),n,.095)));

  rd.y=max(.002,rd.y);

  c=mix(vec3(.062,.106,.102),landP(p,rd,true),.43+.51*pow(1.+d.y,4.));

  c*=.68+.32*smoothstep(.0,1.8,-bankP(p.xz));

 }

 for(int k=0;k<29;k++){

  float z=6.+float(k)*.83;if(z<=o.z)continue;

  vec3 p=o+d*((z-o.z)/d.z);

  if(p.y<0.||p.y>4.75)continue;

  float b=bankP(p.xz);

  if(b<-.82||b>2.7)continue;

  float y=p.y-1.35*smoothstep(-.2,3.,b);

  float a=p.x*23.+y*y*(1.1+(1.28+1.4*smoothstep(7.,14.,filmTime))*sin(iTime*2.+z*42.)+2.*sin(z))+z;

  float r=siteHash(vec2(floor(a),z));

  float h=(.25+1.27*r)*(.15+pn(p.xz*.72));

  float w=abs(fract(a)-.5);

  if(y>0.&&y<h&&w<.129+.142*step(.85*h,y)){

   c=mix(vec3(.06,.064,.035),vec3(.50,.359,.147),r*sqrt(y/h))*(.57+.43*pn(p.xz*3.));break;

  }

 }

 c=clamp((c-.21)*1.08+.206,0.,1.); c+=.018*(siteHash(fragCoord)-.5);

 color=vec4(c*(1.-.055*dot(uv,uv)),1.);

}



