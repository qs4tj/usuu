shader_type sky;

// Rotate the actual HDR sun onto the same azimuth as the shadow caster.
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform vec3 to_sun;
uniform float solar_u;
uniform float exposure;
uniform float air;

void sky() {
	vec3 d = EYEDIR;
	vec2 horizontal = to_sun.xz;
	float a = atan(horizontal.x*d.z-horizontal.y*d.x, dot(horizontal,d.xz)+0.000001);
	vec2 uv = vec2(solar_u+a/TAU, acos(clamp(d.y,-1.,1.))/PI);
	vec3 light = min(texture(panorama,uv).rgb*exposure,vec3(9.0));
	float luma = dot(light,vec3(.2126,.7152,.0722));
	// Keep cool scattering on the clear side, neutral whites on the cloud tops.
	light = max(mix(vec3(luma),light,1.22),vec3(.001));
	float mu = clamp(dot(d,to_sun),0.,1.);
	light += vec3(1.,.80,.55)*(.14*pow(mu,18.)+.28*pow(mu,420.));
	light += vec3(7.,6.6,5.9)*smoothstep(.999965,.999986,mu);
	float horizon = exp(-max(0.,d.y)*10.);
	light = mix(light,vec3(.54,.66,.79),horizon*air);
	light = mix(vec3(.14,.16,.18), light, smoothstep(-.18,.01,d.y));
	COLOR = light;
}
