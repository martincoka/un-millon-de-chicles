shader_type spatial;
uniform vec4 a : source_color; uniform vec4 b : source_color; uniform float land = 0.0;
varying vec3 q;
float h(vec3 p){ return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float n(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ q=VERTEX; }
void fragment(){
	float v=n(q*2.6+3.0)*0.6+n(q*6.0)*0.28+n(q*14.0)*0.12;
	float k=mix(v,smoothstep(0.50,0.53,v),land);
	vec3 c=mix(a.rgb,b.rgb,k);
	if(land>0.5){ float cl=smoothstep(0.55,0.68,n(q*3.4+vec3(TIME*0.03,9.0,0.0))*0.6+n(q*9.0)*0.4); c=mix(c,vec3(1.0),cl*0.85); c=mix(c,vec3(1.0),smoothstep(0.82,0.9,abs(q.y))); }
	ALBEDO=c; EMISSION=c*0.22; ROUGHNESS=mix(0.8,mix(0.35,0.9,k),land);
}
