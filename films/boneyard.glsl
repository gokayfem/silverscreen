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



const vec2 lot=vec2(45,53);

vec3 jet;

float serial,paint;

float box3(vec3 p,vec3 b){p=abs(p)-b;return length(max(p,0.))+min(max(p.x,max(p.y,p.z)),0.);}

float stepJet(vec3 w){

 vec2 id=floor(w.xy/lot+.5);

 vec2 v=w.xy-lot*id;

 serial=siteHash(id+floor(iSeed)*.73);
 if(id.y==0.&&abs(id.x)<1.5)serial=max(.34,serial);

 paint=siteHash(id.yx+floor(iSeed)*.3+37.);

 float edge=min(22.5-abs(v.x),26.5-abs(v.y))+.6;

 jet=vec3(100.); if(mod(id.x,8.)==2.||mod(id.y,6.)==2.||serial<.094)return edge+1.;

 float dir=mod(id.y,2.)==0.?1.:-1.;

 float a=(paint-.5)*.21+.08*sin(id.y*7.);

 v-=vec2(serial-.5,paint-.5)*vec2(2.,3.);

 v=dir*mat2(cos(a),sin(a),-sin(a),cos(a))*v;

 float s=.73+.34*serial;

 vec3 p=vec3(abs(v.x),v.y,w.z)/s;

 p.y*=paint<.36?1.24:paint>.69?.944:1.; jet=p;

 float x=p.x,y=p.y,z=p.z;

 float aft=max(0.,-y-10.);

 float front=max(0.,y-14.);

 float r=2.02-.177*aft-.040*front*front;

 float d=length(vec3(x,y-clamp(y,-19.,18.3),z-4.25-.135*aft+.036*front*front))-max(.26,r);

 // swept wings with rising tips

 float span=paint<.14?3.7:serial<.28?14.6:17.6; float u=clamp(x,0.,span);

 float chord=3.92-.17*u;

 float h=3.+.099*u;

 d=min(d,box3(vec3(x,y+1.+.48*u,z-h),vec3(span,chord,.40-.018*u)));

 if(span>17.&&paint<.8)d=min(d,box3(vec3(x-17.64-.2*(z-h),y+9.65+.36*(z-h),z-h-.62),vec3(.075,.77,.69)));

 if(paint>.09)d=min(d,box3(vec3(x,y+14.65+.48*x,z-5.37-.128*x),vec3(6.65,2.08-.204*min(x,6.65),.18)));

 float f=clamp(z-5.,0.,7.1);

 d=min(d,box3(vec3(x,y+12.77+.81*f,z-8.5),vec3(.38-.038*f,3.34-.337*f,3.56)));

 // fan cowls and pylons

 if(paint>.14)d=min(d,box3(vec3(x-5.96,y+1.92,z-2.96),vec3(.21,1.72,.76)));

 if(paint>.14){

 float fan=length(vec2(x-5.96,z-1.76));

 d=min(d,max(fan-1.21+.19*max(0.,-y-1.),abs(y+.91)-1.63));

 d=min(d,max(fan-.62,abs(y+2.64)-.58));

 }

 vec3 g=vec3(x-3.39,y+3.5,z);

 if(y>9.)g=vec3(x,y-13.,z);

 d=min(d,min(box3(g-vec3(0,0,.53),vec3(.56,.67,.51)),box3(g-vec3(0,0,1.8),vec3(.147,.17,1.28))));

 return min(edge,d*s*.664);

}

float lines(float x,float period,float width,float aa){

 return 1.-smoothstep(width-aa,width+aa,abs(mod(x+period*.5,period)-period*.5));}

vec3 enamel(vec3 p,float k,float a,float px){

 float x=p.x,y=p.y,z=p.z;

 vec3 stripe=k<.38?vec3(.086,.16,.235):k<.6?vec3(.57,.145,.075):k<.8?vec3(.12,.35,.36):vec3(.775,.765,.722);

 vec3 c=vec3(.90,.884,.843)*(.83+.17*a);

 if(z<1.17)c=vec3(.07);

 else if(z>6.9&&y< -8.){

 c=stripe;

 if(abs(y+13.+(z-6.)*1.14)<.52||z>11.72)c=vec3(.866);

 }else if(x<2.1){

 if(z<3.58&&k<.71)c=mix(c,stripe,.68);

 if(abs(z-4.8)<.36&&y> -11.&&y<14.){

 if(a<.55)c=mix(c,stripe,.51);

 c*=1.-.68*lines(y,.82,.16,px);

 }

 if(y>15.56&&abs(z-4.86+.24*(y-16.))<.425)c=vec3(.095,.135,.16);

 c*=1.-.09*lines(y,2.58,.04,px);

 }else if(abs(x-5.96)<1.28&&z<3.07){

 c=mix(c,stripe,.44);

 if(y>.62||y< -2.44)c=vec3(.10,.083,.065);

 }else{

 c*=vec3(.82,.836,.85);

 float l=y+1.+.48*x;

 if(l< -2.27+.126*x||l>3.52-.17*x)c*=.73;

 c*=1.-.22*lines(x,2.7,.061,px);

 if(x>17.46)c=stripe;

 if(l< -1.52+.098*x&&y> -12.)c*=.68+.32*siteHash(vec2(floor(x*1.22),a));

 }

 return c;

}

