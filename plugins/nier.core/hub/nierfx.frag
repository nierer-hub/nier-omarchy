#version 440
// Panel transition effect: RGB split + slice jitter (glitch) and a square-cell
// pixel dissolve where cells flatten, darken to ink and vanish.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float glitch;
    float dissolve;
    float cellSize;
    vec2 resolution;
    vec4 inkColor;
};
layout(binding = 1) uniform sampler2D source;

float hash(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 px = uv * resolution;
    float alpha = 1.0;
    float darken = 0.0;

    if (dissolve > 0.0) {
        vec2 cid = floor(px / cellSize);
        float h = hash(cid);
        // Sweep from right to left with randomness, like data being deleted.
        float thr = h * 0.55 + (1.0 - uv.x) * 0.45;
        float local = clamp((dissolve * 1.35 - thr) / 0.35, 0.0, 1.0);
        if (local >= 1.0) {
            fragColor = vec4(0.0);
            return;
        }
        // Flatten to the cell's centre colour, drift upward, darken, then fade.
        vec2 centre = (cid + 0.5) * cellSize / resolution;
        uv = mix(uv, centre, smoothstep(0.0, 0.3, local));
        uv.y -= local * local * 0.02;
        darken = smoothstep(0.1, 0.6, local);
        alpha = 1.0 - smoothstep(0.5, 1.0, local);
    }

    if (glitch > 0.0) {
        float frame = floor(time * 24.0);
        float slice = floor(uv.y * 18.0 + hash(vec2(frame, 3.0)) * 4.0);
        float s = hash(vec2(slice, frame));
        float shift = step(1.0 - glitch * 0.55, s) * (hash(vec2(slice, frame + 7.0)) - 0.5) * 0.14 * glitch;
        uv.x += shift;
    }

    vec4 c = texture(source, uv);
    if (glitch > 0.0) {
        float ca = 0.014 * glitch;
        vec4 r = texture(source, uv + vec2(ca, 0.0));
        vec4 b = texture(source, uv - vec2(ca, 0.0));
        c = vec4(r.r, c.g, b.b, max(c.a, max(r.a, b.a)));
        float n = hash(px * 0.37 + fract(time) * 50.0);
        c.rgb = mix(c.rgb, vec3(n) * c.a, glitch * 0.18);
    }

    c.rgb = mix(c.rgb, inkColor.rgb * c.a, darken);
    fragColor = c * alpha * qt_Opacity;
}
