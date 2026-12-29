shader_type sky;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<5;i++){ s+=a*n(p); p=p*2.03+17.0; a*=0.5; } return s; }
void sky(){
	float y=EYEDIR.y;
	vec3 c=mix(vec3(0.62,0.87,1.0),vec3(0.06,0.38,0.88),pow(clamp(y,0.0,1.0),0.55));
	c=mix(c,vec3(0.86,0.96,1.0),exp(-max(y,0.0)*14.0)*0.8);
	if(y<0.0) c=vec3(0.55,0.72,0.70);
	if(y>0.02 && !AT_CUBEMAP_PASS){
		vec2 p=EYEDIR.xz/(y+0.18)*1.15+TIME*0.006;
		float d=smoothstep(0.50,0.62,fbm(p)); float d2=smoothstep(0.50,0.72,fbm(p+vec2(0.10,0.16)));
		vec3 cl=mix(vec3(1.0),vec3(0.70,0.80,0.95),d2*0.75);
		c=mix(c,cl,d*smoothstep(0.02,0.14,y));
	}
	float s=max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
	c+=vec3(1.0,0.85,0.55)*(pow(s,900.0)*4.0+pow(s,14.0)*0.18);
	COLOR=c;
}
