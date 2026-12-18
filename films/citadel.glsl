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
float hashF(vec2 p){
 vec3 a=fract(p.xyx*vec3(.1031,.0973,.1099));
 a+=dot(a,a.yzx+31.19);
 return fract((a.x+a.y)*a.z);
}
float n(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hashF(i),hashF(i+vec2(1,0)),u.x),mix(hashF(i+vec2(0,1)),hashF(i+1.),u.x),u.y);
}
mat2 R=mat2(.8,.6,-.6,.8);
float fb(vec2 p){
 float s=0.,a=.51;
 for(int i=0;i<6;i++){s+=a*n(p);p=R*p*2.11+14.75;a*=.5;}
 return s;
}
float sat(float x){return clamp(x,0.,1.);}
float cloudNoise(vec3 p){
 vec2 q=p.xz+floor(p.y)*vec2(17.,41.);
 float f=fract(p.y);
 return mix(n(q),n(q+vec2(17.,41.)),f*f*(3.-2.*f));
}
float billow(vec3 p){
 float a=.514,v=0.;
 for(int k=0;k<5;k++){
  v+=a*cloudNoise(p);
  p.xz=R*p.xz;
  p=p*2.19+11.3;
  a*=.498;
 }
 return v;
}
const vec2 keep=vec2(2.03,8.);
const vec3 sun=vec3(-.917,.322,-.235);
float terrain(vec2 p,int lod){
 vec2 q=p*.69+sin(4.2*p.yx)*.051;
 float a=.74,s=0.,w=1.;
 for(int i=0;i<11;i++){
  if(i==lod)break;
  float b=1.-abs(n(q)*2.-1.);
  s+=a*(b-.58)*w;
  w=.32+.68*sat(1.36*b);
  q=R*q*2.09+1.67;
  a*=.502;
 }
 float r=length((p-keep)*vec2(.94,1.1));
 float h=3.86-2.44*max(0.,r-1.43)+s*mix(.22,1.28,smoothstep(1.38,1.93,r))+.36*(n(8.*p)+.47*n(17.*p)-.75)*smoothstep(1.18,1.54,r);
 float rim=min(3.69,.62*abs(p.x+.33*p.y))+1.06*sin(.94*p.y+.47*p.x)-max(0.,9.-p.y);
 float nearRock=3.67-1.92*max(0.,length((p-vec2(-4.87,4.5))*vec2(.58,1.))-.78);
 float back=4.82-1.38*exp(-.084*(p.x-4.)*(p.x-4.))+1.18*sin(.57*p.x-.42*p.y)+.83*cos(.77*p.y+.21*p.x)-1.03*max(0.,14.-p.y);
 return max(h,max(max(rim,nearRock),back)+1.39*s-1.61*(1.-smoothstep(1.7,3.2,r)));
}
float octagon(vec2 p){
 p=abs(p);
 return max(max(p.x,p.y),dot(p,vec2(.707107)));
}
// Narrow approach spans, broad central opening over the ravine.
float archRadius(float along){
 return .311+.071*sat(1.-.32*abs(floor((along+.44)/.88)+5.));
}
vec2 town(vec3 P){
 vec3 p=P-vec3(keep.x,3.91,keep.y);
 vec2 b=vec2(dot(p.xz,vec2(.894427,.447214)),dot(p.xz,vec2(-.447214,.894427)));
 float arch=length(vec2(mod(b.x+.44,.88)-.44,max(0.,p.y+.51)))-archRadius(b.x);
 float bridge=max(max(abs(b.y)-.116,max(b.x,-8.4-b.x)),max(-arch,p.y));
 bridge=min(bridge,max(max(abs(b.y)-.137,abs(p.y+.014)-.026),max(b.x,-8.4-b.x)));
 bridge=min(bridge,max(max(abs(abs(b.y)-.116)-.012,abs(p.y-.039)-.038),max(b.x,-8.4-b.x)));
 float col=abs(mod(b.x,.88)-.44);
 float edge=max(max(b.x,-8.4-b.x),abs(b.y)-.153);
 float band=max(abs(arch-.028)-.027,max(-p.y-.54,p.y+.043));
 bridge=min(bridge,max(edge,band));
 float pier=max(col-.046-.018*max(-p.y,0.),p.y-.008);
 bridge=min(bridge,max(edge,pier));
 bridge=min(bridge,max(max(edge-.019,col-.089),abs(p.y+.509)-.038));
 float capHeight=p.y+.072*mod(floor(b.x/.88),2.);
 float post=max(abs(abs(b.y)-.129)-.044,max(col-.044,capHeight-.165));
 bridge=min(bridge,max(post,max(b.x,-8.4-b.x)));
 bridge=min(bridge,max(max(abs(abs(b.y)-.129)-.059,col-.059),max(abs(capHeight-.167)-.014,max(b.x,-8.4-b.x))));
 bridge=min(bridge,max(max(abs(abs(b.y)-.129)-.038,col-.038)+.46*max(capHeight-.179,0.),max(abs(capHeight-.219)-.049,max(b.x,-8.4-b.x))));
 vec2 result=vec2(bridge,2.);
 float rad=octagon(p.xz);
 float bound=max(rad-1.52,p.y-3.02);
 if(bound>.12)return vec2(min(bridge,bound),2.);
 float plinth=max(rad-1.315,p.y-.173);
 plinth=min(plinth,max(rad-1.34,abs(p.y-.136)-.031));
 plinth=min(plinth,max(rad-.926,p.y-.48));
 plinth=max(plinth,.114-length(vec2(b.y,max(0.,p.y-.115))));
 if(plinth<result.x)result=vec2(plinth,3.);
 vec2 cell=round(p.xz/.415),u=p.xz-cell*.415;
 float r=length(cell);
 if(r>3.32)return vec2(min(result.x,.049),result.y);
 float seed=hashF(cell+.41);
 float height=.22+1.16*pow(1.-.29*r,1.45)+seed*.74+.15*cell.x-.082*cell.y;
 height=max(.34,height);
 if(r<.5)height=2.02;
 float y=p.y-height;
 float width=.083+.088*hashF(cell+7.);
 if(r<.5)width=.172;
 bool bastion=r>.5 && (seed<.28 || cell==vec2(1.,-1.));
 bool hall=r>1.45 && seed>.48 && seed<.73;
 if(bastion)width=.157;
 if(hall)width=.166;
 float g=bastion?max(abs(u.x),abs(u.y)):octagon(u);
 if(hall)g=max(abs(u.x),abs(u.y)+.059);
 float rib=min(abs(min(abs(u.x),abs(u.y))),abs(abs(u.x)-abs(u.y))*.72);
 float tower=max(g-width+.027*smoothstep(-.58,-.47,y),y);
 float butt=max(max(g-width-.023,rib-.013),y+.234+.11*seed);
 tower=min(tower,butt);
 tower=min(tower,max(g-width-.011,abs(y+.033)-.047));
 tower=min(tower,max(g-width-.019,abs(y+.48)-.019));
 float roofH=.113+.58*pow(seed,1.62)+.55*step(r,.55);
 float roof=max(g-width*(1.-y/roofH)*(1.-.21*smoothstep(.015,.21,y)),max(-y,y-roofH));
 roof=min(roof,max(length(u)-.005,abs(y-roofH)-.101));
 float spike=max(max(g-width-.022+.22*max(0.,y+.24),rib-.011),max(-.24-y,y-.122));
 if(!bastion && !hall)tower=min(tower,spike);
 // Satellite turrets at the corners of the lower galleries
 vec2 corner=abs(u)-width*.83;
 float cap=length(corner);
 float lower=y+.378+.178*seed;
 float mini=max(cap-.029,lower);
 tower=min(tower,mini);
 roof=min(roof,max(cap-.035+.201*lower,max(-lower,lower-.185)));
 tower=min(tower,max(g-width-.024,abs(y+.12)-.009));
 tower=min(tower,max(g-width-.011,abs(y+.196)-.006));
 if(bastion){
  // Hollow parapet and alternating merlons on a square watchtower.
  float tooth=abs(mod(min(abs(u.x),abs(u.y))+.029,.058)-.029);
  float wall=abs(g-width+.004)-.017;
  tower=min(tower,max(wall,abs(y-.024)-.032));
  tower=min(tower,max(max(wall,tooth-.016),abs(y-.072)-.022));
  roof=1.;
 }else if(hall){
  // Steep slate gables with paired chimney stacks.
  roof=max(abs(u.x)-.183,max(abs(u.y)+.69*y-.124,-y));
  tower=min(tower,max(max(abs(abs(u.x)-.112)-.016,abs(u.y-.041)-.019),y-.214));
 }
 if(tower<result.x)result=vec2(tower,4.);
 if(roof<result.x)result=vec2(roof,5.);
 result.x=min(result.x,.065);
 return result;
}
float density(vec3 p){
 return .96+billow(p*vec3(2.84,4.,2.84))-.54*p.y;
}
void mainImage(out vec4 color,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float t=iTime;
 float travel= mix(shotProgress,smoothstep(0.,1.,shotProgress),.42);
 vec3 ro; vec2 bearing;
 if(shotIndex==0){
  ro=vec3(-1.81+1.27*travel,4.21+.36*travel,-1.+1.34*travel);
  bearing=vec2(.09+.07*travel,-.16+.15*travel);
 }
 else if(shotIndex==1){
  ro=vec3(-.92+.95*travel,3.67+.58*travel,.47+.61*travel);
  bearing=vec2(-.27+.45*travel,-.08+.13*travel);
 }
 else if(shotIndex==2){
  ro=vec3(.27+1.46*travel,4.21+.99*travel,1.27+.94*travel);
  bearing=vec2(.36-.31*travel,.11-.07*travel);
 }
 else {
  ro=vec3(1.68+1.38*travel,5.17+.53*travel,.78-1.82*travel);
  bearing=vec2(-.07-.25*travel,-.07-.14*travel);
 }
 vec3 rd=normalize(vec3(uv+bearing,1.34));
 float glow=pow(sat(dot(rd,vec3(-.851,.261,.455))),4.);
 vec3 haze=vec3(.543,.638,.719)+vec3(.68,.339,.081)*glow;
 vec3 c=mix(vec3(.983,.768,.549),vec3(.219,.438,.574),smoothstep(.01,.37,rd.y));
 c+=vec3(.55,.416,.297)*smoothstep(.386,.772,fb(rd.xy*vec2(3.,13.)+vec2(.014*t,1.)));
 c+=glow*vec3(.66,.374,.113);
 // Bracket the first crossing. A height residual is not a distance on a cliff.
 float dist=.4,id=0.,lo=dist;
 for(int i=0;i<280;i++){
  vec3 a=ro+dist*rd;
  if(dist>27.||a.y>9.)break;
  float d=a.y-terrain(a.xz,8);
  if(d<=0.){
   for(int j=0;j<10;j++){
    float mid=.5*(dist+lo);
    vec3 h=ro+mid*rd;
    if(h.y>terrain(h.xz,8))lo=mid;else dist=mid;
   }
   id=1.;break;
  }
  lo=dist;
  float nearKeep=1.-smoothstep(2.,3.7,length(a.xz-keep));
  dist+=max(.00028*dist,d*mix(.164,.077,nearKeep));
 }
 if(id==0.)dist=28.;
 // Keep every step inside the current tower cell plus its empty margin.
 float s=(3.-ro.z)/rd.z;
 vec2 invRay=1./max(abs(rd.xz),vec2(.000001));
 for(int i=0;i<260;i++){
  vec3 a=ro+s*rd;
  if(s>dist||a.z>9.61||a.y>7.08)break;
  vec2 D=town(a);
  if(D.x<.000013*s){id=D.y;dist=s;break;}
  float stride=D.x*.79;
  if(octagon(a.xz-keep)<1.65){
   vec2 local=mod(a.xz-keep+.2075,.415)-.2075;
   vec2 limit=(.214-sign(rd.xz)*local)*invRay;
   stride=min(stride,min(limit.x,limit.y));
  }
  s+=stride;
 }
 if(id>.5){
  vec3 p=ro+dist*rd;
  float pixel=dist/(1.34*iResolution.y);
  vec2 e=vec2(id==1.?max(.003,pixel*.91):clamp(pixel*.54,.0008,.003),0.);
  vec3 N,albedo;
  // Limit surface frequencies to the pixel footprint.
  vec2 grain=vec2(20.*p.x+13.*p.z,33.*p.y)+n(p.xz*8.);
  float micro=.5+.68*(n(grain)-.5)+.25*(n(R*grain*2.03)-.5)*(1.-smoothstep(.003,.009,pixel));
  if(id==1.){
   vec2 u=p.xz;
   N=normalize(vec3(terrain(u-e.xy,8)-terrain(u+e.xy,8),2.*e.x,terrain(u-e.yx,8)-terrain(u+e.yx,8)));
   float lush=smoothstep(.35,.74,N.y+.31*(micro-.5)-max(0.,p.y-4.)*.18);
   albedo=mix(vec3(.202,.196,.194),vec3(.237,.392,.093),lush)*(.64+.68*micro);
  }else{
   N=normalize(vec3(town(p+e.xyy).x-town(p-e.xyy).x,town(p+e.yxy).x-town(p-e.yxy).x,town(p+e.yyx).x-town(p-e.yyx).x)+.000001);
   albedo=id==5.?vec3(.121,.168,.192):vec3(.555,.504,.434);
   float along=dot(p.xz-keep,vec2(.894427,.447214));
   // Project each facade along its tangent, including diagonal facets.
   vec2 wall=(id==3.?p.xz-keep:mod(p.xz-keep+.2075,.415)-.2075);
   float face=abs(wall.x)>abs(wall.y)?wall.y:wall.x;
   if(min(abs(wall.x),abs(wall.y))>.414214*max(abs(wall.x),abs(wall.y)))
    face=dot(wall,vec2(.707107,-.707107*sign(wall.x*wall.y)));
   vec2 patina=vec2(.713,-.319)*mod(iSeed,997.);
   float stain=n(vec2((p.x+.671*p.z)*33.,p.y*2.9)+patina);
   if(id==4.){
    vec2 q=mod(p.xz-keep+.2075,.415)-.2075;
    float w=abs(fract(atan(q.x,q.y)*1.27324)-.5);
    float floorY=fract(p.y*8.4);
    float lancet=max(w+.41*max(floorY-.69,0.)-.098,.34-floorY);
    float aa=clamp(1.38*pixel/max(.084,length(q)),.022,.145);
    albedo*=.14+.86*smoothstep(-aa,aa,lancet);
   }
   vec2 stone=vec2(face*23.,p.y*48.);
   if(id==5.)stone=vec2(face*35.,p.y*65.);
   if(id==3.)stone=vec2(face*15.,p.y*32.);
   if(id==2.){
    vec2 arch=vec2(mod(along+.44,.88)-.44,p.y-3.4);
    float ring=length(arch)-archRadius(along);
    stone=vec2(along*10.5,p.y*21.);
    if(arch.y>0. && ring<.057){
     stone=vec2(atan(arch.x,arch.y)*5.7,ring*17.);
     albedo*=vec3(1.32,1.27,1.18);
    }
   }
   stone+=.048*(micro-.5);
   stone.x+=.5*floor(stone.y)+.23*hashF(vec2(floor(stone.y),7.));
   float block=hashF(floor(stone)+patina);
   vec2 joints=abs(fract(stone)-.5);
   float mortar=clamp(pixel*18.,.028,.22);
   float seam=smoothstep(.453-mortar,.453+mortar,max(joints.x,joints.y));
   float detail=1.-smoothstep(.003,.012,pixel);
   albedo*=.65+.67*micro+detail*( .32*(block-.5)-.21*seam);
   albedo*=mix(vec3(.58,.65,.61),vec3(1.12),smoothstep(.08,.81,stain));
   if(id==5.)albedo*=mix(vec3(.59,.63,.74),vec3(.97,1.25,1.19),stain);
   if(id==3.){
    float portal=abs(fract(atan(p.x-keep.x,p.z-keep.y)*7.63)-.5);
    albedo*=1.-.67*(1.-smoothstep(.11,.22,portal))*smoothstep(.36,.46,fract(p.y*5.39));
   }
   if(id==2.){
    albedo*=.73+.27*smoothstep(2.42,3.83,p.y+.38*(stain-.5));
   }
  }
  if(revised()){
 vec3 m=weatherRock(N,p,id==1.?1.36:1.64,pixel,id==1.?.36:.14);
 albedo*=max(.37,1.01+(id==1.?1.21:.49)*(m.r-.49)-m.g*(id==1.?.84:.31));
 }
  // Moss follows ledges in world space, without view-facing foliage on walls.
  if(id==1.){
   float pocket=n(p.xz*7.4+p.y*2.3);
   float moss=smoothstep(.21,.67,N.y+.44*(pocket-.5));
   albedo=mix(albedo,vec3(.095,.142,.057)*(.67+micro),.7*moss);
  }
  float l=.012,shadow=1.,occ=0.;
  vec3 origin=p+N*(id==1.?.009:.0026);
  for(int j=0;j<25;j++){
   vec3 b=origin+sun*l;
   float d=(b.y-terrain(b.xz,8))*.44;
   shadow=min(shadow,smoothstep(-.035,.041,(d+.007)/l));
   if(b.z<9.6 && b.z>3.){
    float wall=town(b).x;
    // The town distance is capped at cell boundaries.
    shadow=min(shadow,smoothstep(-.024,.032,(wall+.0015)/min(l,1.25)));
    d=min(d,wall);
   }
   occ=max(occ,-d/l);
   l*=1.304;
  }
  float sky=.57+.38*N.y-.17*N.z;
  float reflected=(.55-.42*N.y)*(.4+.6*smoothstep(1.7,3.8,p.y));
  vec3 ambient=(vec3(.239,.345,.485)*sky+vec3(.175,.106,.062)*reflected)*(1.-.59*sat(occ));
  if(id>1.)ambient+=vec3(.101,.113,.129)*(.71-.29*N.z)*(1.-.42*sat(occ));
  float direct=max(0.,dot(N,sun))*shadow*(1.-.26*smoothstep(7.,23.,filmTime-p.x));
  c=albedo*(ambient+vec3(1.92,1.198,.592)*direct);
  if(id==3.){
   float slot=abs(fract(atan(p.x-keep.x,p.z-keep.y)*7.63)-.5);
   float row=floor(p.y*5.39);
   float ignite=13.2+1.6*hashF(vec2(row,floor(atan(p.x-keep.x,p.z-keep.y)*7.63)));
   c+=vec3(.67,.327,.098)*(1.-smoothstep(.056,.127,slot))*smoothstep(.46,.63,fract(p.y*5.39))*smoothstep(ignite,ignite+.62,filmTime);
  }
  if(id==5.)c+=vec3(.58,.374,.164)*direct*pow(max(0.,dot(N,normalize(sun-rd))),14.);
  float fog=1.-exp(-.026*dist*exp(-.435*(p.y-3.))-.176*max(0.,dist-9.));
  c=mix(c,haze,fog);
  c+=vec3(.241,.137,.076)*smoothstep(9.4,17.,dist);
 }
 if(revised()&&rd.x<-.42&&rd.y>-.56&&rd.y<.29){
 for(int row=0;row<14;row++){
  float plane=5.31-.139*float(row);
  float dep=(plane-ro.z)/rd.z;
  if(dep>dist)continue;
  vec3 pt=ro+rd*dep;
  vec2 key=vec2(floor(pt.x/.105),float(row));
  float rnd=siteHash(key+27.);
  float x=(key.x+.33+.32*rnd)*.105;
  vec2 root=vec2(x,plane);
  if(length((root-vec2(-4.87,4.5))*vec2(.58,1.))>1.2||rnd<.18)continue;
  float ground=terrain(root,8);
  float ht=.166+.37*siteHash(key+4.);
  float y=(pt.y-ground)/ht+.045;
  vec4 pine=stand(evergreen,vec2(.5+(pt.x-x)/(.41*ht),y),floor(8.*rnd),dep/(iResolution.y*ht));
  vec3 foggy=vec3(.038,.039,.038)+pine.rgb*vec3(.44,.38,.29);
  foggy+=vec3(.37,.21,.08)*pine.g*pow(clamp(y,0.,1.),2.);
  c=mix(c,foggy,pine.a);
 }
}
if(rd.y<-.045){
  float s=(ro.y-3.4)/-rd.y;
  for(int k=0;k<57;k++){
   float r=min(dist,(ro.y-2.)/-rd.y)-(float(k)+0.5)*.082;
   if(r<s)break;
   vec3 p=ro+r*rd;
   vec3 parcel=p-vec3(.008*t,0.,0.);
   float d=density(parcel);
   if(d>0.){
    float light=sat(.39+2.28*(d-density(parcel+.25*sun))-.69*d);
    light*=smoothstep(-.35,.63,p.y+.454-terrain(p.xz+sun.xz*1.41,5));
    vec3 scatter=mix(vec3(.416,.494,.619),vec3(1.22,.929,.673),light);
    scatter+=vec3(.112,.091,.083)*smoothstep(1.5,2.8,p.y);
    c=mix(c,scatter,1.-exp(-d*1.12));
   }
  }
 }
 c+=vec3(.147,.092,.039)*glow;
 c*=1.05-.111*dot(uv,uv);
 c-=.59*max(c-.826,vec3(0.));
 if(iDebug==1)c=vec3(dist*.05);
 if(iDebug==2)c=.52+.38*cos(vec3(1.,3.,5.)+id*1.63);
 color=vec4(c,1.);
}
