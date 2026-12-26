shader_type sky;

// The atlas is sampled in world space, including from every split-screen camera.
// R and G hold dust / gas masks, B holds square-root stellar intensity.
uniform sampler2D density : filter_linear, repeat_enable;
uniform sampler2D lunar_map : source_color, filter_linear, repeat_disable;
uniform vec3 to_moon;
uniform vec3 horizon_color;
uniform float haze;
uniform bool compatibility;

void sky() {
	vec3 d = EYEDIR;
	float elevation = asin(clamp(d.y,-1.,1.));
	float u = .5 + atan(d.z, d.x+.000001)/TAU;
	float v = clamp(.875 - elevation*(1.5/PI),.005,.992);
	vec3 field = textureLod(density,vec2(u,v),0.).rgb;
	float airmass = exp(-max(0.,d.y)*4.4);
	vec3 radiance = mix(vec3(.0038,.007,.018),horizon_color,airmass);
	float thin_air = smoothstep(-.017,.27,d.y);
	float opacity = mix(.19,1.,thin_air);
	vec3 filament = mix(vec3(.044,.067,.131),vec3(.107,.054,.148),smoothstep(.2,.76,field.g));
	radiance += (filament*field.r + vec3(.003,.009,.022)*field.g)*opacity;
	float mu = clamp(dot(d,to_moon),0.,1.);
	float stars = field.b*field.b;
	radiance += vec3(.76,.88,1.) * (stars*1.08) * thin_air * (1.-.94*pow(mu,44.));
	// Mie scattering halo with a narrow pearl rim.
	radiance += vec3(.74,.83,1.)*haze*(.034*pow(mu,14.)+.086*pow(mu,139.)+.105*pow(mu,640.));
	if (mu>.9965) {
		vec3 east = normalize(cross(to_moon,vec3(0.,1.,0.)));
		vec3 north = cross(east,to_moon);
		vec2 xy = vec2(dot(d,east),dot(d,north))/.050;
		float r2 = dot(xy,xy);
		vec3 n = normalize(vec3(xy,sqrt(max(0.,1.-r2))));
		vec2 lunar_uv = vec2(.5+atan(n.x,n.z+.00001)/TAU, .5-asin(n.y)/PI);
		vec3 albedo = texture(lunar_map,lunar_uv).rgb;
		float phase = max(0.,dot(n,normalize(vec3(.48,.23,.85))));
		vec3 lunar = vec3(.014,.024,.047)+vec3(.92,1.,1.04)*albedo*(.054+1.98*pow(phase,.45));
		radiance = mix(radiance,lunar,1.-smoothstep(.95,1.045,r2));
	}
	// The compatibility renderer takes sRGB sky color before its tone map.
	if (compatibility) {
		radiance = 1.055*pow(max(radiance,vec3(.0032)),vec3(1./2.4))-.055;
	}
	COLOR = mix(vec3(.003,.005,.01),radiance,smoothstep(-.25,-.014,d.y));
}
