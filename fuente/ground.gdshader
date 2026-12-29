shader_type spatial;
uniform sampler2D mask : filter_linear, repeat_disable, hint_default_white;
uniform vec4 rect; // x,z,w,d
uniform int kind = 0;
uniform vec4 ca : source_color; uniform vec4 cb : source_color; uniform vec4 joint : source_color;
varying vec3 wp;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float ln(float d,float w){ return 1.0-smoothstep(w,w+0.02,abs(d)); }
void fragment(){
	vec2 p=wp.xz; vec3 c; float rough=0.8; float j=0.0; vec2 bump=vec2(0.0);
	float gr=n(p*1.3)*0.5+n(p*5.0)*0.3+n(p*30.0)*0.2;
	if(kind==0){ // patio: pista pintada
		c=mix(ca.rgb,cb.rgb,gr);
		vec2 q=p; float inside=step(abs(q.x),8.5)*step(abs(q.y),10.0);
		c=mix(c, vec3(0.16,0.50,0.72)*(0.85+0.3*gr), inside);
		float r=length(q); float l=max(ln(r-2.4,0.05),max(ln(q.y,0.05)*inside, max(ln(abs(q.x)-8.5,0.05)*step(abs(q.y),10.05),ln(abs(q.y)-10.0,0.05)*step(abs(q.x),8.55))));
		l=max(l,ln(length(vec2(q.x,abs(q.y)-10.0))-3.6,0.05)*inside);
		c=mix(c,vec3(0.95),l*0.9);
	} else if(kind==3){ // avenida
		c=mix(ca.rgb,cb.rgb,gr); float ax=abs(p.x);
		float dash=step(0.45,fract(p.y/5.0));
		float l=max(ln(ax,0.09)*dash, ln(ax-15.5,0.09));
		float zb=0.0; for(int i=0;i<2;i++){ float zc=(i==0)?-67.0:-103.0; zb=max(zb,step(abs(p.y-zc),2.0)*step(ax,15.0)*step(0.5,fract(p.x/1.5))); }
		c=mix(c,vec3(0.93),max(l,zb)*0.9); rough=0.75;
	} else if(kind==4){ // campo
		float st=step(0.5,fract((p.y+143.0)/8.0)); c=mix(ca.rgb,cb.rgb,st*0.7+gr*0.5);
		vec2 q=vec2(p.x,p.y+143.0); float ay=abs(q.y),ax=abs(q.x); float in1=step(ax,22.08)*step(ay,26.08);
		float l=max(ln(ax-22.0,0.07)*step(ay,26.08),ln(ay-26.0,0.07)*step(ax,22.08));
		l=max(l,ln(q.y,0.07)*in1); l=max(l,ln(length(q)-5.0,0.07)); l=max(l,1.0-smoothstep(0.25,0.28,length(q)));
		l=max(l,ln(ax-9.0,0.07)*step(17.0,ay)*in1); l=max(l,ln(ay-17.0,0.07)*step(ax,9.05));
		c=mix(c,vec3(0.97),l*0.92); rough=0.9;
	} else if(kind==5){ // arena
		float rp=sin(p.x*3.0+n(p*0.7)*7.0+p.y*1.2)*0.5+0.5; c=mix(ca.rgb,cb.rgb,gr*0.7+rp*0.3); rough=0.95;
	} else {
		vec2 t = kind==1 ? vec2(1.6,0.8) : vec2(1.0,1.0);
		vec2 q=p/t; if(kind==1) q.x+=0.5*mod(floor(q.y),2.0);
		vec2 id=floor(q),f=fract(q); vec2 e=min(f,1.0-f)*t; float dd=min(e.x,e.y);
		j=1.0-smoothstep(0.012,0.035,dd); float v=h(id);
		c=mix(ca.rgb,cb.rgb,v*0.6+gr*0.3);
		if(kind==2){ float w=sin(p.x*0.55)*1.1+p.y; float s=step(0.5,fract(w/5.0)); c=mix(vec3(0.94,0.86,0.74),vec3(0.80,0.36,0.27),s)*(0.86+0.16*v+0.12*gr); }
		c=mix(c,joint.rgb,j*0.75);
		rough=0.55+0.25*gr;
	}
	vec2 uv=(p-rect.xy)/rect.zw;
	float inz=step(0.0,uv.x)*step(uv.x,1.0)*step(0.0,uv.y)*step(uv.y,1.0);
	float m=texture(mask,uv).r*inz; m+= (n(p*7.0)-0.5)*0.45*step(0.02,m);
	float goo=smoothstep(0.42,0.52,m);
	float edge=smoothstep(0.30,0.42,m)*(1.0-goo);
	c*=1.0-0.35*edge;
	vec3 g=mix(vec3(0.62,0.10,0.34),vec3(0.86,0.22,0.50),n(p*5.0));
	float hx=n(p*9.0+vec2(0.12,0.0))-n(p*9.0), hz=n(p*9.0+vec2(0.0,0.12))-n(p*9.0);
	ALBEDO=mix(c,g,goo); ROUGHNESS=mix(rough,0.28,goo); SPECULAR=mix(0.35,0.6,goo);
	vec3 nn=normalize(vec3(-hx*1.6*goo,1.0,-hz*1.6*goo)); NORMAL=normalize((VIEW_MATRIX*vec4(nn,0.0)).xyz);
}
