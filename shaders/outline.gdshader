shader_type spatial;

uniform float outline_size = 0.02;
instance uniform vec4 outline_color : source_color = vec4(0.0,0.0,0.0,1.0);

render_mode unshaded, cull_front;

void vertex() {
    vec3 view_dir = normalize((MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz);
    VERTEX += NORMAL * outline_size;
}

void fragment() {
    ALBEDO = outline_color.rgb;
    ALPHA = outline_color.a;
}