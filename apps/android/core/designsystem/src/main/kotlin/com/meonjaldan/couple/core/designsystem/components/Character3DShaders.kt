package com.meonjaldan.couple.core.designsystem.components

/**
 * 원본 뷰어의 GLSL ES 3.00 셰이더.
 * iOS의 `Character3DShaders.swift`(Metal)와 같은 식을 쓰므로 함께 고친다.
 */
internal object Character3DShaders {
    const val CHARACTER_VERTEX = """#version 300 es
precision highp float;
layout(location=0) in vec3 pos;
layout(location=1) in vec3 norm;
layout(location=2) in vec4 props;
uniform vec3 rightV,upV,eyeV;
uniform float span,cat,tail;
uniform vec2 ear,gaze;
uniform vec4 press;
uniform int hair;
out vec3 N,P,base;
out vec4 M;
out float fibre;
flat out int part;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float frontY(float x,float z){
 float t=(z-333.)/141.;
 float r=sqrt(max(.05,1.-pow(abs(t),t>=0.?2.06:2.38)))*(1.-.096*t);
 return 1.+8.*t-148.*r*sqrt(max(.04,1.-pow(abs(x)/(172.*r),2.)));
}
float edgeZ(float d,float r){
 float a=r*(1.-.64*(1.-smoothstep(-10.,9.,d)));
 return 318.+11.65*a-1.6+(1.08-.52*a)*d;
}
float squeeze(vec2 xy) {
 vec2 d=xy-press.xy;
 float r=dot(d,d);
 float f=smoothstep(0.,25.,xy.y)*(1.-smoothstep(92.,139.,abs(xy.x)))*(1.-smoothstep(176.,211.,xy.y));
 return f*press.z*(37.*exp(-r/1360.)-6.*exp(-r/5700.));
}
void main(){
 vec3 p=pos,n=normalize(norm);
 int id=int(props.x+.5);
 base=p;M=props;part=id;
 fibre=hair==1?props.w:0.;
 if(id==4||id==5){
   float s=sign(p.x);
   vec2 pivot=mix(vec2(62.*s,435.),vec2(88.*s,448.),cat);
   float t=smoothstep(395.,480.,p.z);
   mat2 r=rot((s<0.?ear.x:ear.y)*t);
   p.xz=pivot+r*(p.xz-pivot);n.xz=r*n.xz;
 }
 if(id==16){p.y-=26.;p.x-=4.;p.z-=5.;}
 if(id==8){p.x-=sign(p.x)*smoothstep(-178.,-57.,p.y)*13.;}
 if(id==10){p.z-=1.9;}
 if(id==15){p.z=max(.2,p.z-3.*(1.-smoothstep(0.,44.,p.z)));}
 if(id==10){
   float f=smoothstep(137.,243.,p.x);
   mat2 r=rot(tail*f);
   p.xz=vec2(173.,42.)+r*(p.xz-vec2(173.,42.));n.xz=r*n.xz;
 }
 if(id==12){
   float dx=abs(p.x)-58.;
   p.x+=mix(gaze.x,-sign(p.x)*16.,press.w);
   float u=min(1.,abs(abs(p.x)-58.)/36.5);
   float r=.74*u*u-.08*u*u*u*u;
   float h=12.35*pow(max(0.,1.-pow(u,2.9)),1./2.9);
   float halfH=14.2*sqrt(max(0.,1.-dx*dx/(14.3*14.3)));
   float centerZ=317.3+gaze.y;
   p.z=mix(max(edgeZ(-h,r),centerZ-halfH),min(edgeZ(h,r),centerZ+halfH),props.z);
   p.y=frontY(p.x,p.z)-1.58;
 }
 if(id==15 && press.z>0.){
   vec2 q=p.xz;float f=1.-smoothstep(-203.,-151.,p.y);
   float h=squeeze(q);
   vec2 g=vec2(squeeze(q+vec2(.7,0.))-squeeze(q-vec2(.7,0.)),squeeze(q+vec2(0.,.7))-squeeze(q-vec2(0.,.7)))/1.4;
   p.y+=f*h;p.xz+=g*f*3.;
   n=normalize(n+vec3(g.x,0.,g.y)*f);
   p.z*=1.-.042*press.z;p.x*=1.+.017*press.z;
 }

 N=n;P=p;
 vec3 q=p-vec3(0.,0.,323.4-62.*max(0.,eyeV.z-.04));
 gl_Position=vec4(dot(rightV,q)*2./span,dot(upV,q)*2./span,-dot(eyeV,q)*.00132,1.);
}
"""

