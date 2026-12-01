#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uPivot;
uniform float uAngle;
uniform float uScale;
uniform float uStyle;
uniform float uTip;
uniform float uFocusAlpha;
uniform vec3 uLightDir;
uniform vec3 uLightColor;

out vec4 fragColor;

const float PI = 3.14159265;

vec3 acesFilm(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

float sdStar5(vec2 p, float r, float rf) {
  vec2 k1 = vec2(0.80901699, -0.58778525);
  vec2 k2 = vec2(-k1.x, k1.y);
  p.x = abs(p.x);
  p -= 2.0 * max(dot(k1, p), 0.0) * k1;
  p -= 2.0 * max(dot(k2, p), 0.0) * k2;
  p.x = abs(p.x);
  p.y -= r;
  vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
  float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
  return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

vec3 metalEnv(vec3 R, vec3 L, vec3 rimL, vec3 lCol) {
  float k1 = pow(max(dot(R, L), 0.0), 16.0) * 0.80 +
      pow(max(dot(R, L), 0.0), 95.0) * 1.75;
  float k2 = pow(max(dot(R, rimL), 0.0), 14.0) * 0.72;
  float band = smoothstep(0.18, 0.55, abs(R.y + 0.12)) * 0.18;
  return lCol * k1 + vec3(0.78, 0.86, 0.98) * k2 + vec3(band);
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 d = (px - uPivot) / max(uScale, 1.0);

  float ca = cos(uAngle);
  float sa = sin(uAngle);
  vec2 p = vec2(d.x * ca + d.y * sa, -d.x * sa + d.y * ca);

  // Bounds are tested in the tassel's own (rotated) space so a swinging
  // tassel is never clipped by an unrotated box.
  if (abs(p.x) > 0.46 || p.y < -0.05 || p.y > 1.46) {
    fragColor = vec4(0.0);
    return;
  }
  p.x -= uAngle * clamp(p.y - 0.25, 0.0, 1.1) * 0.16;

  float y = p.y;
  float alpha = 0.0;
  vec3 N = vec3(0.0, 0.0, 1.0);
  float isSilk = (uStyle > 1.5 && uStyle < 2.5) ? 1.0 : 0.0;
  float isGoldStyle = (uStyle > 0.5 && uStyle < 1.5) ? 1.0 : 0.0;
  float isEngravedMetal = (uStyle > 2.5) ? 1.0 : 0.0;
  float isFinial = 0.0;
  float microTex = 1.0;

  if (y >= 0.0 && y < 0.28) {
    float k = y / 0.28;
    float halfW = mix(0.068, 0.122, sin(k * PI)) + 0.015 * sin(k * PI * 3.0);
    float edge = halfW - abs(p.x);
    alpha = smoothstep(-0.014, 0.014, edge);
    float nx = clamp(p.x / max(halfW, 0.01), -1.0, 1.0);
    float nz = sqrt(max(0.0, 1.0 - nx * nx));
    float weaveA = sin(y * 72.0 + nx * 13.0);
    float weaveB = sin(y * 72.0 - nx * 13.0);
    float weave = (weaveA + weaveB) * 0.5;
    float crevice = smoothstep(-0.85, 0.35, weave);
    microTex = 0.62 + 0.42 * crevice;
    N = normalize(vec3(nx + cos(y * 72.0 + nx * 13.0) * 0.30, weave * 0.28, nz));
  } else if (y >= 0.28 && y < 0.89) {
    float k = (y - 0.28) / 0.61;
    float flare = mix(0.098, 0.168, pow(k, 0.72));
    float edge = flare - abs(p.x);
    float nx = clamp(p.x / max(flare, 0.01), -1.0, 1.0);
    float strandFreq = isSilk > 0.5 ? 24.0 : 11.0;
    float strandWave = cos(nx * strandFreq * PI);
    float chainLink = sin(y * 86.0 + floor(nx * 5.0) * 1.7);
    float depthLayer = 0.65 + 0.35 * sin(floor(nx * 6.0) * 2.1 + 0.6);

    float tipBead = smoothstep(0.83, 0.86, y) * (1.0 - smoothstep(0.87, 0.895, y)) *
        smoothstep(-0.2, 0.6, strandWave);
    float strandAlpha = isSilk > 0.5
        ? (0.90 + 0.10 * strandWave)
        : smoothstep(-0.42, 0.35, strandWave);
    alpha = smoothstep(-0.014, 0.014, edge) * max(strandAlpha, tipBead * 0.95);
    float nz = sqrt(max(0.0, 1.0 - nx * nx));
    microTex = (isSilk > 0.5
        ? (0.78 + 0.24 * strandWave)
        : (isEngravedMetal > 0.5
            ? (0.60 + 0.42 * (0.5 + 0.5 * sin(y * 110.0) * cos(nx * 26.0)) * (0.65 + 0.35 * strandWave))
            : (0.64 + 0.38 * (strandWave * 0.5 + chainLink * 0.5)))) * depthLayer;
    microTex = mix(microTex, 1.15, tipBead * 0.65);
    N = normalize(vec3(
      nx + sin(nx * strandFreq * PI) * 0.34,
      (isSilk > 0.5 ? 0.04 : chainLink * 0.24) + tipBead * 0.25,
      nz
    ));
  } else if (y >= 0.88 && y <= 1.36) {
    isFinial = 1.0;
    float ty = (y - 0.88) / 0.42;

    float sdf = 1.0;
    vec2 grad = vec2(0.0);

    if (uTip < 0.5) {
      float dropW = mix(0.052, 0.125, sin(clamp(ty, 0.0, 1.0) * PI * 0.82)) *
          (1.0 - pow(max(ty - 0.55, 0.0), 2.0) * 1.4);
      sdf = abs(p.x) - max(dropW, 0.001);
      sdf = max(sdf, ty - 0.98);
      sdf = max(sdf, -ty);
      grad = vec2(sign(p.x) * 0.85, (ty - 0.42) * 0.75);
    } else if (uTip < 1.5) {
      float stem = max(abs(p.x) - 0.016, abs(y - 0.94) - 0.075);
      vec2 cp = vec2(p.x, y - 1.13);
      float outerC = length(cp) - 0.145;
      float innerC = length(cp - vec2(0.048, 0.0)) - 0.110;
      float crescent = max(outerC, -innerC);
      float star = sdStar5(cp - vec2(0.088, 0.0), 0.052, 0.44);
      sdf = min(stem, min(crescent, star));
      grad = normalize(cp + vec2(0.0001));
    } else {
      float stem = max(abs(p.x) - 0.016, abs(y - 0.94) - 0.075);
      vec2 lp = vec2(p.x, y - 1.13);
      float petalCenter = length(vec2(lp.x * 1.45, lp.y * 0.82)) - 0.105;
      float sideX = abs(lp.x) - 0.058;
      float petalSide = length(vec2(sideX * 1.25, (lp.y + 0.01) * 0.95)) - 0.095;
      float tipCut = -(lp.y + 0.13);
      sdf = min(stem, max(min(petalCenter, petalSide), tipCut));
      grad = normalize(lp + vec2(0.0001));
    }

    alpha = smoothstep(0.015, -0.015, sdf);
    float bevel = smoothstep(0.0, 0.085, -sdf);
    float domeZ = sqrt(clamp(bevel, 0.05, 1.0));
    N = normalize(vec3(grad * (1.0 - bevel * 0.42), domeZ * 1.28));
  }

  alpha *= uFocusAlpha;
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 L = normalize(uLightDir);
  vec3 rimL = normalize(vec3(0.84, 0.20, 0.50));
  vec3 H = normalize(L + V);
  vec3 R = reflect(-V, N);

  float ndotl = max(dot(N, L), 0.0);
  float fresnel = pow(1.0 - max(dot(N, V), 0.04), 3.6);

  vec3 col = vec3(0.0);
  if (isSilk > 0.5 && isFinial < 0.5) {
    vec3 silkBase = vec3(0.08, 0.08, 0.09) * microTex;
    float sheen = pow(max(dot(N, H), 0.0), 22.0) * 0.44;
    float rim = pow(max(dot(N, rimL), 0.0), 2.5) * fresnel * 0.36;
    col = silkBase * (0.20 + 0.94 * ndotl) * uLightColor +
        uLightColor * sheen * 0.72 + vec3(0.35) * rim;
  } else {
    bool goldMat = (isGoldStyle > 0.5) || (isSilk > 0.5 && isFinial > 0.5);
    vec3 silverF0 = vec3(0.93, 0.95, 0.98);
    vec3 goldF0 = vec3(1.00, 0.79, 0.34);
    vec3 f0 = isEngravedMetal > 0.5
        ? mix(silverF0, goldF0, 0.35)
        : (goldMat ? goldF0 : silverF0);
    vec3 shadowCol = isEngravedMetal > 0.5
        ? vec3(0.09, 0.085, 0.095)
        : (goldMat ? vec3(0.11, 0.055, 0.008) : vec3(0.08, 0.095, 0.125));
    vec3 envM = metalEnv(R, L, rimL, uLightColor);
    col = (shadowCol * (0.32 + 0.90 * ndotl) +
        f0 * (0.44 * ndotl + envM * 1.25 + fresnel * 0.48)) * microTex;
  }

  col = acesFilm(col * 1.08);
  fragColor = vec4(col * alpha, alpha);
}
