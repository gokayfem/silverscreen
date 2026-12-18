float gn(vec2 p){
 vec2 f=fract(p),i=floor(p);
 float a=siteHash(i),b=siteHash(i+vec2(1,0)),c=siteHash(i+vec2(0,1)),d=siteHash(i+1.);
 return a+(b-a)*f.x+(c-a)*f.y+min(f.x,f.y)*(a-b-c+d);
}
float gf(vec2 p){
 float r=0.,a=.53;
 for(int k=0;k<7;k++){r+=a*gn(p);p=mat2(1.89,.96,-.96,1.89)*p+.33;a*=.51;}
 return r;
}
float joint(vec2 p){
 float x=gn(p)-.47;
 return abs(x)*.8+.16*smoothstep(-.028,.035,x)-.062*exp(-80.*abs(x));
}
float face(vec2 p){
 // Intersecting sets of tilted exfoliation slabs
 float shear=gn(p*vec2(2.5,1.6));
 p.x+=.095*p.y+.065*shear;
 p.y-=.22*p.x;
 p+=.012*gn(p*11.)+.003*gn(p*39.)+.001*gn(p*145.);
 float slab=joint(p*vec2(2.9,1.63)+.7);
 float crust=joint(vec2(p.x+.35*p.y,p.y-.28*p.x)*vec2(4.2,4.9)+.64);
 
 return .46*slab+.25*crust+.135*joint(p*vec2(11,6)+.17)+
 .046*joint(p*vec2(36,17)+.12)+.014*joint(p*vec2(9,36))+.012*joint(p*vec2(78,33));
}
float lineDist(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;
 return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void biv(inout vec3 c,vec2 p,float w,float id){
 p.y+=.066*p.x;
 float shade=length((p+vec2(.18,-.104))*vec2(1.,1.6));
 c*=.31+.69*smoothstep(.39,.78,shade);
 vec2 anchor=vec2(-.39,.99);
 c=mix(c,vec3(.08,.07,.06),1.-smoothstep(.025,.025+w,length(p-anchor)));
 float d=lineDist(p,anchor,vec2(-.65,12));
 d=min(d,lineDist(p,anchor,vec2(.21,6)));
 d=min(d,lineDist(p,anchor,vec2(.51,.0)));
 d=min(d,lineDist(p,anchor,vec2(-.54,.0)));
 float cable=abs(p.x+.42+.09*sin(p.y*1.52+.53*iTime+id)-.02*p.y);
 if(p.y<.52)d=min(d,cable);
 c=mix(c,vec3(.075,.073,.066),1.-smoothstep(.003,.003+w,d));
 float x=p.x+.04;
 float top=.57-.19*x-.31*pow(abs(x*1.82),2.5);
 float bottom=.016*x*x+.019*sin(12.*x);
 float fold=sin(x*28.+p.y*15.)+.46*sin(x*51.-p.y*40.);
 float edge=max(max(abs(x+.12*p.y)-.51+.16*p.y,p.y-top-.009*fold),bottom-p.y);
 float rib=abs(x+.31-.42*(.55-p.y));
 vec3 orange=mix(vec3(.34,.092,.042),vec3(1.03,.42,.084),smoothstep(-.29,-.14,x-.34*p.y));
 orange*=.81+.048*sin(19.*atan(p.y-.54,x+.06))+.05*fold+.1*gn(p*45.)-.27*exp(-rib*55.);
 orange+=vec3(.21,.22,.11)*(1.-smoothstep(.02,.4,abs(top-p.y)*6.));
 float lamp=smoothstep(8.+8.*id,9.+8.*id,filmTime);
 orange+=lamp*vec3(1.36,.66,.13)*exp(-5.*length(p-vec2(.11,.19)));
 float seam=abs(x-.24+.26*p.y);
 orange*=1.-.42*exp(-seam*84.)-.4*exp(-abs(p.y-.071)*72.);
 orange+=vec3(.048,.048,.056);
 c=mix(c,orange,1.-smoothstep(0.,w,edge));
 vec2 gear=p+vec2(.39+.039*sin(3.1*filmTime+id),.144+.087*id);
 float bag=length(gear*vec2(1.95,1.));
 c=mix(c,vec3(.12,.132,.13)+vec3(.23,.156,.046)*smoothstep(-.033,.05,gear.x)*(.72+.27*cos(gear.y*69.)),1.-smoothstep(.135,.135+w,bag));
 float frame=lineDist(p,vec2(-.57,0),vec2(.51,0));
 c=mix(c,vec3(.046,.039,.032),1.-smoothstep(.038,.038+w,frame));
 c=mix(c,vec3(.86,.66,.35),1.-smoothstep(.005,.005+w,abs(p.y-.027)+max(0.,abs(p.x)-.54)));
 d=min(lineDist(p,anchor,vec2(.19,0)),lineDist(p,anchor,vec2(-.56,0)));
 c=mix(c,vec3(.08,.04,.015),1.-smoothstep(.004,.004+w,d));
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 uv=(fragCoord-.5*iResolution)/iResolution.y;
 float climb=shotProgress;
 vec2 center=vec2(.31-.18*climb,-.23+.11*climb);
 float frameScale=1.14-.11*climb;
 if(shotIndex==1){
  center=vec2(.089-.063*climb,-.111+.043*climb);
  frameScale=.31;
 }else if(shotIndex==2){
  center=vec2(-.011-.062*climb,-.027+.048*climb);
  frameScale=.245;
 }else if(shotIndex==3){
  center=vec2(.019+.235*climb,-.061+.18*climb);
  frameScale=.58+.73*climb;
 }
 vec2 p=uv*frameScale+center;
 vec2 s=p+iSeed*.43;
 vec2 shift=center*.29;
 s+=shift*(face(s)-.153);
 s=p+iSeed*.43+shift*(face(s)-.153);
 float border=.253-.194*p.y+.27*(gf(vec2(s.y*3.,3.2))-.5)+.038*(gf(s*19.)-.5)-p.x;
 vec3 c;
 if(border>0.){
 float h=face(s);
 vec2 e=vec2(.00145,0.);
 vec3 n=normalize(vec3(face(s-e)-face(s+e),face(s-e.yx)-face(s+e.yx),.0047));
 vec3 m=weatherRock(n,vec3(s,h*.37),2.2,1./iResolution.y,1.);
 vec3 l=normalize(vec3(.94,.53,.42));
 float sh=1.,ao=0.;
 float r=.002;
 for(int i=0;i<17;i++){
 float dh=face(s+l.xy*r)-h;
 sh=min(sh,smoothstep(-.4,.35,.82-dh/r));
 ao+=clamp(dh/r,-1.,1.)*.039;
 r*=1.37;
 }
 float f=gf(s*vec2(13.,4.)+h*.9);
 float dark=gf(s*vec2(46,5)+gf(s*7.)*.83);
 vec3 minr=mix(vec3(.27,.25,.23),vec3(.76,.695,.585),smoothstep(.2,.8,f));
 minr*=.58+.73*m.r+.4*(dark-.5)+.18*(gn(s*280.)-.5);
 vec3 chips=grains(s*vec2(.82,.51)+h*.031,.7/iResolution.y);
 float rain=gf(s*vec2(52.,2.)+gf(s*vec2(11.,2.))*.31);
 float stain=smoothstep(.49,.68,rain+.13*(chips.r-.42));
 float quartz=smoothstep(.66,.78,gf(s*vec2(19.,68.))+.19*(chips.r-.43));
 minr=mix(minr,minr*vec3(.62,.65,.68),stain);
 minr*=.79+.44*chips.r;
 minr+=vec3(.145,.142,.127)*quartz;
 minr=mix(minr,vec3(dot(minr,vec3(.3,.6,.1))),.43);
 c=minr*(vec3(.396,.456,.535)*(.82+.32*n.y+.18*n.z)*clamp(.98-ao,.25,1.2)
 +vec3(1.16,.943,.706)*sh*pow(max(0.,dot(n,l)),.73));
 c+=vec3(.064,.077,.096)*hazeGain*(.75-p.y);
 // Warm reflected light on concave walls and a restrained specular lobe
 c+=minr*vec3(.108,.084,.061)*(1.-sh)*max(0.,-n.x);
 c+=vec3(.083,.075,.064)*sh*pow(max(0.,dot(n,normalize(l+vec3(0,0,1)))),17.);
 c*=1.-.105*smoothstep(.41,.61,gf(s*1.8+vec2(.021*iTime,0.)));
 float oxide=gf(s*vec2(21.,3.)+h*.15);
  c*=mix(vec3(.87,.91,.98),vec3(1.08,.995,.868),smoothstep(.25,.75,oxide));
  c+=vec3(.104,.051,.009)*sh*max(.0,dot(n,l));
  c+=vec3(.067,.058,.041)*smoothstep(.59,.74,chips.g)*sh;
  c+=vec3(.036,.047,.064)*(1.-sh)*smoothstep(-.7,.86,n.y);
 c/=1.+.32*max(c-.72,vec3(0.));
 if(iDebug==1)c=.5+.5*n;
 if(iDebug==2)c=vec3(sh);
 float px=.69*frameScale/iResolution.y;
 biv(c,(p-vec2(.052,-.104))/.077,px/.077,0.);
 biv(c,(p-vec2(-.056,-.018))/.065,px/.065,1.);
 }else{
 vec3 sky=mix(vec3(.67,.766,.84),vec3(.99,.908,.798),smoothstep(-.37,.42,uv.y+.19*uv.x));
 c=sky;
 for(int k=0;k<5;k++){
 float j=float(k);
 vec2 q=uv+vec2(8.23*j+iSeed,.0)+.045*j*center;
 float y=.293-.154*j+(.42-.17*j+.44*sin(4.*j))*(uv.x-.67)+.55*(gf(vec2(q.x*2.,9.17))-.5);
 float z=y-q.y;
 vec2 cr=q+vec2(.067,.014)*gf(q*4.)+.011*gf(q*27.);
 cr.x+=z*(.13*sin(j*3.9)+.12*gn(q*4.));
 float tex=gf(vec2(cr.x*21.+cr.y*6.*sin(2.*j),cr.y*8.))+.29*(gf(cr*68.)-.5);
 if(z>0.){
 vec3 stone=vec3(.149,.22,.29)+vec3(.42,.38,.304)*smoothstep(.46,.76,tex-.26*z);
 float slope=gf(cr*vec2(54.,21.));
 float snow=smoothstep(.55,.66,slope-.51*z+.17*(tex-.38)-.11*j);
 stone=mix(stone,sky*.86,.41*snow);
 stone*=.73+.48*slope+.23*(gn(cr*251.)-.5);
 float fog=1.-exp(-(.24+hazeGain*(1.26-.32*j+z*3.6+smoothstep(.33,.76,gf(q*vec2(4.,14.)+iTime*.013))*min(1.,z*6.)*1.12)));
 float strata=airPocket(vec3(q.xy*43.,j*23.),0.,3.3);
  float layer=smoothstep(.13,.85,strata)*exp(-abs(z-.135)*9.);
  fog=1.-(1.-fog)*exp(-hazeGain*(.112+.59*layer)*(1.-.11*j));
 c=mix(stone,sky,fog);
 }
 }
 }
 fragColor=vec4(c*(1.-.096*dot(uv,uv)),1.);
}



