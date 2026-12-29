shader_type spatial;
render_mode diffuse_burley;
uniform vec4 lo : source_color = vec4(0.07,0.32,0.13,1.0);
uniform vec4 hi : source_color = vec4(0.55,0.86,0.22,1.0);
varying vec3 v0; varying float tint;
float h(vec3 p){ return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float n(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; v0=w; tint=COLOR.r;
	VERTEX += NORMAL*(n(w*3.5)-0.5)*0.55;
	VERTEX.x += sin(TIME*1.4+w.x*0.5+w.z*0.7)*0.05;
}
void fragment(){
	vec3 N=(INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz;
	float k=n(v0*7.0)*0.55+n(v0*15.0)*0.45;
	float up=clamp(N.y*0.5+0.5,0.0,1.0);
	ALBEDO=mix(lo.rgb,hi.rgb,clamp(up*0.62+(k-0.5)*0.95,0.0,1.0));
	EMISSION=ALBEDO*0.10; ROUGHNESS=0.75; SPECULAR=0.2;
	NORMAL=normalize(NORMAL+(vec3(n(v0*13.0),n(v0*13.0+9.0),n(v0*13.0+17.0))-0.5)*1.3);
}