vec3 apron(vec2 p,float px){

 vec3 grit=grains(p*.021,px*.021);

 vec3 dust=grains(p*.0034,px*.0034);

 vec3 c=vec3(.63,.474,.313)*(.53+.74*dust.r+.66*grit.g);

 float X=abs(mod(p.x+90.,360.)-180.),Y=abs(mod(p.y+53.,318.)-159.);

 float e=min(X,Y*.76);

 float wear=grit.r+dust.g;

 float pad=1.-smoothstep(12.,14.,e+2.2*(grit.b-.5));

 vec3 tar=vec3(.285,.267,.236)*(.38+.65*wear);

 tar*=1.-.25*max(lines(p.x,6.,.04,px),lines(p.y,6.,.04,px));

 tar+=.036*(siteHash(floor(p/6.))-.5);

 float mark=max(lines(e,100.,.2,px),lines(e-11.,100.,.12,px));

 tar=mix(tar,vec3(.835,.601,.232),mark*clamp(wear-.25,0.,.76));

 c=mix(c,tar,pad);

 vec2 q=abs(mod(p+lot*.5,lot)-lot*.5);

 float track=min(abs(q.x-19.6),abs(q.y-22.6));

 c*=1.-(1.-pad)*(.125*(1.-smoothstep(.2,2.9,track))+.15*(1.-smoothstep(.0,.43,abs(track-1.04))));

 vec2 cell=floor(p/lot+.5),v=p-cell*lot;

 v.y*=mod(cell.y,2.)==0.?1.:-1.;

 float lotid=siteHash(cell+91.);

 float dirt=grains(p*.0124+.47,px*.0124).r;

 float grit2=grains(p*.182,px*.182).g;

 float wash=clamp(.47+2.9*(dirt-.42)+1.8*(grit2-.43),0.,1.);

 float slab=1.-smoothstep(-.6,.6,max(q.x-18.7,q.y-19.8)+.63*wash);

 float concrete=slab*(1.-pad)*smoothstep(.10,.54,lotid);

 vec2 tile=floor((v+vec2(2.,0))/5.);

 float seams=max(lines(v.x+2.,5.,.058,px),lines(v.y,5.,.058,px));

 vec3 base=vec3(.379,.324,.267)*(.58+.53*wear+.23*(siteHash(tile+cell*13.)-.5));

 c=mix(c,base*(1.-seams*.41),concrete*(.61+.29*wash));

 float mask=1.-smoothstep(0.,.6,max(q.x-17.,q.y-17.));

 float st=lines(max(q.x-16.7,q.y-16.5),80.,.19,px)*mask;

 st=max(st,lines(v.x,80.,.18,px)*step(7.,v.y));

 st=max(st,lines(v.y-12.,50.,.2,px)*step(q.x,3.8));

 float bay=lines(q.x-8.8,50.,.19,px)*step(q.y,7.)*step(1.,mod(v.y,3.8));

 float route=lines(length(vec2(X,Y)-vec2(21.))-21.,200.,.19,px)*step(max(X,Y),21.);

 c=mix(c,vec3(.95,.645,.18),(.27+.6*wash)*max(route,pad<.2?max(st,bay):0.));

 // service vehicles arc through the lane, leaving paired ruts

 float r=length(v-vec2(13.+2.*lotid,4.))-13.7;

 float tread=min(abs(r),abs(r-2.1));

 float dragged=abs(q.x-3.36-.72*sin(v.y*.144+lotid*7.));

 float rut=min(abs(q.x-20.+1.4*sin(.074*p.y)),abs(q.y-22.+1.26*sin(.082*p.x)));

 float lane=min(abs(rut-.98),min(tread,dragged));

 float streak=1.-smoothstep(.0,.56,lane+.21*(grit2-.5));

 c*=1.-(.12+.36*wash)*streak*(1.-pad);

 c*=1.-.25*(1.-smoothstep(0.,.53,abs(e-2.64)))*pad*wash;

 c*=.86+.21*siteHash(floor(p*2.5))+.37*(grit2-.4)+.46*(dust.g-.45);

 c*=1.-.27*smoothstep(.57,.87,dirt+.26*grit2);

 return c;

}

