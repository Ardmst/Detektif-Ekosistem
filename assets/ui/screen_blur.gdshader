shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 5.0) = 2.4;
uniform vec4 dim_color : source_color = vec4(0.03, 0.04, 0.06, 0.62);

void fragment() {
	vec4 bg = textureLod(screen_texture, SCREEN_UV, blur_amount);
	COLOR = mix(bg, vec4(dim_color.rgb, 1.0), dim_color.a);
}