    const val CHARACTER_FRAGMENT = """#version 300 es
precision highp float;
precision highp int;
in vec3 N,P,base;
in vec4 M;
in float fibre;
flat in int part;
uniform vec3 eyeV;
uniform float cat;
uniform int hair;
uniform vec4 press;
out vec4 outColor;
float hash(vec3 p){
 p=fract(p*vec3(.1031,.103,.0973));p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float noise(vec3 p){
 vec3 i=floor(p),s=fract(p);s=s*s*(3.-2.*s);
 vec2 v=mix(vec2(hash(i),hash(i+vec3(0,0,1))),vec2(hash(i+vec3(1,0,0)),hash(i+vec3(1,0,1))),s.x);
 vec2 w=mix(vec2(hash(i+vec3(0,1,0)),hash(i+vec3(0,1,1))),vec2(hash(i+vec3(1,1,0)),hash(i+vec3(1,1,1))),s.x);
 vec2 r=mix(v,w,s.y);return mix(r.x,r.y,s.z);
}
float sat(float x){return clamp(x,0.,1.);}
void main(){
 vec3 n=normalize(N),view=normalize(eyeV);
 if(part==17&&dot(n,view)<0.)n=-n;
 float facing=sat(dot(n,view));
 float rim=pow(1.-facing,2.45);
 vec3 key=normalize(vec3(-.49,-.56,.82));
 float l=dot(n,key),f=dot(n,normalize(vec3(.85,-.62,.35)));
 float diff=.785+.182*l+.132*f+.084*n.z+.079*max(0.,n.y);
 float contact=mix(.59,1.,smoothstep(0.,19.,P.z));
 float ao=pow(clamp(M.y,.14,1.),.62);
 float micro=hash(floor(base*2.8))-.5;
 float nap=noise(base*.69)-.5;
 float fleck=nap*.069+micro*.049;
 float glint=pow(sat(dot(n,normalize(view+key))),22.);
 vec3 c;
 float opacity=1.;
 if(part==11){
   c=vec3(.925,.905,.88);
 }else if(part==12){
   c=vec3(.138,.122,.116);
 }else if(part==13){
   c=mix(vec3(.16,.135,.128),vec3(.19,.127,.1),cat)*diff+.15*glint+.038*rim;
 }else if(part==17){
   vec2 uv=M.zw;
   float row=floor((uv.y-15.)/58.+.5);
   vec2 gap=vec2(mod(uv.x+row*35.-16.+41.,82.)-41.,uv.y-15.-row*58.);
   float dotMask=1.-smoothstep(10.,13.6,length(gap)+nap*3.5);
   vec3 cotton=mix(vec3(.747,.852,.968),vec3(.357,.619,.916),dotMask*.88);
   float sky=.824+.127*n.z-.018*n.y+.073*max(0.,l);
   float body=1.-.27*exp(-abs(length(P.xy)-156.)/29.)*(1.-smoothstep(0.,198.,P.z));
   float lower=.60+.4*smoothstep(0.,29.,P.z);
   float shadow=1.-.22*(1.-smoothstep(8.,62.,length(vec2(abs(P.x)-125.,P.z-220.))))*(1.-smoothstep(-151.,-52.,P.y));
   c=cotton*sky*body*lower*shadow+fleck+.035*rim;
 }else{
   vec3 tint=mix(vec3(.33,.31,.307),vec3(.407,.345,.313),cat);
   float edge=part==4||part==5||part==3?.097:.40;
   if(part==5||part==4)tint=mix(tint,vec3(.365,.346,.375),smoothstep(4.14,4.85,M.x));
   if(part==14){edge=.055;tint*=.84;}
   if(part==15){tint=vec3(.961,.953,.938);edge=.058;diff=.858+.091*l+.058*f+.02*n.z;}
   if(part==16){tint=vec3(.475,.534,.94);edge=.089;diff=.91+.126*l+.1*f;}
   float cheek=.57+.43*max(0.,n.z+.25);
   float accent=edge*(.64*rim+.46*pow(1.-facing,1.4))*cheek;
   float seams=1.;
   if(part==1){
     if(base.y<0.)diff+=.056*smoothstep(.1,.85,-n.y);
     seams*=.60+.40*smoothstep(205.,270.,P.z);
   }
   if(part==6||part==7)seams*=.76+.24*smoothstep(196.,224.,-P.y);
   if(part==15){
      vec2 q=base.xz-press.xy;
      seams*=1.-.24*press.z*exp(-dot(q,q)/1120.)*(1.-smoothstep(-205.,-160.,P.y));
      seams*=1.-.065*exp(-abs(P.z-6.)/10.);
      contact=mix(.77,1.,smoothstep(0.,10.,P.z));
      fleck*=.7;
   }
   if(part==16)ao=.97+.03*ao;
   c=(tint*diff+vec3(accent)+fleck)*ao*seams*contact;
   if(hair==1){
      float v=hash(floor(base*1.36));
      c+=(M.z-.5)*.092+fibre*.026+v*.02;
      opacity=(.75-.48*fibre)*(.88+M.z*.1);
   }
 }
 outColor=vec4(c,opacity);
}
"""

    const val GROUND_VERTEX = """#version 300 es
uniform vec3 rightV,upV,eyeV;uniform float span;
out vec2 uv;out vec2 edge;
void main(){
 vec2 points[6]=vec2[6](vec2(-1.,-1.),vec2(1.,-1.),vec2(1.,1.),vec2(-1.,-1.),vec2(1.,1.),vec2(-1.,1.));
 uv=points[gl_VertexID]*460.;
 vec3 q=vec3(uv,-323.4+62.*max(0.,eyeV.z-.04));
 float x=dot(q,rightV),y=dot(q,upV)-dot(q.xy,eyeV.xy)*max(0.,.060-eyeV.z);
 edge=vec2(x,y)*2./span;gl_Position=vec4(edge,.99,1.);
}
"""

    const val GROUND_FRAGMENT = """#version 300 es
precision highp float;
in vec2 uv;in vec2 edge;out vec4 outColor;
uniform float cat;
float shadow(vec2 center,vec2 width){vec2 q=(uv-center)/width;return exp(-dot(q,q));}
void main(){
 float s=.34*shadow(vec2(0.,0.),vec2(256.,265.))+.12*shadow(vec2(0.,0.),vec2(295.,130.))+.36*shadow(vec2(0.,-171.),vec2(162.,36.));
 s+=.48*shadow(vec2(150.,-183.),vec2(60.,43.))+.48*shadow(vec2(-150.,-183.),vec2(60.,43.));
 s+=cat*.28*shadow(vec2(245.,-163.),vec2(79.,51.));
 outColor=vec4(.12,.07,.04,s*(1.-smoothstep(296.,400.,length(uv)))*(1.-smoothstep(.86,1.,abs(edge.x))));
}
"""
}