void mainImage(out vec4 color,in vec2 fragCoord){

 vec2 uv=(fragCoord-.5*iResolution)/iResolution.x;

 float t=iTime-4.;

 // Pass above parked aircraft. The shadow of a flying jet crosses their wings.
 float beat=mix(shotProgress,smoothstep(0.,1.,shotProgress),.37);vec3 ro=shotIndex==0?vec3(-73.+41.*beat,-124.+24.*beat,174.-44.*beat):
 shotIndex==1?vec3(-54.+28.*beat,-42.+22.*beat,48.-15.*beat):
 shotIndex==2?vec3(-12.+22.*beat,-34.+11.*beat,40.-10.*beat):
 vec3(18.+49.*beat,-49.-62.*beat,66.+148.*beat);
 vec3 aim=shotIndex==0?vec3(0.,-19.,0.):shotIndex==1?vec3(-45.,0.,3.):shotIndex==2?vec3(0.,0.,2.):vec3(0.,6.,0.);
 vec3 fw=normalize(aim-ro);
 vec3 rt=normalize(cross(fw,vec3(0,0,1)));

 vec3 rd=normalize(.51*fw+uv.x*rt+uv.y*cross(rt,fw));

 float ground=-ro.z/rd.z;

 float travel=ground+13.6/rd.z;

 float px=ground*1.62/iResolution.x;

 for(int i=0;i<69;i++){

 float d=stepJet(ro+rd*travel);

 if(d<.017||travel>=ground)break;

 travel+=d;

 }

 vec3 w=ro+rd*min(ground,travel);

 vec3 n=vec3(0,0,1),al;

 float ao=1.;

 if(travel<ground){

 float d=stepJet(w);

 vec3 local=jet;

 al=enamel(local,paint,serial,px);

 vec2 b=vec2(.022,0);

 n=normalize(vec3(stepJet(w+b.xyy),stepJet(w+b.yxy),stepJet(w+b.yyx))-d+vec3(.00001));

 ao=clamp(.46+.66*stepJet(w+n*1.28),.36,1.);

 float stain=grains(w.xy*.093,px*.093).r;

 float age=fract(serial*13.7);

 al*=mix(vec3(.99),vec3(.55,.486,.388),smoothstep(.24,.72,stain)*(.34+.66*age));

 if(local.x<2.08&&local.z>4.4){

 float tape=lines(local.y-11.,32.,.28,px)+lines(local.y+8.,31.,.32,px);

 al=mix(al,vec3(.31,.245,.19),.55*age*tape);

 if(paint<.14)al*=.56+.48*stain;

 }

 }else{

 al=apron(w.xy,px);

 vec2 q=abs(mod(w.xy+lot*.5,lot)-lot*.5);

 float proxy=stepJet(w+vec3(0,0,2.8));

 vec2 g=jet.xy;

 float tire=min(length(g-vec2(3.39,-3.5)),length(g-vec2(0,13)));

 float oil=grains(w.xy*.114,px*.114).g;

 float engine=length(g-vec2(5.96,-1.));

 float broad=length(vec2(g.x,max(abs(g.y)-14.,0.)));

 float wing=max(abs(g.y+1.+.48*g.x)-2.,g.x-(paint<.14?3.:serial<.28?14.:17.));

 ao=1.-.45*exp(-.056*broad*broad)-.21*(1.-smoothstep(.1,6.,wing));

 ao*=.99-.64*exp(-.44*tire*tire)-.47*exp(-.28*engine*engine);

 al*=1.-(.3+.62*oil)*(1.-smoothstep(.32,2.8,min(tire,engine)+1.6*(oil-.46)));

 al*=.62+.38*ao;

 }

 vec3 light=normalize(vec3(-.91,-.39,.43));

 float sh=1.;

 float h=.095;

 vec3 start=w+n*.069;

 for(int j=0;j<61;j++){

 vec3 v=start+h*light;

 if(v.z>13.6)break;

 float d=stepJet(v);

 sh=min(sh,89.*d/h);

 if(sh<.01)break;

 h+=max(.038,d);

 }

 float sun=max(dot(light,n),0.)*clamp(sh,0.,1.);
 vec2 fly=w.xy-w.z*light.xy/light.z-vec2(0.,(filmTime-17.5)*24.);
 float span=abs(fly.x);
 float fuselage=length(vec2(span,max(0.,abs(fly.y)-18.)))-2.65;
 float wing=max(span-24.,abs(fly.y+.53*span-3.)-5.4+.156*span);
 float tail=max(span-9.,abs(fly.y+15.+.44*span)-2.1);
 sun*=smoothstep(-1.5,1.5,min(fuselage,min(wing,tail)));

 vec3 rgb=al*(vec3(.296,.363,.48)*ao*(.72+.28*n.z)+vec3(1.66,1.305,.914)*sun);

 rgb+=.85*sun*pow(max(dot(n,normalize(light-rd)),0.),52.);

 rgb=mix(rgb,vec3(.84,.785,.704),.026+.16*smoothstep(137.,347.,ground));

 rgb=scatterAir(rgb,ro.xzy,rd.xzy,ground,light.xzy,vec3(.71,.642,.541),vec3(1.51,.987,.6),vec4(3.,42.,.00206,94.));

 rgb=rgb*(1.31+.18*rgb)/(1.+.59*rgb);

 rgb=pow(clamp(rgb-.034,0.,1.),vec3(.58));

 color=vec4(rgb*(1.-.365*dot(uv,uv))+.019*(siteHash(fragCoord)-.5),1.);

}





