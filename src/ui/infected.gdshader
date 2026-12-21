shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear;
void fragment() {
	vec3 original = textureLod(scene,SCREEN_UV,0.).rgb;
	float light = dot(original,vec3(.22,.7,.08));
	vec2 loc = UV*2.-1.;
	float edge = smoothstep(.40,1.56,length(loc));
	float pulse = .9+.1*sin(TIME*3.2);
	vec3 chilled = mix(vec3(light*.53,light*1.12+.034,light*.89+.018),original,.47);
	vec3 low = vec3(.016,.099,.077);
	chilled += low*(1.-smoothstep(.0,.47,light));
	COLOR = vec4(mix(chilled,vec3(.027,.083,.05),edge*.79*pulse),1.);
}
