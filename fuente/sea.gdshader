shader_type spatial;
varying vec3 w;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 p=w.xz; float a=n(p*0.35+TIME*0.4)+n(p*0.8-TIME*0.3)*0.5;
	float fo=smoothstep(1.12,1.2,a);
	float dist=clamp((-w.z-268.0)/160.0,0.0,1.0);
	ALBEDO=mix(mix(vec3(0.05,0.62,0.68),vec3(0.03,0.28,0.55),dist),vec3(1.0),fo*0.7*(1.0-dist*0.7));
	ROUGHNESS=0.2; SPECULAR=0.6; NORMAL=normalize(NORMAL+vec3(n(p*1.7+TIME)-0.5,n(p*1.7-TIME)-0.5,0.0)*0.25);
}
