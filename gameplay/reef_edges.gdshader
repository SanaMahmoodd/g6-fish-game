shader_type canvas_item;
// Sample the same water/rock grid as movement. Round only the corners between
// cells, leaving the entire central swim lane open for the fish.
uniform sampler2D lanes : filter_nearest, repeat_disable;
uniform vec2 board_origin;
uniform vec2 step_size;
uniform vec4 rim : source_color;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float water(vec2 pos) {
	return texture(lanes, pos / vec2(textureSize(lanes, 0))).r;
}

void fragment() {
	vec2 p = (world - board_origin) / step_size;
	vec2 tile = floor(p) + 0.5;
	vec2 q = p - tile;
	vec2 a = tile + vec2(sign(q.x), 0.0);
	vec2 b = tile + vec2(0.0, sign(q.y));
	vec2 f = smoothstep(vec2(0.005), vec2(0.995), abs(q));
	float h = mix(mix(water(tile), water(a), f.x), mix(water(b), water(tile+sign(q)), f.x), f.y);
	vec4 data = texture(lanes, tile / vec2(textureSize(lanes, 0)));
	if ((data.g > 0.5 && q.x > 0.0) || (data.b > 0.5 && q.x < 0.0)) {
		h = min(h, 1.25 - 2.1 * abs(q.x));
	}
	// Organic banks stay clear of the central travel line.
	h += 0.085 * sin(p.x*4.9 + p.y*4.1) + 0.046 * cos(6.2*p.x-3.5*p.y);
	h += 0.022 * sin(p.x*7.4 - p.y*10.2);
	// Reuse the original fully open sand and rock swatches of each biome.
	vec2 atlas = vec2(16.0, 3.0);
	vec2 t = (fract(p) - 0.5) * 62.0 * TEXTURE_PIXEL_SIZE;
	vec3 sand = texture(TEXTURE, vec2(0.5, 0.5)/atlas + t).rgb;
	vec3 rock = texture(TEXTURE, vec2(15.5, 1.5)/atlas + t).rgb;
	vec3 base = mix(rock, sand, smoothstep(0.455, 0.56, h));
	base *= 0.7 + 0.30 * smoothstep(0.0, 0.43, abs(h - 0.5));
	base = mix(base, rim.rgb, (1.0 - smoothstep(0.0, 0.073, abs(h-0.49))) * 0.68);
	if (data.a < 0.5) {
		float radius = length(q);
		base = mix(base, rock, (1.0 - smoothstep(0.33, 0.46, radius)) * 0.86);
		base = mix(base, rim.rgb, (1.0 - smoothstep(0.0, 0.043, abs(radius - 0.4))) * 0.6);
	}
	vec2 uv = (p/vec2(textureSize(lanes,0)) - 0.5)*vec2(1.,0.64);
	float fade = smoothstep(0.07,0.62,length(uv));
	base = mix(base,vec3(0.22,0.81,0.9),0.09*(1.0-fade));
	base = mix(base,vec3(0.075,0.056,0.21),fade*0.26);
	COLOR = vec4(base,1.0);
}
