// Square cloud cells. Density stays in a few flat steps so some
// blocks are thick, some are thin, and the rest of the sky stays open.
void main() {
    float cells = u_params.x;
    float steps = u_params.y;
    vec2 uv = (floor(v_uv * cells) + 0.5) / cells;
    vec4 tex = texture2D(u_texture, uv);
    float density = floor(tex.a * steps) / steps;
    gl_FragColor = vec4(v_color.rgb * tex.rgb, cloud_alpha(density) * v_color.a);
}
