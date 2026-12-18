// The last acre. Distances in km above the horizon and metres below.
float vapor(vec3 p){return textureLod(airVolume,p,0.).r-.5;}
float band(vec2 p){return vapor(vec3(p,.23+.05*iSeed));}
float cloud(vec3 p, bool detail){
 vec2 a=p.xz-vec2(-1.35,9.4);
 float r=length(a);
 float turn=.016*iTime+.22*p.y-.096*r;
 a=mat2(cos(turn),sin(turn),-sin(turn),cos(turn))*a;
 vec3 q=vec3(a.x,p.y*1.9,a.y)*.098+vec3(.23,.45,.19)+iSeed*.17;
 float broad=vapor(q);
 float n=vapor(q.zxy*2.78+.22*broad+vec3(.13,-.004*iTime,.52));
 float k=max(0.,r-2.);
 float base=.81+.107*r+.076*k*k;
 float h=p.y-base+.77*broad+.43*n;
 float roll=vapor(q.yzx*1.74+vec3(.0,.0,.006*iTime));
 h+=.38*roll-.11*abs(n*2.);
 // Underside of each outflow shelf
 float ridge=abs(sin(3.04*p.y-.154*r+1.32*broad+.25*n+.41));
 h+=.71*(ridge-.50);
 if(detail && abs(h)<.44){
   vec3 u=q*8.+n*.41;
   u+=.08*roll;
   h+=.28*vapor(u)+.133*vapor(u.yzx*3.12)+.059*vapor(u*11.)+.017*vapor(u.yzx*28.);
 }
 return smoothstep(-.126,.23,h);
}
vec3 storm(vec2 v,float jitterVal){
 vec3 d=vec3(v,1.);
 float l=length(v-vec2(.626,.095));
 float glare=exp(-4.6*l);
 vec3 ray=vec3(1.,.754,.405);
 vec3 back=vec3(.122,.203,.25)+ray*(.11+glare*.95);
 float wet=v.x+.39-.31*smoothstep(3.,20.,filmTime)+.52*smoothstep(20.,29.,filmTime)+v.y*.24+.014*band(v*1.4)+.007*iTime;
 float veil=band(vec2(wet*.65,v.y*.45));
 float rain=band(vec2(wet*.9,v.y*.27))+ .38*band(vec2(wet*5.,v.y*.54-iTime*.013))+.18*band(vec2(wet*24.,v.y));
 float shaft=band(vec2((v.x-.97)/(v.y-.57)*1.35+.006*iTime,.42));
 float optical=exp(-1.76*max(.0,.36+veil+.44*rain));
 back*=.84+.24*shaft;
 back=mix(back,vec3(.021,.048,.059)*(.91+.83*rain),smoothstep(-.16,.28,.43-abs(wet)*.78+.132*rain+.16*veil)*(.97-.16*optical));
 back+=ray*glare*(.12+.41*shaft)*(.48+optical);
 // In-cloud lightning diffuses through the core and lights the rain.
 float beat=filmTime-(filmTime<11.?5.35:filmTime<17.?15.72:19.13);
 float flash=exp(-abs(beat)*15.)+.68*exp(-abs(beat-.19)*27.)+.36*exp(-abs(beat-.49)*18.);
 vec3 arc=vec3(.48,.68,1.)*flash;
 back+=arc*exp(-9.*length(v-vec2(-.31,.19)))*(.67+rain);
 vec3 c=vec3(0.);
 float T=1.;
 vec3 sun=normalize(vec3(.95,.09,.35));
 if(v.y>.013)for(int i=0;i<201;i++){
   float t=1.+(float(i)+jitterVal)*.065;
   vec3 p=d*t;
   if(p.y<.24)continue;
   float rho=cloud(p,true);
   if(rho<.001)continue;
   float shadow=.13*cloud(p+sun*.11,true)+.31*cloud(p+sun*.33,false)+.66*cloud(p+sun*.77,false)+1.6*cloud(p+sun*1.76,false)+3.*cloud(p+sun*3.9,false);
   shadow+=.072*cloud(p+sun*.043,true);
   float rim=exp(-3.48*shadow);
   float fill=.8*exp(-.93*shadow)+.17*exp(-.31*shadow);
   float oc=cloud(p-vec3(0,.14,0),false);
   vec3 src=vec3(.021,.035,.048)*(.26+.85*(1.-oc)+.14*rain) +vec3(.126,.155,.158)*fill;
   src+=arc*exp(-1.79*length(p-vec3(-2.1,1.74,5.6)))*2.77;
   src+=ray*(.48+glare*2.1)*rim*(.48+.52*rho);
   src+=vec3(.032,.051,.052)*hazeGain*t*.081;
   float filaments=vapor(p*vec3(1.2,2.4,1.2)+vec3(.024*iTime,0.,0.));
  src*=.9+.17*rim+.49*filaments;
  src+=vec3(.012,.016,.021)*smoothstep(.4,1.,shadow);
 float alpha=1.-exp(-rho*.384);
   c+=T*src*alpha;
   T*=1.-alpha;
   if(T<.006)break;
 }
 if(iDebug==8)return vec3(T);
 vec3 scatter=vec3(.119,.153,.17)*exp(-max(0.,v.y)*14.);
 float curtain=smoothstep(-.09,.18,.24-abs(wet)*.6+rain*.17)*exp(-max(0.,v.y-.066)*7.);
  vec3 wetair=vec3(.079,.122,.149)+.066*ray*glare;
  c=mix(c,wetair,1.-exp(-hazeGain*(.34*curtain+.078*exp(-abs(v.y-.071)*17.))));
 return c+T*back+ray*glare*glare*.17+scatter*(.65-.43*optical);
}
vec3 prairie(vec2 v,vec3 c){
 float x=v.x;
 float y=v.y;
 float sun=exp(-3.1*abs(x-.63));
 vec3 gold=vec3(1.,.64,.27);
 for(int i=0;i<3;i++){
   float k=float(i);
   float hill=.016+.004*band(vec2(11.*x,k*.44))-.012*k+.029*band(vec2(x*.53,k*.17))+.007*band(vec2(x*3.,k*.6))+.004*band(vec2(x*32.,k*.35));
   if(y<hill)c=mix(vec3(.067,.103,.105)+sun*gold*.47,vec3(.014,.024,.021),k*.38)+.015*(1.+band(vec2(x*1.4,y*.67)));
 }
 // Hedges and scattered copses break up the ridge.
 float hedge=band(vec2(x*3.7,.21))+.41*band(vec2(x*13.,.14));
 float fringe=-.018+.019*max(0.,.37+hedge)+.003*band(vec2(32.*x,.14));
 if(y<fringe)c=vec3(.021,.032,.028)+.04*sun*gold;
 float offset=.00185*(iTime-5.);
 vec2 h=(v-vec2(.235-offset,-.023))*46.;
 vec2 shed=h-vec2(2.66,0.);
 if(abs(shed.x)<.62&&shed.y>.0&&shed.y<min(.58,.94-.71*abs(shed.x))){
    c=shed.y>.36?vec3(.055,.047,.038):vec3(.156,.052,.022);
    if(abs(shed.x-.24)<.18&&shed.y<.32)c*=.16;
 }
 float roof=1.21-.59*abs(h.x+.55);
 if(h.y>0.&&h.y<1.24&&abs(h.x-.41)<.072)c=vec3(.022);
 if(h.y>0.&&h.y<.82&&abs(h.x)<1.18){
   c=h.x<.16?vec3(.14,.113,.08):vec3(.89,.59,.29);
   if(fract((h.x+.046)*2.3)<.31 && abs(h.y-.45)<.145)c=vec3(.024,.026,.024);
   c*=.84+.12*band(h*.84)+.08*cos(h.y*48.);
   c*=.44+.56*smoothstep(.0,.21,min(h.y,.88-h.y));
   if(abs(h.x+.58)<.115&&h.y<.53)c*=.12;
 }
 if(h.y>.76&&h.y<1.21&&h.x>-.55-(1.21-h.y)*1.8&&h.x<.55+(1.21-h.y)*1.8)
 c=h.y<roof-.058?vec3(.14,.113,.08):vec3(.018,.022,.023);
 for(int j=0;j<10;j++){
    float k=float(j);
    float a=siteHash(vec2(k,8.));
    float scale=.87+1.56*a;
    vec2 st=(h-vec2((j<4?1.82:-2.13)+(j<4?1.:-1.)*3.*siteHash(vec2(k,34.)),.0))/scale;
    if(abs(st.x)<.5&&st.y>0.&&st.y<1.){
      vec4 tree=stand(deciduous,st+vec2(.5,0),floor(15.99*a),46./iResolution.y/scale);
      c=mix(c,tree.rgb*vec3(.22,.19,.099)+.012,tree.a);
    }
 }
 float ground=-.018+.013*band(vec2(x*.53-offset,.5))+.002*band(vec2(x*8.-offset,.36));
 ground+=.002*band(vec2(x*63.,.2));
 if(y<ground){
   float z=2.1/(.005-y);
   float ripple=band(v*vec2(9.,5.)+vec2(.17*iTime,0.));
   z*=1.+.071*ripple;
   vec2 p=vec2(z*x+iTime*.34+2.2*shotProgress,z);
   vec2 furrow=vec2(p.x+.29*p.y,p.y);
   float swath=band(furrow*vec2(.018,.009))+.53*band(p*.063);
   swath+=.083*sin(furrow.x*5.+.77*ripple);
   float g=band(p*.26+vec2(.027*iTime,0.))+.58*band(p*.81);
   float light=smoothstep(-.18,.19,swath+.08*band(p*.024)+x*.33);
   c=(vec3(.046,.037,.016)+vec3(.34,.19,.054)*light)*max(.03,.78+g*1.21+swath*.53);
   // Wind-flattened heads of wheat catch the last stripe of direct sun.
   float heads=band(vec2(p.x*1.74-y*14.+.034*iTime,p.y*.21)+.085*g);
   float tips=smoothstep(.11,.42,heads+.12*siteHash(floor(p*11.)));
   c=c*(.84+.54*heads)+gold*tips*(.07+light*.22);
   c+=vec3(.074,.098,.093)*smoothstep(30.,121.,z)*hazeGain;
 }
 return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float slide=shotProgress;
 vec2 v=uv*.682+vec2(.11-.16*slide,.137+.073*slide);
 if(shotIndex==1)v=uv*.33+vec2(.285-.11*slide,.022+.017*slide);
 if(shotIndex==2)v=uv*.71+vec2(-.22-.145*slide,.134+.079*slide);
 if(shotIndex==3)v=uv*.66+vec2(-.123+.331*slide,.23-.047*slide);
 float r=siteHash(fragCoord);
 vec3 c=storm(v,r);
 if(v.y<.066)c=prairie(v,c);
 if(v.y<-.019){
   // Loose awns and stems silhouetted against the sunlit crop.
   vec2 q=v*vec2(398.,105.);
   q.x+=q.y*.93+.32*sin(1.31*iTime+v.x*17.);
   vec2 id=floor(q);
   float seed=siteHash(id);
   float stem=abs(fract(q.x)-.49-.48*(seed-.5)*fract(q.y));
   float chaff=(1.-smoothstep(.012,.21,stem))*smoothstep(.04,.59,fract(q.y))*smoothstep(.52,.89,seed);
   c=mix(c,vec3(.016,.009,.003)+c*vec3(1.52,1.29,.87)*siteHash(id+.25),chaff);
 }
 float clearing=smoothstep(20.,29.,filmTime);
 c*=mix(vec3(.96,1.,1.04),vec3(1.21,1.08,.92),clearing);
 c*=.91-.145*dot(uv,uv);
 c=c*(2.51*c+.03)/(c*(2.43*c+.59)+.14);
 fragColor=vec4(pow(clamp(c,0.,1.),vec3(.48))+.013*(r-.5),1.);
}




