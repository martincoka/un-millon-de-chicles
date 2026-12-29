shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float detail = 1.0;
uniform vec3 pl = vec3(0.0,-99.0,0.0);
varying float hh; varying vec3 cc; varying vec3 lp;
float h1(vec3 p){ return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float n3(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){
	hh = VERTEX.y; cc = pow(COLOR.rgb, vec3(1.55));
	vec3 o = MODEL_MATRIX[3].xyz; lp = VERTEX + fract(o)*9.0;
	float d = distance(o.xz, pl.xz);
	float sq = 1.0 - smoothstep(0.25,0.75,d);
	VERTEX.y *= 1.0-0.55*sq; VERTEX.xz *= 1.0+0.25*sq;
	VERTEX.x += sin(TIME*2.0+o.x*3.0+o.z*2.0)*0.012*max(VERTEX.y,0.0);
}
void fragment(){
	float ao = smoothstep(-0.35,0.62,hh);
	float f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.5);
	float dist = length(VERTEX);
	float near = 1.0-smoothstep(4.0,9.0,dist);
	float k = 0.5;
	if(near>0.01){ // pliegues de chicle mascado, solo de cerca
		vec3 q=lp*4.2; float e=0.12; k=n3(q);
		vec3 g=vec3(n3(q+vec3(e,0,0))-k,n3(q+vec3(0,e,0))-k,n3(q+vec3(0,0,e))-k)/e;
		NORMAL=normalize(NORMAL-g*0.20*near*detail);
	}
	ALBEDO = mix(cc*cc*0.55, cc, ao)*mix(1.0,0.82+0.36*k,near);
	EMISSION = cc*(0.04+0.13*f)*ao;
	BACKLIGHT = cc*cc*0.22*ao;
	ROUGHNESS = mix(0.32,0.24+0.22*k,near); SPECULAR = 0.55;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	CLEARCOAT = 0.35; CLEARCOAT_ROUGHNESS = 0.12;
#endif
}
