// Single-pass GLES 2.0 / Mali-400 optimized solar shine, dazzle, subtle sun rays, and tone grade.
// Runs inside the final blit pass (0 extra FBOs, 0 extra draw calls).
// u_params[0].x = tan(fov_y * 0.5)
// u_params[0].y = sun visibility (1.0 clear sky .. 0.15 heavy rain)

void main() {
    vec4 base = screen_color(v_uv);
    vec3 col = base.rgb;

    vec3 sun = normalize(u_sun + vec3(0.0, 0.0001, 0.0));
    vec3 fwd = normalize(u_camera_dir + vec3(0.0, 0.0, -0.0001));
    float depth = dot(sun, fwd);
    float elev = smoothstep(-0.04, 0.14, sun.y);
    float facing = smoothstep(0.15, 0.55, depth);
    float vis = u_params[0].y * (1.0 - clamp(u_underwater, 0.0, 1.0));
    float strength = elev * facing * vis;

    if (strength > 0.002) {
        float aspect = u_resolution.x / max(u_resolution.y, 1.0);
        float tan_hf = max(u_params[0].x, 0.15);
        vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0));
        vec3 up = cross(right, fwd);
        vec2 sun_uv = vec2(
            0.5 + 0.5 * (dot(sun, right) / depth) / (tan_hf * aspect),
            0.5 + 0.5 * (dot(sun, up) / depth) / tan_hf
        );

        vec2 ad = vec2((v_uv.x - sun_uv.x) * aspect, v_uv.y - sun_uv.y);
        float dist = length(ad);

        // 1 occlusion tap at the sun center so solid terrain/buildings block the dazzle.
        float in_x = step(0.0, sun_uv.x) * step(sun_uv.x, 1.0);
        float in_y = step(0.0, sun_uv.y) * step(sun_uv.y, 1.0);
        float on_screen = in_x * in_y;
        vec3 s_col = screen_color(sun_uv).rgb;
        float s_lum = max(s_col.r, max(s_col.g, s_col.b));
        float sun_open = smoothstep(0.58, 0.85, s_lum) * on_screen;
        float edge_fade = smoothstep(-0.35, 0.05, sun_uv.x) * smoothstep(1.35, 0.95, sun_uv.x)
                        * smoothstep(-0.35, 0.05, sun_uv.y) * smoothstep(1.35, 0.95, sun_uv.y);

        // Strong radiant solar glare + wide atmospheric bloom + subtle screen dazzle.
        float core_glare = exp(-dist * 4.8) * 0.72 * sun_open;
        float wide_bloom = exp(-dist * 1.45) * 0.34 * (0.30 + 0.70 * sun_open);
        float dazzle = 0.11 * facing * sun_open * edge_fade;

        // Subtle rotating angular rays.
        float ang = atan(ad.y, ad.x);
        float ray_a = 0.5 + 0.5 * cos(ang * 6.0 + u_time * 0.10);
        float ray_b = 0.5 + 0.5 * cos(ang * 10.0 - u_time * 0.07 + 1.1);
        float star = ray_a * ray_a * 0.65 + ray_b * ray_b * 0.35;
        float radial_rays = star * exp(-dist * 2.5) * 0.16 * (0.30 + 0.70 * sun_open);

        // 6-tap constant-bound crepuscular shafts marching toward the sun.
        vec2 step_uv = (sun_uv - v_uv) * (0.42 / 6.0);
        vec2 tap_uv = v_uv;
        float shaft = 0.0;
        float decay = 1.0;
        for (int i = 0; i < 6; i++) {
            tap_uv += step_uv;
            vec3 c = screen_color(tap_uv).rgb;
            float hi = max(c.r, max(c.g, c.b));
            shaft += smoothstep(0.68, 0.96, hi) * decay;
            decay *= 0.82;
        }
        shaft = shaft * (0.22 / 4.0) * exp(-dist * 1.35);

        // Warmer tint at sunrise/sunset, blazing warm-white daylight near noon.
        float warm = 1.0 - smoothstep(0.08, 0.48, sun.y);
        vec3 sun_tint = mix(vec3(1.0, 0.96, 0.85), vec3(1.0, 0.68, 0.36), warm);
        float total = (core_glare + wide_bloom + dazzle + radial_rays + shaft) * strength * edge_fade;
        col += sun_tint * total;
    }

    // Inline tone grade matching post.tone(1.03, 1.08, 1.04, 0.14) + soft-knee highlight rolloff.
    col *= 1.03;
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(vec3(luma), col, 1.08);
    col = (col - 0.5) * 1.04 + 0.5;
    vec2 vc = v_uv - 0.5;
    float vig = 1.0 - dot(vc, vc) * (0.14 * 1.6);
    col *= clamp(vig, 0.72, 1.0);
    col = max(col, vec3(0.0));
    col = col / (vec3(1.0) + max(col - vec3(0.82), vec3(0.0)) * 0.48);
    gl_FragColor = vec4(clamp(col, 0.0, 1.0), base.a);
}
