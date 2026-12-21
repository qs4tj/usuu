shader_type spatial;
render_mode unshaded;

uniform vec3 tint : source_color = vec3(1.0, 0.43, 0.035);
uniform sampler2D scuffs : repeat_enable, filter_linear_mipmap;
varying vec3 local_p;

void vertex(){
	local_p = VERTEX;
}

void fragment(){
	vec2 p = vec2(local_p.x*9.3, (0.018-local_p.y)*28.0);
	vec2 q = p + VIEW.xy*0.25;
	float radius = length(p);
	float grain = texture(scuffs, p*0.51).r;
	float edge = 0.65*smoothstep(0.76, 1.0, radius);
	float horizon = smoothstep(0.05,0.95,q.y + 0.18*q.x);
	float sky = smoothstep(0.06,0.15,-q.y + q.x*0.12);
	float shine = smoothstep(0.0, 0.07, abs(fract((q.x + q.y*0.42)*1.4)-0.5));
	vec3 amber = tint * (0.09+1.6*horizon+edge) * (grain*0.7+0.65);
	vec3 reflection = vec3(0.19,0.27,0.36)*sky*(1.0-radius*.75) + (1.0-shine)*sky*0.26;
	ALBEDO = amber+reflection;
}
