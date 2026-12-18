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

float bn(vec2 p){
 vec2 u=fract(p);p=floor(p);u=u*u*(3.-2.*u);
 return mix(mix(siteHash(p),siteHash(p+vec2(1,0)),u.x),mix(siteHash(p+vec2(0,1)),siteHash(p+1.),u.x),u.y);
}
float trail(float z){return .87*sin(.36*z-1.5)+.5;}
float wick(float i){
 float s=filmTime-8.7-5.6*i;
 return .025+smoothstep(0.,.62,s)*(1.+.19*sin(14.*s)*exp(-max(s,0.)*.8));
}
vec3 lamp(float n){
 float z=3.75+n*4.7;
 return vec3(trail(z)+1.32*(1.-2.*mod(n,2.)),z*.255,z);
}
float sq(vec2 q){return max(abs(q.x),abs(q.y));}
vec2 garden(vec3 p){
 float z=p.z;
 float x=abs(p.x-trail(z));
 float hill=p.y-.255*z+.28-.38*min(2.,max(0.,x-1.))-.34*bn(p.xz*1.4);
 vec2 res=vec2(hill*.75,1.);
 float s=floor(z/.47);
 for(int j=0;j<2;j++){
  float k=s+float(j),h=siteHash(vec2(k,iSeed));
  vec3 q=p-vec3(trail((k+.5)*.47),.12*k+.042*h,(k+.5)*.47);
  q.y+=.025*q.x*(h-.5);
  vec3 b=vec3(abs(q.x)-1.04-.14*h,q.y+.033,abs(q.z)-.197);
  float d=length(max(b,0.))+min(max(b.x,max(b.y,b.z)),0.)-.032;
  if(d<res.x)res=vec2(d,2.);
 }
 vec3 q=p-lamp(floor((z-1.4)/4.7));
 float r=sq(q.xz),y=q.y;
 float base=min(max(r-.235,abs(y-.02)-.14),max(length(q.xz)-.106-.056*smoothstep(.15,.31,abs(y-.43)),abs(y-.43)-.34));
 base=min(base,max(r-.258,abs(y-.78)-.054));
 float roof=max((r-.374+1.32*(y-1.21))*.59,abs(y-1.31)-.105);
 roof=min(roof,length(q-vec3(0,1.45,0))-.089);
 float frame=max(sq(abs(q.xz)-.174)-.027,abs(y-1.)-.22);
 float d=min(frame,min(roof,min(base,max(r-.209,abs(y-1.197)-.039))))-.009;
 if(d<res.x)res=vec2(d,3.);
 d=max(r-.148,abs(y-1.)-.19);
 if(d<res.x)res=vec2(d,4.);
 return res;
}
float sunpatch(vec3 p){
 vec2 v=p.xz-p.y*vec2(-1.23,.73);
 return smoothstep(.41,.8,bn(v*.53)+.28*bn(v*3.7)-.17);
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float uShot=shotProgress;
 
 vec3 eye,f;
 if(shotIndex==0){eye=vec3(-.36+.47*uShot,.68+.39*uShot,-2.+2.2*uShot);f=vec3(.25,.23,1);}
 else if(shotIndex==1){eye=vec3(-.08+.71*uShot,1.26,1.+.91*uShot);f=lamp(0.)+vec3(0,1,0)-eye;}
 else if(shotIndex==2){eye=vec3(.33+.82*uShot,1.84+.42*uShot,3.+1.72*uShot);f=lamp(1.)+vec3(0,1,0)-eye;}
 else {eye=vec3(trail(5.+2.7*uShot),2.39+.88*uShot,5.+2.7*uShot);f=vec3(.013-.21*uShot,.19+.1*uShot,1);}
 f=normalize(f);
 vec3 a=normalize(cross(vec3(0,1,0),f));
 
 vec3 ray=normalize(f*1.14+a*uv.x+cross(f,a)*uv.y);
 vec3 L=normalize(vec3(-1.23,1.,.73));
 float dst=.05,id=0.;
 for(int i=0;i<130;i++){
  vec3 p=eye+ray*dst;
  vec2 h=garden(p);
  if(h.x<.001+.00044*dst){id=h.y;break;}
  dst+=max(.001,.82*h.x);
  if(dst>36.||p.y-.255*p.z>2.45)break;
 }
 if(id==0.)dst=42.;
 vec3 col=vec3(.49,.84,.62);
 float glare=exp(-3.3*length(uv-vec2(-.49,.39)));
 // Tilted culms and layered canopy
 for(int i=0;i<62;i++){
  float k=float(i),h=siteHash(vec2(k+1.,iSeed));
  float z=-.96+k*.626+.46*h;
  float D=(z-eye.z)/ray.z;
  if(D<.1)continue;
  if(D>=dst)break;
  vec3 p=eye+ray*D;
  float x=p.x-trail(z),y=p.y-.255*z;
  float g=floor((x+h*3.)/1.18);
  float n=siteHash(vec2(g,k+11.));
  float root=(g+.23+.54*n)*1.18-h*3.;
  float radius=.043+.092*fract(n*34.);
  float u=(x-root+y*(.14*fract(53.*n)-.07)+.032*sin(1.3*y+13.*n))/radius;
  float light=sunpatch(p);
  if(abs(root)>1.62&&abs(u)<1.&&y>-.31){
   float w=sqrt(max(0.,1.-u*u));
   float ring=fract(y/(.33+.24*n)+h);
   float band=exp(-abs(ring-.5)*65.);
   float fibre=bn(vec2(52.*u,2.*y));
   vec3 tint=mix(vec3(.035,.083,.035),vec3(.155,.215,.053),n);
   col=tint*(.21+.47*fibre)*(.44+.64*w+max(0.,-u)*2.1)*(.32+1.78*light);
   col*=1.+band*1.6-.69*exp(-abs(ring-.456)*48.);
   col+=vec3(.43,.71,.22)*pow(max(0.,-u),6.)*(.09+.66*light)+vec3(.04,.075,.061)*pow(w,18.)*fibre;
   col*=.38+.62*smoothstep(.11,1.26,y);
   dst=D;id=5.;
  }
  float size=3.8+4.*h;
  float j=floor(p.x/size+h);
  vec2 tc=vec2(fract(p.x/size+h),1.-(y-1.34-2.65*h)/size);
  if(y<1.35){
   size=.78+1.64*h;
   j=floor(x/size+h);
   if(abs((j+.5-h)*size)<1.27+.28*size)continue;
   tc=vec2(fract(x/size+h),(y+.44)/(.76*size));
  }
  tc.x+=.004*sin(iTime+2.*k+y);
  vec4 leaf=stand(deciduous,tc,floor(8.*siteHash(vec2(j,k))),D/(iResolution.y*size));
  if(leaf.a>.45){
   float l=dot(leaf.rgb,vec3(.32,.51,.17));
   col=mix(vec3(.021,.083,.037),vec3(.44,.69,.085),h*h)*(.1+l*1.9)*(.29+light*1.94)*(.53+.6*smoothstep(0.,2.,y));
   dst=D;id=6.;
  }
  if(dst==D)break;
 }
 vec3 P=eye+dst*ray;
 if(id>0.&&id<4.){
  float e=.002+.0006*dst;
  vec2 b=vec2(e,0.);
  vec3 N=normalize(vec3(garden(P+b.xyy).x-garden(P-b.xyy).x,garden(P+b.yxy).x-garden(P-b.yxy).x,garden(P+b.yyx).x-garden(P-b.yyx).x));
  float ao=clamp(.17+garden(P+.18*N).x*4.7,.12,1.);
  vec3 tex=weatherRock(N,P,.49,dst/iResolution.y,.71);
  float m=dot(tex,vec3(.51,.32,.17));
  float edge=abs(P.x-trail(P.z));
  float moss=smoothstep(.42,.79,m+.24*bn(P.xz*6.)+.31*smoothstep(.6,1.25,edge)-.29+(id==1.?.34:0.)+.1*N.y);
  vec3 albedo=mix(vec3(.18,.186,.17),vec3(.135,.284,.032),moss)*(.12+2.97*m*m);
  float light=sunpatch(P);
  col=albedo*(vec3(.104,.188,.155)*(.63+.49*N.y)+vec3(1.4,1.64,.65)*max(dot(N,L),0.)*light);
  vec3 R=reflect(ray,N);
  col+=vec3(.31,.514,.46)*pow(1.-max(.0,dot(-ray,N)),4.)*(.2+light)*smoothstep(.03,.37,R.y)*(1.-moss);
  vec3 toLamp=lamp(floor((P.z-1.4)/4.7))+vec3(0,1,0)-P;
  col+=vec3(1.,.32,.058)*(albedo+.022)*max(dot(N,normalize(toLamp)),.0)*wick(floor((P.z-1.4)/4.7))*.98/(.06+dot(toLamp,toLamp));
  col*=ao;
 }
 if(id==4.)col=wick(floor((P.z-1.4)/4.7))*vec3(6.,1.8,.29)*(.74+.46*bn(P.xy*120.));
 vec3 fog=vec3(.081,.162,.135)+vec3(.98,.86,.49)*glare;
 col=mix(col,fog,1.-exp(-.039*dst));
 col=scatterAir(col,eye,ray,min(dst,52.),L,vec3(.074,.121,.113),vec3(.24,.185,.094),vec4(1.,2.85,.043,2.));
 float beam=0.;
 for(int i=0;i<16;i++){
  float d=min(dst,18.)*(float(i)+siteHash(fragCoord))/16.;
  vec3 p=eye+d*ray;
  beam+=sunpatch(p)*exp(-.097*d);
 }
 col+=vec3(.82,.76,.42)*beam*.005*min(dst,18.)*(.17+glare);
 for(int i=0;i<5;i++){
  vec3 v=lamp(float(i))+vec3(0,1.,0)-eye;
  float d=length(cross(v,ray));
  col+=vec3(1.,.276,.043)*wick(float(i))*.047/(.05+d*d)*exp(-.13*length(v))*smoothstep(-.66,.0,dst-length(v));
 }
 col=mix(col,vec3(dot(col,vec3(.25,.64,.11))),.12);col*=1.16*exp(-.39*dot(uv,uv));
 col=col*(2.51*col+.03)/(col*(2.43*col+.59)+.14);
 if(iDebug==1)col=vec3(dst/32.);
 if(iDebug==2)col=vec3(id/6.);
 color=vec4(pow(max(col,0.),vec3(.4545)),1.);
}
