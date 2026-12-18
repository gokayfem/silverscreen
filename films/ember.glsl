uniform highp sampler2D geology,evergreen,deciduous;
uniform float divider;
bool revised(){return gl_FragCoord.x>=divider*iResolution.x;}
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

// Aeolian basin, lengths in tens of metres
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1099,.0931,.1031));
 q+=dot(q,q.yxz+33.81);
 return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float sat(float x){return clamp(x,0.,1.);}
float fb(vec2 p){
 float s=0.,a=.51;
 for(int i=0;i<6;i++){s+=a*n(p);p=mat2(1.72,1.21,-1.21,1.72)*p+7.13;a*=.51;}
 return s;
}
float dunes(vec2 p){
 vec2 q=vec2(.983*p.x-.184*p.y,.983*p.y+.184*p.x);
 float g=n(q*.21+9.);
 float phase=1.17*q.x+1.41+3.64*g+1.13*n(q*.46+4.)+.24*n(q*1.23);
 float crest=abs(sin(.5*phase));
 float h=1.-crest-.097*sin(phase);
 return .82*h*(.44+.89*n(p*.25+13.))+1.64*n(p*.152+41.)+.125*g+.047*n(p*1.37)-1.09;
}
float block(vec2 p,vec2 b){
 vec2 d=abs(p)-b;
 return min(max(d.x,d.y),0.)+length(max(d,0.));
}
float mesa(vec3 p){
 vec2 q=p.xz;
 float cap=8.52;
 float d=block(mat2(.81,.586,-.586,.81)*(q-vec2(10.33,30.4)),vec2(2.17,2.1));
 float spire=length(q-vec2(3.82,26.7))-.58;
 cap=mix(4.68,cap,smoothstep(-1.38,1.38,spire-d));d=min(spire,d);
 float x=block(q-vec2(-19.,32.),vec2(4.3,3.7));
 if(x<d){d=x;cap=4.92;}
 x=block(q-vec2(20.7,33.),vec2(4.8,5.3));
 cap=mix(4.33,cap,smoothstep(-1.4,1.4,x-d));d=min(d,x);
 x=block(q-vec2(-34.,54.),vec2(13.,9.));
 if(x<d){d=x;cap=8.03;}
 x=length(q-vec2(-1.5,45.))-1.1;
 if(x<d){d=x;cap=3.91;}
 x=block(q-vec2(22.,65.),vec2(6.,5.));
 if(x<d){d=x;cap=12.12;}
 float y=p.y, H=y/cap;
 if(d>6.7)return d-6.2;
 float f=fb(q*.58);
 // The beds tilt slightly across the basin. Joint erosion cuts through them.
 float strata=y+.032*q.x-.017*q.y+.082*f;
 float bed=n(vec2(strata*2.,14.))+.34*n(vec2(strata*7.,7.));
 float rib=fb(q*vec2(3.7,1.22)+.052*y);
 float joint=abs(n(q*vec2(1.48,.88)+.026*y)-.48);
 float talus=max(0.,.36*cap-y);
 d+=1.55*(f-.51)+.57*(rib-.55)+.25*bed+.058*y-.63;
 d+=.34*(1.-smoothstep(.0,.105,joint))*smoothstep(.22,.56,H);
 d-=.35*(1.-smoothstep(.27,.34,H))+.22*(1.-smoothstep(.64,.69,H));
 d-=1.43*talus;
 d-=.16*smoothstep(.88,.91,H);
 float top=y-cap*(.89+.17*smoothstep(.26,.72,f))+.19*rib;
 return max(d,top);
}
vec2 field(vec3 p){
 float s=p.y-dunes(p.xz);
 float r=mesa(p);
 return s<r ? vec2(s,0.) : vec2(r,1.);
}
float shade(vec3 p,vec3 L){
 float z=.012,vis=1.;
 for(int i=0;i<89;i++){
  vec3 a=p+L*z;
  vec2 h=field(a);
  // Fade distant occlusion into the suspended dust.
  vis=min(vis,mix(smoothstep(-.016,.034,h.x/z),1.,smoothstep(30.,37.,z)));
  if(vis<.001||z>37.)break;
  z+=max(.005+min(z*.026,.19),h.x*mix(.72,.35,h.y));
 }
 return sat(vis);
}
float ripples(vec2 p){
 vec2 q=vec2(p.x*.983-p.y*.184,p.y*.983+p.x*.184);
 float bend=n(q*vec2(5.7,11.2));
 float ph=q.x*101.+4.6*n(q*vec2(2.35,5.))+17.*n(q*1.89)+1.65*bend;
 // A secondary wave train produces forks and discontinuous crests.
 return sin(ph)+.10*sin(2.*ph+.43)+(.24+.68*bend)*sin(.78*ph+q.y*15.);
}
vec3 film(vec3 a){
 return pow(clamp((a*(2.51*a+.03))/(a*(2.43*a+.59)+.14),0.,1.),vec3(.45455));
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 vec2 detailShift=13.*fract(iSeed*vec2(.41371,.72393));
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.+1.38*travel,1.97-.54*travel,-1.6+2.2*travel);
  bearing=vec2(.17-.14*travel,-.23+.14*travel);
 }
 else if(shotIndex==1){
  ro=vec3(.12+1.04*travel,1.25-.35*travel,.54+1.35*travel);
  bearing=vec2(.18+.16*travel,-.27-.08*travel);
 }
 else if(shotIndex==2){
  ro=vec3(1.68-1.9*travel,1.+.41*travel,2.34+.65*travel);
  bearing=vec2(.25-.41*travel,-.22+.21*travel);
 }
 else {
  ro=vec3(-.41-.87*travel,1.31+.86*travel,1.91-2.63*travel);
  bearing=vec2(-.17+.24*travel,.01-.13*travel);
 }
 ro.y=max(ro.y,dunes(ro.xz)+.36);
 vec3 rd=normalize(vec3(uv+bearing,1.096));
 vec3 L=normalize(vec3(-.229,.211-.15*smoothstep(4.,30.,filmTime),1.));
 float r=distance(rd,L);
 float grain=hash(fragCoord);
 float cloud=fb(rd.xz/max(.065,rd.y+.04)*vec2(1.2,1.6)+vec2(.011*t,8.));
 vec3 sky=mix(vec3(1.27,.602,.22),vec3(.041,.121,.262),smoothstep(.01,.343,rd.y));
 sky+=smoothstep(.42,.77,cloud)*vec3(.49,.268,.122)*smoothstep(.08,.27,rd.y);
 vec3 haze=vec3(.601,.292,.162)+vec3(.73,.398,.168)*exp(-r*3.);
 sky+=vec3(1.21,.62,.19)*exp(-7.*r)+vec3(1.62,.89,.32)*exp(-28.*r);
 sky+=vec3(16.,12.,6.)*(1.-smoothstep(.024,.026,r));
 vec3 c=sky;
 float z=.015,id=2.;
 for(int i=0;i<204;i++){
  vec3 a=ro+z*rd;
  if(z>88.||a.y>14.)break;
  vec2 h=field(a);
  if(h.x<z*.00055 || i==203){
   id=h.y;
   vec2 e=vec2(max(.00055,z*.69/iResolution.y),0.);
   vec3 N;
   float lee=0.;
   float rim=0.;
   float ao=1.;
   vec3 base=vec3(.823,.313,.113);
   if(id<.5){
    // Refine oblique intersections before sampling the centimetre-scale ripples
    for(int j=0;j<7;j++){
     float gap=a.y-dunes(a.xz);
     z+=clamp(gap*.82,-.0008*z,.00078*z);
     a=ro+rd*z;
    }
    vec2 u=a.xz;
    vec2 g=vec2(dunes(u+e)-dunes(u-e),dunes(u+e.yx)-dunes(u-e.yx));
    vec2 sand=u+detailShift;
    float ripple=ripples(sand);
    vec3 slope=normalize(vec3(-g.x,2.*e.x,-g.y));
    float incidence=abs(dot(slope,rd));
    // Only the pixel footprint across a wave compresses its wavelength.
    float crossWind=abs(dot(rd.xz,vec2(.983,-.184)))+.15;
    float footprint=e.x*(1.+crossWind/max(.025,incidence));
    float sorting=fb(sand*vec2(1.54,2.63));
    lee=smoothstep(.07,.55,dot(slope.xz,vec2(.983,-.184)));
    float fade=(1.-smoothstep(.005,.017,footprint))*smoothstep(.21,.61,sorting)*(1.-.75*lee);
    if(fade>.001)g+=.00076*fade*vec2(ripples(sand+e)-ripples(sand-e),ripples(sand+e.yx)-ripples(sand-e.yx));
    N=normalize(vec3(-g.x,2.*e.x,-g.y));
    float fleck=n(sand*87.);
    // Narrow avalanches leave streaks along the slip face.
    vec2 run=vec2(sand.x*2.6,(sand.y+.184*sand.x)*23.+sorting*2.);
    float streak=(n(run)+.38*n(run*2.17)-.69)*(1.-smoothstep(.008,.032,footprint));
    base*=.82+.34*sorting+fade*(.044*ripple+.24*(fleck-.5));
    base*=mix(vec3(1.),vec3(.93,.82,.75)+.29*streak,lee);
    base+=vec3(.43,.31,.18)*fade*smoothstep(.87,.98,fleck);
    if(revised()){
 vec3 m=grains(sand*vec2(.52,1.37),footprint*.81);
 vec3 g=grains(vec2(sand.x*1.93,sand.y*.29+sorting*.38),footprint);
 float fine=(m.b-.5)*.45+(g.r-.5)*.19;
 vec2 grainUV=vec2(1.23*sand.x+.31*sand.y,sand.y-.27*sand.x);
 float scuff=n(grainUV*vec2(1.86,22.)+vec2(.83*sorting,.47*g.r));
 float scour=smoothstep(.34,.72,sorting+.13*g.r)*(1.-smoothstep(.005,.039,footprint));
 base*=1.+fine+.39*(m.r-.5)-.14*m.g*lee+.27*scour*(scuff-.5);
 base*=mix(vec3(1.),vec3(.83,.69,.54),smoothstep(.51,.76,g.r*.57+sorting*.43)*(.31+.69*lee));
 
 N=normalize(N+vec3(.09*fine,.0,.053*(g.b-.51)));
 }
float relief=a.y-.5*(dunes(u+.57*L.xz)+dunes(u-.57*L.xz));
    rim=smoothstep(.013,.114,relief)*pow(1.-sat(incidence),3.);
    ao=sat(.69+.39*(a.y-dunes(u+.73*L.xz))+.044*ripple*fade+.09*sorting+1.24*relief);
   }else{
    N=normalize(vec3(mesa(a+e.xyy)-mesa(a-e.xyy),mesa(a+e.yxy)-mesa(a-e.yxy),mesa(a+e.yyx)-mesa(a-e.yyx)));
    float level=a.y+.032*a.x-.017*a.z+.082*fb(a.xz*.58);
    float bedding=fb(vec2(a.x+.41*a.z,level*16.));
    float varnish=fb(a.xz*2.33+a.y*.071+detailShift);
    float seam=n(vec2(level*2.,14.));
    float fracture=abs(n(a.xz*vec2(1.48,.88)+.026*a.y)-.48);
    base=mix(vec3(.51,.128,.047),vec3(.93,.391,.186),smoothstep(.31,.87,seam));
    base*=.04+1.17*bedding+.89*varnish;
    ao=sat(.19+1.14*mesa(a+.41*N))*(.72+.28*N.y);
    ao*=.46+.54*smoothstep(.01,.129,fracture);
   }
   if(revised()&&id>.5){
 vec3 m=weatherRock(N,a*vec3(1.,2.9,1.),.24,e.x,.68);
 base*=max(.34,1.04+.99*(m.r-.5)-.69*m.g);
 }
float visibleSun=shade(a+vec3(0.,.004,0.)+N*(.002+mix(.56,1.7,id)*e.x),L);
   float sun=visibleSun*(max(0.,dot(N,L))+.061*rim);
   vec3 diffuse=vec3(4.24,2.26,1.105)*sun;
   vec3 bounced=vec3(.041,.127,.437)*(.55+.45*N.y)+vec3(.171,.048,.015)*(.77-.66*N.y+.18*N.x);
   bounced+=vec3(.063,.031,.014)*lee;
   c=base*(diffuse+bounced*ao);
   float dust=exp(-max(0.,a.y)*.68)*(.41+1.07*fb(a.xz*.136-vec2(t*.035,.0)));
   float fog=1.-exp(-z*(.0025+.0079*dust));
   c=mix(c,haze,fog);
   // Dust suspended above windward slopes, sampled along the sightline
   float veil=0.;
   for(int j=0;j<20;j++){
    vec3 b=ro+rd*((float(j)+.12+.76*fract(grain+.618034*float(j)))*min(z,20.)/20.);
    float height=b.y-dunes(b.xz);
    if(height>.0 && height<1.9){
     float gust=exp(-.073*pow(abs(filmTime-14.-.79*b.x),2.));
     vec2 drift=b.xz*vec2(.51,1.26)-vec2(t*.21+1.65*smoothstep(10.,21.,filmTime),-t*.049)+b.y*vec2(.29,5.8)+detailShift;
     float particles=.55*n(drift)+.3*n(drift*2.36+7.)+.15*n(drift*5.21-4.);
     float scatter=smoothstep(-.052,.19,b.y+.22-dunes(b.xz+L.xz*1.42));
     float trail=0.;
     if(height<.54 && scatter>.0){
      vec2 stepWind=vec2(.172,-.032);
      float nearLift=dunes(b.xz-stepWind)-b.y;
      float farLift=dunes(b.xz-2.*stepWind)-b.y;
      // A convex upwind profile identifies a crest, excluding long flat slopes.
      float crest=smoothstep(.007,.076,2.*nearLift+height-farLift);
      float jet=exp(-abs(nearLift+.048+.054*(particles-.5))*17.);
      trail=jet*crest*(6.+46.*gust)+3.8*exp(-abs(farLift+.066)*13.)*smoothstep(.022,.164,height+farLift);
     }
     veil+=scatter*smoothstep(.32,.74,particles)*(.45*exp(-3.2*height)+trail);
    }
   }
   float opacity=1.-exp(-veil*(.0026+.0081*exp(-.072*pow(abs(filmTime-16.),2.)))*min(z,20.));
   c=mix(c,vec3(1.,.50,.184)*(.75+1.8*exp(-4.2*r)),opacity);
   break;
  }
  z+=max(z*.00036,h.x*mix(.697,.339,h.y));
 }
 c+=vec3(.19,.082,.022)*exp(-5.6*r);
 c=film(c*(1.05-.41*dot(uv,uv)))+.021*(grain-.5);
 if(iDebug==1)c=vec3(id>1.5?1.:sqrt(z/88.));
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
