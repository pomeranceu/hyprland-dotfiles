#version 300 es
precision mediump float;

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D tex;

void main() {
    vec4 pixel = texture(tex, v_texcoord);
    float luminance = dot(pixel.rgb, vec3(0.2126, 0.7152, 0.0722));

    // Zvýšení sytosti na 200 %
    vec3 color = mix(vec3(luminance), pixel.rgb, 2.00);

    fragColor = vec4(clamp(color, 0.0, 1.0), pixel.a);
}
