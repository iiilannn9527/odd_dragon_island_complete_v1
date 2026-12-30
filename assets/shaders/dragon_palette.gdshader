shader_type canvas_item;

// Mask-based zero-redraw shiny palette swap shader
uniform vec4 target_primary : source_color = vec4(0.45, 0.78, 0.62, 1.0);
uniform vec4 target_accent  : source_color = vec4(0.25, 0.57, 0.42, 1.0);
uniform float swap_strength : hint_range(0.0, 1.0) = 0.0;
uniform float shimmer_speed = 2.5;
uniform bool enable_shiny_shimmer = false;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (tex.a < 0.01) {
        discard;
    }
    // Preserve bold dark outline (low luminance pixels stay untouched)
    float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
    vec3 col = tex.rgb;
    if (lum > 0.22 && swap_strength > 0.0) {
        vec3 mapped = mix(target_accent.rgb, target_primary.rgb, smoothstep(0.25, 0.85, lum));
        col = mix(col, mapped, swap_strength);
    }
    if (enable_shiny_shimmer && lum > 0.25) {
        float wave = 0.5 + 0.5 * sin(TIME * shimmer_speed + UV.x * 8.0 + UV.y * 6.0);
        col += vec3(0.08, 0.08, 0.05) * smoothstep(0.75, 1.0, wave);
    }
    COLOR = vec4(col, tex.a);
}
