shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D eddies : repeat_enable, filter_linear_mipmap;
uniform float seconds;
uniform float heat = 1.0;
uniform float churn = 1.0;
varying vec3 surface;
varying vec3 axis;
varying float turbulence;

float density(vec3 p, vec3 w, float lod) {
	return dot(w, vec3(textureLod(eddies,p.yz,lod).r,
		textureLod(eddies,p.zx,lod).r,textureLod(eddies,p.xy,lod).r));
}

void vertex(){
	vec3 weights = NORMAL*NORMAL;
	vec3 offset = fract(MODEL_MATRIX[3].xyz*.001 + vec3(float(INSTANCE_ID))*.375);
	vec3 p = VERTEX*.47 + vec3(.023,-.091,.038)*seconds*churn + offset;
	float n = density(p,weights,1.6);
	float m = density(p*2.43,weights,1.0);
	turbulence = n*.74+m*.26;
	VERTEX *= .64 + .77*turbulence;
	surface = p;
	axis = NORMAL;
}

void fragment(){
	vec3 d = normalize(axis);
	vec3 w = d*d;
	vec3 uv = surface*1.45 + .1*turbulence;
	float a = density(uv,w,0.);
	float b = density(uv*2.65+vec3(0.,-.16*seconds,.6),w,0.);
	float c = density(uv*5.8+.21*b,w,0.);
	float ridges = turbulence*.32+a*.33+b*.23+c*.12;
	float sun = dot(d,normalize(vec3(.32,.81,.47)))*.5+.5;
	float glow = heat + (ridges-.51)*1.94 - .20*d.y - .084*(1.-sun);
	vec3 soot = mix(vec3(.16,.12,.114),vec3(.63,.56,.50),
		clamp(.78*sun+1.35*(ridges-.54),0.,1.));
	vec3 col = mix(soot,vec3(.57,.154,.048),smoothstep(.21,.44,glow));
	col = mix(col,vec3(1.45,.28,.022),smoothstep(.40,.62,glow));
	col = mix(col,vec3(2.45,1.02,.084),smoothstep(.60,.83,glow));
	col = mix(col,vec3(3.,2.6,1.58),smoothstep(.76,1.12,glow));
	ALBEDO = col * (.78+.48*c);
}
