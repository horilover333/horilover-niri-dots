#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    float aspect;
};

layout(binding = 1) uniform sampler2D src;

void main() {
    vec2 p = qt_TexCoord0 - vec2(0.5);
    vec2 pa = vec2(p.x * aspect, p.y);
    float dist = length(pa);

    // Частота колец ~52 (чуть шире шаг между кругами, чем на референсе)
    float angle = dist * 52.0 - phase * 2.6;
    float wave = sin(angle);
    float slope = cos(angle);

    // Плавное затухание в самом центре и к краям
    float env = smoothstep(0.015, 0.10, dist) * exp(-dist * 1.45);

    vec2 dir = dist > 0.0001 ? normalize(p) : vec2(0.0);
    // Оптическое линзовое преломление самих обоев
    vec2 uv = clamp(qt_TexCoord0 + dir * (slope * 0.024 * env), vec2(0.002), vec2(0.998));

    vec4 col = texture(src, uv);

    // Объёмный стеклянный блик и глубина на гребнях волн (как в стекле OnePlus)
    float highlight = slope * env;
    col.rgb += vec3(max(0.0, highlight) * 0.16);
    col.rgb *= (1.0 - max(0.0, -highlight) * 0.18);

    fragColor = col * qt_Opacity;
}
