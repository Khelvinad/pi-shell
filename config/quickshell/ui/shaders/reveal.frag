#version 440
// Palette reveal: per pixel, old snapshot or new live UI, split by awww's front (screen px, y down)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;      // item top-left on screen, logical px
    vec2 size;        // item size, logical px
    float dpr;
    float mode;       // 0 old, 1 new, 2 alpha, 3 inside circle, 4 outside circle, 5 wave/wipe
    float alpha;
    vec2 center;      // screen px
    float radius;
    float sn;
    float cs;
    float front;
    float sx;
    float sy;
};
layout(binding = 1) uniform sampler2D source;   // live UI, new palette
layout(binding = 2) uniform sampler2D oldTex;   // snapshot, old palette

void main() {
    vec2 p = (origin + qt_TexCoord0 * size) * dpr;
    float n;
    if (mode < 0.5) n = 0.0;
    else if (mode < 1.5) n = 1.0;
    else if (mode < 2.5) n = alpha;
    else if (mode < 4.5) {
        float d = length(p - center) - radius;
        n = clamp(0.5 - (mode < 3.5 ? d : -d), 0.0, 1.0);
    } else {
        vec2 d = p - center;
        float u = d.x * sn + d.y * cs;
        float v = d.y * sn - d.x * cs;
        float edge = front + ((sx > 0.0 && sy > 0.0) ? sy * sin(u / sx) : 0.0);
        n = clamp(0.5 - (v - edge), 0.0, 1.0);
    }
    vec4 nw = texture(source, qt_TexCoord0);
    vec4 od = texture(oldTex, qt_TexCoord0);
    fragColor = mix(od, nw, n) * qt_Opacity;
}
