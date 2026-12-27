shader_type sky;
uniform bool dark = false;
uniform vec3 sun = vec3(0.65,0.5,-0.57);
float hash(vec2 p){
 vec3 r=fract(p.xyx*vec3(.1231,.1211,.0921));
 r+=dot(r,r.yzx+33.33);
 return fract((r.x+r.y)*r.z);
}
float noise(vec2 p){
 vec2 f=fract(p); f=f*f*(3.-2.*f); vec2 i=floor(p);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float turbulence(vec2 p){
 float h=0.;
 for(int i=0;i<5;i++){
  h+=noise(p)*exp2(-float(i)-1.);
  p=mat2(vec2(1.71,1.1),vec2(-1.1,1.71))*p+9.47;
 }
 return h;
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(.0,d.y);
 vec3 light=normalize(sun);
 float a=length(d-light);
 float clouds=turbulence(d.xz/(h+.105)*1.45);
 vec3 c;
 if(dark){
  vec2 p=d.xz/(h+.77);
  float neb=turbulence(p*5.7);
  float belt=exp(-abs(p.x+.41*p.y+.23+.31*(neb-.5))*11.);
  c=mix(vec3(.054,.102,.164),vec3(.003,.008,.035),smoothstep(.0,.68,h));
  c+=mix(vec3(.02,.2,.39),vec3(.36,.085,.19),neb)*pow(neb,2.)*belt;
  vec2 s=p*507.;
  c+=step(.992,hash(floor(s)))*(1.-smoothstep(.04,.44,length(fract(s)-.5)))*vec3(2.,2.3,3.)*smoothstep(.03,.29,h);
  c+=vec3(.23,.36,.51)*exp(-a*11.);
  c+=vec3(1.45,1.72,2.)*(1.-smoothstep(.045,.047,a))*(.6+turbulence(d.xy*63.));
  c=mix(c,vec3(.055,.078,.121),.47*smoothstep(.43,.69,clouds));
 }else{
  c=mix(vec3(.86,.83,.76),vec3(.045,.241,.614),pow(h,.45));
  c+=vec3(.48,.43,.32)*exp(-a*3.4);
  c=mix(c,mix(vec3(.43,.58,.68),vec3(1.2,1.22,1.16),clouds),.82*smoothstep(.42,.64,clouds));
  c+=vec3(1.,.75,.41)*(.023/(a*a+.004)+5.*(1.-smoothstep(.019,.023,a)));
 }
 COLOR=c;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 COLOR=dark ? pow(c,vec3(.66)) : pow(c,vec3(.91))*.84;
 #endif
}
