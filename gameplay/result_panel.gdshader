shader_type canvas_item;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	if (COLOR.g < 0.5) {
		COLOR.rgb = mix(vec3(0.063,0.278,0.321),vec3(0.024,0.153,0.196),clamp(local_y/568.,0.,1.));
	}
}
