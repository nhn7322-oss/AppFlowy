#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uTouch;
uniform float uStrength;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / uSize;

  vec2 toTouch = uv - (uTouch / uSize);
  float dist = length(toTouch);
  float radius = 0.25;
  float lens = smoothstep(radius, 0.0, dist);

  vec2 distortedUV = uv - toTouch * lens * uStrength * 0.15;
  vec4 color = texture(uTexture, clamp(distortedUV, 0.0, 1.0));

  float highlight = smoothstep(radius, radius * 0.4, dist) * 0.12;
  fragColor = vec4(color.rgb + highlight, color.a);
}
