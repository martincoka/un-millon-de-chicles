shader_type spatial;
uniform float speed = 5.0; uniform float len = 10.0;
void fragment(){
	float v = UV.y*len - TIME*speed; float c = abs(UV.x-0.5);
	float ch = step(0.5, fract(v/1.2 + c*0.9)); float seam = step(0.94, fract(v/0.3));
	ALBEDO = mix(mix(vec3(0.05,0.045,0.07), vec3(0.10,0.09,0.13), ch), vec3(0.02), seam*0.7);
	ALBEDO = mix(ALBEDO, vec3(0.9,0.55,0.08), step(0.455,c)*step(c,0.475));
	ROUGHNESS = 0.7; SPECULAR = 0.3;
}
