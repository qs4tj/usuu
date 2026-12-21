shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex : repeat_enable,filter_linear;
uniform float offset = 0.0;
void fragment(){
	vec2 uv=vec2(UV.x*2.-1.,1.-UV.y);
	float t=TIME*1.4+offset;
	float heat=textureLod(noise_tex,vec2(uv.x*.13+t*.07,uv.y*.33-t*.36),2.8).r;
	float heat2=textureLod(noise_tex,vec2(uv.x*.21,uv.y*.24-t*.51),3.4).r;
	float w=abs(uv.x+uv.y*sin(t*4.+uv.y*5.)*.43+1.2*(heat-.64));
	float a=clamp((1.-uv.y*1.38-w*1.4)+(heat*heat2-.42)*2.7,0.,1.);
	ALBEDO=mix(vec3(1.,.086,.002),vec3(1.,.73,.19),pow(a,2.));
	ALBEDO *= 1.6;
	ALPHA=a*smoothstep(0.,.08,uv.y)*(1.-smoothstep(.66,1.,uv.y));
}
