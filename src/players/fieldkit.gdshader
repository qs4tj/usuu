shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D fabric : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D abrasion : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool foreground = false;
uniform vec3 outfit = vec3(1.);
uniform vec3 gear = vec3(1.);
uniform vec3 finish = vec3(1.);
uniform vec3 infection = vec3(1.,.32,.08);
uniform vec3 insignia = vec3(1.);

void fragment(){
	float channel = floor(COLOR.a*8.);
	bool cloth = channel < 2. || channel == 5.;
	bool metal = channel == 2.;
	bool glass = channel == 4.;
	vec3 base = OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(.58)) : COLOR.rgb;
	if (channel == 0.) { base *= outfit; }
	if (channel == 1.) { base *= gear; }
	if (metal) { base *= finish; }
	if (channel == 5.) { base *= insignia; }
	vec2 coord = UV*vec2(1.6,1.3);
	float pattern = cloth ? texture(fabric,coord).r : texture(steel,coord).r;
	float grain = clamp(1.+(pattern-.72)*(cloth ? 1.35 : 1.22),.51,1.35);
	ALBEDO = base * grain;
	ROUGHNESS = glass ? .135 : clamp((cloth ? .84 : (metal ? .57 : .72))+(pattern-.72)*.55,.26,.94);
	METALLIC = metal ? .23 : (glass ? .48 : .025);
	NORMAL_MAP = cloth ? texture(weave,coord).rgb : texture(abrasion,coord).rgb;
	NORMAL_MAP_DEPTH = glass ? .03 : (cloth ? .53 : .32);
	if (foreground) {
		// Fill from above keeps the sight markings legible under indoor shadow.
		float facing = max(dot(NORMAL,normalize(vec3(-.32,.72,.56))),0.);
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		vec3 fill = (.29+.49*facing)*base*grain + (.036+.058*rim)*vec3(.86,.95,1.);
		EMISSION = OUTPUT_IS_SRGB ? fill : fill*.63;
	}
	if (channel == 7.) { EMISSION = infection * .54; }
	if (glass) {
		float f = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float sky = smoothstep(-.22,.33,reflect(-VIEW,NORMAL).y);
		EMISSION = mix(vec3(.019,.023,.026),vec3(.155,.139,.091),sky)+vec3(.26,.23,.19)*f;
	}
}
