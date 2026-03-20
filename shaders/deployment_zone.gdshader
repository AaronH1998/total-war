shader_type spatial;
render_mode cull_disabled;
varying vec3 world_normal;
uniform vec3 color: source_color;

void vertex(){
    world_normal = normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz);
}
void fragment(){
    ALPHA = step(0.01, 1.0 - abs(dot(world_normal, vec3(0.0,1.0,0.0))));
	ALBEDO = color;
}