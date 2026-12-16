shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D scales : source_color, filter_linear_mipmap_anisotropic;
uniform bool gold = true;
uniform bool joyful = true;
uniform float beat = 0.0;

float spot(vec2 xy,vec2 ctr,vec2 r) {
	float d = length((xy-ctr)/r);
	return 1.0-smoothstep(0.975,1.025,d);
}

float stroke(vec2 point,vec2 center,float half_width,float slope,float curvature,float weight) {
	vec2 pt = point - center;
	float x = clamp(pt.x/half_width,-1.0,1.0);
	float dist = length(pt-vec2(x*half_width,slope*x+curvature*x*x));
	return 1.0 - smoothstep(weight-0.8,weight+0.9,dist+abs(x)*weight*0.45);
}

void fragment(){
	vec3 body = texture(scales, UV).rgb;
	vec2 pos = UV * (gold ? vec2(718.,504.) : vec2(614.,370.));
	vec2 eye = gold ? vec2(611.,247.) : vec2(527.,144.);
	vec2 p = (pos-eye)/(gold ? 1.0 : 0.91);
	vec3 dark = gold ? vec3(0.21,0.058,0.033) : vec3(0.027,0.081,0.16);
	vec3 blush = gold ? vec3(1.,0.37,0.22) : vec3(1.,0.55,0.59);
	vec3 cream = vec3(1.,0.99,0.9);
	vec3 water = vec3(0.48,0.9,1.);
	vec3 skin = gold ? vec3(1.0,0.574,0.092) : vec3(0.365,0.685,0.936);
	skin = mix(skin, gold ? vec3(1.,0.765,0.362) : vec3(0.71,0.886,0.98),smoothstep(-45.,96.,p.y));
	// The eyebrow and cheek follow the mesh in UV space even as the fins move.
	vec2 brow = p - (gold ? vec2(-15.,-60.) : vec2(-18.,-59.));
	float remove_brow = 1.0-smoothstep(.87,1.0,length((brow+vec2(0.,brow.x*0.28))/vec2(41.,18.)));
	body = mix(body,skin,remove_brow);
	vec2 m = gold ? vec2(677.,305.) : vec2(580.,197.);
	vec2 q = (pos-m)/(gold ? 1.0 : .91);
	body = mix(body,skin,1.-smoothstep(.8,1.,length((q-vec2(4.,6.))/vec2(40.,20.))));
	float cheek = 1.-smoothstep(.15,1.,length((p+vec2(39.,-40.))/vec2(33.,17.)));
	body = mix(body,blush,cheek*(joyful ? .88 : .38));
	float b = 0.5+0.5*sin(beat);
	if (joyful) {
		// Raised cheeks, closed crescent eyes and an open smile with a moving jaw.
		body = mix(body,skin,1.0-smoothstep(.88,1.0,length(p/vec2(54.,53.))));
		body = mix(body,dark,stroke(p,vec2(-11.,-46.-3.*b),23.,-6.,9.,4.6));
		body = mix(body,dark,stroke(p,vec2(2.,-7.-2.*b),32.,-1.,22.,8.));
		for(int i=0;i<3;i++){
			body = mix(body,cream,stroke(p,vec2(-49.+float(i)*10.,40.),2.,-4.,0.,1.8)*0.68);
		}
		float x = (q.x+3.)/30.;
		float h = max(0.0,1.0-x*x);
		float top = -6.+4.*x+6.*h;
		float base = top+(24.+6.*b)*h;
		float opening = smoothstep(top-1.6,top+1.,q.y)*(1.-smoothstep(base-1.,base+1.,q.y))*smoothstep(0.,0.12,h);
		vec3 mouth = mix(dark,vec3(.92,.25,.33),spot(q,vec2(-10.,29.+5.*b),vec2(22.,15.)));
		body = mix(body,mouth,opening);
		body = mix(body,dark,stroke(q,vec2(-3.,0.),29.,4.,-6.,3.6));
	} else {
		// Turn the brow up toward the nose, fill the lower eye and drop the lips.
		body = mix(body,dark,stroke(p,vec2(-12.,-57.+b*2.),25.,-13.,-3.,5.5));
		vec2 eye_uv = (eye+(p+vec2(8.,-4.))*(gold ? .869 : .783))/(gold ? vec2(718.,504.) : vec2(614.,370.));
		body = mix(body,texture(scales,eye_uv).rgb,1.-smoothstep(.89,1.,length((p+vec2(6.,-1.))/vec2(56.,53.))));
		float lens = spot(p,vec2(-8.,4.),vec2(45.,43.));
		body = mix(body,water,lens*smoothstep(20.+3.*b,35.+3.*b,p.y)*.88);
		body = mix(body,cream,spot(p,vec2(5.,-4.),vec2(7.8)));
		body = mix(body,cream,spot(p,vec2(22.,10.),vec2(4.6)));
		body = mix(body,water,spot(p,vec2(-28.,37.),vec2(8.,7.+b*3.)));
		body = mix(body,cream,spot(p,vec2(-31.,35.),vec2(3.)));
		body = mix(body,dark,stroke(q,vec2(0.,2.+b),23.,-2.,12.,4.6));
		body = mix(body,cream,stroke(q,vec2(-1.,12.+b),12.,0.,3.,2.)*.6);
	}
	ALBEDO = body;
}
