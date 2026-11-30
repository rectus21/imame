#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uCenter;
uniform vec2 uRadii;
uniform float uShape;
uniform float uSpin;
uniform float uMaterialId;
uniform float uMetalDurak;
uniform float uMetalType;
uniform float uPatina;
uniform float uProxTop;
uniform float uProxBot;
uniform vec3 uBaseCol;
uniform vec3 uGrainCol;
uniform float uBlurZ;
uniform float uInlay;
uniform vec3 uLightDir;
uniform vec3 uLightColor;

uniform sampler2D uTex;

out vec4 fragColor;

const float PI = 3.14159265;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash21(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 acesFilm(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

// Broad studio panels describe curvature without clipping the stone into white.
float studioPanel(vec3 R, vec3 direction, vec2 halfSize, float feather) {
  vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), direction));
  vec3 up = normalize(cross(direction, right));
  vec2 q = abs(vec2(dot(R, right), dot(R, up))) - halfSize;
  float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
  return (1.0 - smoothstep(-feather, feather, d)) *
      smoothstep(0.50, 0.88, dot(R, direction));
}

vec3 studioSoftbox(vec3 Ncoat, vec3 V, vec3 L, vec3 rimL, vec3 lCol, float gloss) {
  vec3 R = reflect(-V, Ncoat);
  float ndotv = max(dot(Ncoat, V), 0.03);
  float panel = studioPanel(R, L, vec2(0.16, 0.43), mix(0.15, 0.045, gloss));
  float fill = studioPanel(R, normalize(vec3(0.72, -0.08, 0.69)),
      vec2(0.07, 0.53), 0.06);
  float fresnel = 0.05 + 0.95 * pow(1.0 - ndotv, 5.0);
  float hotCore = pow(max(dot(Ncoat, normalize(L + V)), 0.0), 180.0) * 0.20;
  float rim = pow(1.0 - ndotv, 4.2) * smoothstep(0.08, 0.85, dot(Ncoat, rimL));
  return lCol * (panel * 1.12 + hotCore) +
      vec3(0.78, 0.84, 0.92) * (fill * 0.34 + rim * 0.32 + fresnel * 0.055);
}

vec3 metalEnv(vec3 R, vec3 L, vec3 rimL, vec3 lCol) {
  // Large reflected cards and dark gaps make opaque metal distinct from glass.
  float key = studioPanel(R, L, vec2(0.20, 0.66), 0.055);
  float fill = studioPanel(R, normalize(vec3(0.79, -0.08, 0.61)),
      vec2(0.10, 0.72), 0.035);
  float ceiling = smoothstep(0.02, 0.85, -R.y) * 0.20;
  float rim = pow(max(dot(R, rimL), 0.0), 24.0) * 0.24;
  return vec3(0.065 + ceiling) + lCol * key * 1.60 +
      vec3(0.86, 0.90, 0.98) * (fill * 1.10 + rim);
}

float materialNoise(vec2 p) {
  vec2 cell = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
      mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 rel = px - uCenter;
  vec2 p = rel / max(uRadii, vec2(1.0));

  float shapeMask = 0.0;
  vec3 N = vec3(0.0, 0.0, 1.0);
  float nz = 0.0;
  float edgePixels = min(uRadii.x, uRadii.y);
  bool shapeDone = false;

  if (uShape > 8.5) {
    shapeDone = true;
    // 9: Uzun Kesim (20x8mm, 2.5:1) — crisp straight cylindrical sides, flat ends, lightly filleted edges
    float ay = abs(p.y);
    float bevelStart = 0.88;
    float ky = clamp((ay - bevelStart) / (1.0 - bevelStart), 0.0, 1.0);
    float profile = ay <= bevelStart ? 1.0 : (0.88 + 0.12 * sqrt(max(0.0, 1.0 - ky * ky)));
    float nx = p.x / max(profile, 0.20);
    float dEdgeX = (1.0 - abs(nx)) * uRadii.x;
    float dEdgeY = (1.0 - ay) * uRadii.y;
    float dMin = min(dEdgeX, dEdgeY);
    if (dMin < -1.5) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dMin);
    nz = sqrt(max(0.0, 1.0 - clamp(nx * nx, 0.0, 1.0)));
    N = normalize(vec3(nx, ay <= bevelStart ? p.y * 0.03 : ky * sign(p.y) * 0.88, nz));
  }
  if (!shapeDone && uShape > 7.5) {
    shapeDone = true;
    // 8: Kesme Kesim — straight slightly crowned waist with crisp 45° chamfered flat ends
    float ay = abs(p.y);
    float chamfer = smoothstep(0.70, 1.0, ay);
    float profile = mix(1.0 - 0.04 * p.y * p.y, 0.72, chamfer);
    float nx = p.x / max(profile, 0.20);
    float dEdgeX = (1.0 - abs(nx)) * uRadii.x;
    float dEdgeY = (1.0 - ay) * uRadii.y;
    float dMin = min(dEdgeX, dEdgeY);
    if (dMin < -1.5) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dMin);
    nz = sqrt(max(0.0, 1.0 - clamp(nx * nx, 0.0, 1.0)));
    float bevelSlope = smoothstep(0.68, 0.76, ay) * sign(p.y) * 0.72;
    // Octagonal front planes, with a narrow softened junction between facets.
    float angle = atan(nx, max(nz, 0.001));
    float stepAngle = PI / 4.0;
    float sector = angle / stepAngle;
    float nearest = floor(sector + 0.5);
    float local = sector - nearest;
    float bevelBlend = smoothstep(0.43, 0.50, abs(local));
    float facetAngle = (nearest + sign(local) * bevelBlend * 0.5) * stepAngle;
    N = normalize(vec3(sin(facetAngle), 0.025 * p.y + bevelSlope, cos(facetAngle)));
  }
  if (!shapeDone && uShape > 6.5) {
    shapeDone = true;
    // 7: Silindir Kesim — flat vertical cylinder wall with toroidal filleted end caps
    float ay = abs(p.y);
    float ky = clamp((ay - 0.78) / 0.22, 0.0, 1.0);
    float profile = ay <= 0.78 ? 1.0 : (0.78 + 0.22 * sqrt(max(0.0, 1.0 - ky * ky)));
    float nx = p.x / max(profile, 0.20);
    float dEdgeX = (1.0 - abs(nx)) * uRadii.x;
    float dEdgeY = (1.0 - ay) * uRadii.y;
    float dMin = min(dEdgeX, dEdgeY);
    if (dMin < -1.5) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dMin);
    nz = sqrt(max(0.0, 1.0 - clamp(nx * nx, 0.0, 1.0)));
    N = normalize(vec3(nx, ay <= 0.78 ? p.y * 0.06 : ky * sign(p.y) * 0.86, nz));
  }
  if (!shapeDone && uShape > 5.5) {
    shapeDone = true;
    // 6: Beyzi Kesim — soft asymmetric ovoid egg lathe profile
    float ay = abs(p.y);
    float ovoidScale = 1.0 + 0.07 * p.y * (1.0 - ay);
    float px = p.x / ovoidScale;
    float r2 = px * px + ay * ay;
    float r = sqrt(r2);
    float dEdge = (1.0 - r) * edgePixels;
    if (dEdge < -1.6) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dEdge);
    nz = sqrt(max(0.0, 1.0 - clamp(r2, 0.0, 1.0)));
    N = normalize(vec3(
      px / max(uRadii.x, 1.0),
      (p.y * 0.94 + 0.05) / max(uRadii.y, 1.0),
      nz / max(uRadii.x, 1.0)
    ));
  }
  if (!shapeDone && uShape > 4.5) {
    shapeDone = true;
    // 5: Long Almond (Uzun Badem) — slender elongated lathe-turned profile
    float ay = abs(p.y);
    float r2 = p.x * p.x + pow(max(ay, 0.0001), 1.65);
    float r = sqrt(r2);
    float dEdge = (1.0 - r) * edgePixels;
    if (dEdge < -1.6) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dEdge);
    nz = sqrt(max(0.0, 1.0 - clamp(r2, 0.0, 1.0)));
    N = normalize(vec3(
      (2.0 * p.x) / max(uRadii.x, 1.0),
      (1.65 * pow(max(ay, 0.001), 0.65) * sign(p.y)) / max(uRadii.y, 1.0),
      (2.0 * nz) / max(uRadii.x, 1.0)
    ));
  }
  if (!shapeDone && uShape > 3.5) {
    shapeDone = true;
    // 4: Capsule (Kapsul) — cylindrical waist with spherical dome end-caps
    float ay = abs(p.y);
    float waist = 0.38;
    if (ay <= waist) {
      float dSide = (1.0 - abs(p.x)) * uRadii.x;
      if (dSide < -1.5) {
        fragColor = vec4(0.0);
        return;
      }
      shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dSide);
      nz = sqrt(max(0.0, 1.0 - clamp(p.x * p.x, 0.0, 1.0)));
      N = normalize(vec3(p.x, p.y * 0.15, nz));
    } else {
      float cY = (ay - waist) / (1.0 - waist);
      float r2Cap = p.x * p.x + cY * cY;
      float dEdge = (1.0 - sqrt(r2Cap)) * uRadii.x;
      if (dEdge < -1.6) {
        fragColor = vec4(0.0);
        return;
      }
      shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dEdge);
      nz = sqrt(max(0.0, 1.0 - clamp(r2Cap, 0.0, 1.0)));
      N = normalize(vec3(p.x, cY * sign(p.y) * 0.85, nz));
    }
  }
  if (!shapeDone && uShape > 2.5) {
    shapeDone = true;
    float ay = abs(p.y);
    float profile = 1.0 - 0.12 * sin(ay * PI) - 0.18 * pow(ay, 4.0);
    float nx = p.x / max(profile, 0.25);
    float dEdgeX = (1.0 - abs(nx)) * uRadii.x;
    float dEdgeY = (1.0 - ay) * uRadii.y;
    float dMin = min(dEdgeX, dEdgeY);
    if (dMin < -1.5) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dMin);
    nz = sqrt(max(0.0, 1.0 - clamp(nx * nx, 0.0, 1.0)));
    float dProfDy = (-0.12 * PI * cos(ay * PI) - 0.72 * pow(ay, 3.0)) * sign(p.y);
    N = normalize(vec3(nx, p.y * 0.65 - dProfDy * 0.5, nz));
  }
  if (!shapeDone && uShape > 1.5) {
    shapeDone = true;
    float ay = abs(p.y);
    float profile = sqrt(max(0.15, 1.0 - 0.24 * p.y * p.y));
    float nx = p.x / profile;
    float dEdgeX = (1.0 - abs(nx)) * uRadii.x;
    float dEdgeY = (1.0 - ay) * uRadii.y;
    float dMin = min(dEdgeX, dEdgeY);
    if (dMin < -1.5) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dMin);
    nz = sqrt(max(0.0, 1.0 - clamp(nx * nx, 0.0, 1.0)));
    float chamfer = smoothstep(0.76, 1.0, ay) * sign(p.y) * 0.55;
    N = normalize(vec3(nx, 0.24 * p.y + chamfer, nz));
  }
  if (!shapeDone) {
    float r2 = dot(p, p);
    float r = sqrt(r2);
    float dEdge = (1.0 - r) * edgePixels;
    if (dEdge < -1.6) {
      fragColor = vec4(0.0);
      return;
    }
    shapeMask = smoothstep(-1.1 - uBlurZ, 1.1 + uBlurZ, dEdge);
    nz = sqrt(max(0.0, 1.0 - clamp(r2, 0.0, 1.0)));
    N = normalize(vec3(
      p.x / max(uRadii.x, 1.0),
      p.y / max(uRadii.y, 1.0),
      nz / max(uRadii.x, 1.0)
    ));
  }

  if (shapeMask <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  vec3 Ncoat = N;
  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 L = normalize(uLightDir);
  vec3 rimL = normalize(vec3(0.84, 0.20, 0.50));
  vec3 Rcoat = reflect(-V, Ncoat);
  float ndotv = max(dot(Ncoat, V), 0.03);
  float ndotlCoat = max(dot(Ncoat, L), 0.0);

  // Continuous variation avoids material flicker while a bead rotates.
  float seed = 0.5 + 0.5 * sin(uSpin * 0.37);
  float warmthShift = (seed - 0.5) * 0.08;

  float rawPhi = atan(p.x, max(nz, 0.05)) + uSpin;
  float u = fract(rawPhi / (2.0 * PI) + 0.5 + seed * 0.37);
  float v = clamp(0.5 + 0.46 * p.y, 0.02, 0.98);
  vec2 refractShift = (uMaterialId < 0.5)
      ? vec2(-Ncoat.x * 0.014, Ncoat.y * 0.014)
      : vec2(-Ncoat.x * 0.062, Ncoat.y * 0.062);
  vec2 texUv = vec2(fract(u + refractShift.x), clamp(v + refractShift.y, 0.02, 0.98));

  vec3 tex0 = texture(uTex, texUv).rgb;
  float du = 0.003;
  float dv = 0.003;
  float lumR = luma(texture(uTex, vec2(fract(texUv.x + du), texUv.y)).rgb);
  float lumL = luma(texture(uTex, vec2(fract(texUv.x - du), texUv.y)).rgb);
  float lumD = luma(texture(uTex, vec2(texUv.x, clamp(texUv.y + dv, 0.01, 0.99))).rgb);
  float lumU = luma(texture(uTex, vec2(texUv.x, clamp(texUv.y - dv, 0.01, 0.99))).rgb);
  vec3 Ninner = normalize(N + vec3(lumL - lumR, lumU - lumD, 0.0) * 0.16);
  float ndotlInner = max(dot(Ninner, L), 0.0);

  vec3 col = vec3(0.0);
  vec3 bounceColor = vec3(0.0);
  bool matDone = false;

  if (uMetalDurak > 0.5) {
    matDone = true;
    vec3 f0 = uMetalType < 0.5
        ? vec3(1.00, 0.78, 0.32)
        : vec3(0.93, 0.95, 0.98);
    vec3 deepMeta = uMetalType < 0.5
        ? vec3(0.09, 0.045, 0.008)
        : vec3(0.06, 0.075, 0.10);
    float ringGroove = 0.78 + 0.22 * cos(p.y * 14.0);
    vec3 envM = metalEnv(Rcoat, L, rimL, uLightColor);
    float fresM = pow(1.0 - ndotv, 4.0);
    col = deepMeta * (0.32 + 0.92 * ndotlCoat) * ringGroove +
        f0 * (0.42 * ndotlCoat * ringGroove + envM * 1.25 + fresM * 0.44);
    bounceColor = f0 * 0.25;
  }
  if (!matDone && uMaterialId < 0.5) {
    matDone = true;
    // 0: Erzurum Oltu Tasi — deep jet body, restrained warm veins and
    // a broad hand-polished reflection.  Keep the body readable on OLED
    // without lifting it into a generic grey/obsidian material.
    float texLum = luma(tex0);
    float vein = smoothstep(0.34, 0.72, texLum) *
        (0.58 + 0.42 * smoothstep(0.18, 0.82, tex0.r - tex0.b + 0.5));
    float edgeWarmth = pow(1.0 - ndotv, 2.35);
    vec3 jetBody = mix(vec3(0.006, 0.007, 0.009), uBaseCol * 0.34, 0.42);
    vec3 warmVein = mix(vec3(0.022, 0.014, 0.008), vec3(0.090, 0.050, 0.018), vein) *
        vein * (0.18 + edgeWarmth * 0.54);
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.91);
    float bodyLight = 0.26 + 0.88 * pow(ndotlCoat, 1.45);
    col = jetBody * bodyLight * uLightColor + warmVein + glassHi * 0.82;
    col += mix(vec3(0.10, 0.12, 0.15), vec3(0.13, 0.085, 0.035), vein) *
        edgeWarmth * 0.26;
    bounceColor = vec3(0.075, 0.080, 0.090);
  }
  if (!matDone && (uMaterialId < 1.5 || (uMaterialId >= 2.5 && uMaterialId < 3.5) || (uMaterialId >= 12.5 && uMaterialId < 13.5))) {
    matDone = true;
    // 1: Ates Kehribar, 3: Bal Kehribar, or 13: Visne Kehribar (Beer-Lambert glass optics)
    bool isBal = (uMaterialId >= 2.5 && uMaterialId < 3.5);
    bool isVisne = (uMaterialId >= 12.5);
    float crystal = smoothstep(0.14, 0.88, luma(tex0));
    vec3 sigma = isVisne
        ? mix(vec3(0.46, 5.40, 2.35), vec3(0.62, 6.40, 3.10), uPatina)
        : (isBal
            ? mix(vec3(0.15, 0.68, 4.5), vec3(0.23, 1.02, 5.7), uPatina)
            : mix(vec3(0.40, 2.60, 7.6), vec3(0.54, 3.50, 9.4), uPatina));

    float oppLight = pow(clamp(dot(Ncoat, -L) * 0.55 + 0.45, 0.0, 1.0), 1.75);
    float forwardScatter = pow(clamp(ndotlCoat * 0.70 + 0.22, 0.0, 1.0), 1.35);
    float rimThick = 1.0 - nz * 0.65;
    float opticalDepth = mix(2.25, isBal ? 0.34 : 0.40, oppLight * smoothstep(0.05, 0.72, nz)) +
        rimThick * 1.12 - forwardScatter * 0.55;
    opticalDepth = max(opticalDepth * mix(1.18, 0.82, crystal) * (1.0 + warmthShift), 0.10);

    vec3 transmittance = exp(-sigma * opticalDepth);
    vec3 glassBody = transmittance * (0.86 + 1.10 * oppLight * smoothstep(0.06, 0.78, nz)) * uLightColor;

    float pinch = mix(0.62, 1.18, smoothstep(0.95, 0.15, abs(p.y)));
    float boreX = (p.x * (1.0 - 0.34 * nz)) / pinch;
    float cordSoft = smoothstep(0.14, 0.015, abs(boreX)) * smoothstep(0.05, 0.45, nz);
    float twistCord = 0.5 + 0.5 * sin(p.y * 28.0 + boreX * 14.0);
    float boreEdgeGlint = exp(-pow((boreX + 0.095) / 0.032, 2.0)) *
        smoothstep(0.10, 0.60, nz) * (0.20 + 0.35 * oppLight);
    glassBody *= (1.0 - cordSoft * (0.44 + 0.16 * twistCord));
    vec3 boreCol = isVisne
        ? vec3(1.00, 0.30, 0.46)
        : (isBal ? vec3(1.00, 0.82, 0.30) : vec3(1.00, 0.52, 0.10));
    glassBody += boreCol * boreEdgeGlint;

    float backWallArc = smoothstep(0.07, 0.34, nz) * smoothstep(0.64, 0.28, nz) *
        pow(clamp(dot(Ncoat, -L), 0.0, 1.0), 1.35);
    vec3 causticCol = isVisne
        ? vec3(1.00, 0.28, 0.44)
        : (isBal ? vec3(1.00, 0.92, 0.42) : vec3(1.00, 0.76, 0.16));
    vec3 coreCol = isVisne
        ? vec3(0.84, 0.08, 0.22)
        : (isBal ? vec3(1.00, 0.72, 0.14) : vec3(1.00, 0.36, 0.03));
    vec3 causticGlow = (causticCol * (backWallArc * 0.88) +
        coreCol * (oppLight * smoothstep(0.12, 0.80, nz) * 0.44)) * uLightColor;

    vec2 bOff = vec2(-0.18 + (seed - 0.5) * 0.26, 0.20 + (fract(seed * 7.3) - 0.5) * 0.24);
    float bubble = exp(-dot(p - bOff, p - bOff) * 230.0) * 0.45;
    vec3 bubbleCol = isVisne
        ? vec3(1.00, 0.62, 0.70)
        : (isBal ? vec3(1.00, 0.94, 0.56) : vec3(1.00, 0.82, 0.28));

    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.97);
    float thinRim = pow(1.0 - ndotv, 4.9);
    vec3 rimGlowCol = isVisne
        ? vec3(0.92, 0.14, 0.30)
        : (isBal ? vec3(1.00, 0.76, 0.22) : vec3(0.95, 0.26, 0.06));
    col = glassBody + causticGlow + bubbleCol * bubble +
        glassHi * 1.08 + rimGlowCol * (thinRim * 0.38);
    bounceColor = isVisne
        ? vec3(0.48, 0.06, 0.14)
        : (isBal ? vec3(0.55, 0.34, 0.05) : vec3(0.45, 0.10, 0.02));
  }
  if (!matDone && uMaterialId < 2.5) {
    matDone = true;
    // 2: Zumrut Yesim
    vec3 jadeTex = mix(tex0, tex0 * vec3(0.92, 1.05, 0.96), uPatina * 0.35);
    float oppLight = pow(clamp(dot(Ncoat, -L) * 0.5 + 0.50, 0.0, 1.0), 1.55);
    float limb = smoothstep(0.05, 0.84, 1.0 - nz * 0.68);
    vec3 bodyCol = mix(
      vec3(0.012, 0.055, 0.032),
      jadeTex * mix(uBaseCol * 1.45, vec3(0.14, 0.54, 0.34), 0.42),
      0.84
    );
    vec3 mintGlow = vec3(0.18, 0.88, 0.52) * (0.18 * ndotlInner + 0.62 * oppLight * limb) * uLightColor;

    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.92);
    col = bodyCol * (0.22 + 0.86 * ndotlInner) * uLightColor + mintGlow + glassHi * 0.96;
    bounceColor = vec3(0.08, 0.38, 0.20);
  }
  if (!matDone && uMaterialId < 4.5) {
    matDone = true;
    // 4: Damla / Zar Kehribar (opalescent honey-milk translucent amber swirl)
    float swirl = smoothstep(0.18, 0.88, luma(tex0));
    float milkyWave = 0.5 + 0.5 * sin(u * 12.0 + v * 7.0 + swirl * 3.5);
    float opalescence = mix(swirl, milkyWave, 0.45) * (0.65 + 0.35 * nz);
    vec3 sigma = mix(vec3(0.14, 0.56, 3.4), vec3(0.22, 0.88, 4.8), uPatina);

    float oppLight = pow(clamp(dot(Ncoat, -L) * 0.55 + 0.45, 0.0, 1.0), 1.65);
    float opticalDepth = mix(1.9, 0.35, oppLight * smoothstep(0.05, 0.72, nz)) + (1.0 - nz * 0.65) * 0.85;
    vec3 honeyGlass = exp(-sigma * opticalDepth * (1.0 + warmthShift));
    vec3 butterMilk = mix(vec3(0.96, 0.74, 0.28), vec3(1.00, 0.90, 0.60), milkyWave);

    vec3 bodyCol = mix(honeyGlass, butterMilk * (0.28 + 0.78 * ndotlInner), 0.48 * opalescence + 0.16) * uLightColor;
    float pinch = mix(0.62, 1.18, smoothstep(0.95, 0.15, abs(p.y)));
    float boreX = (p.x * (1.0 - 0.30 * nz)) / pinch;
    float faintCord = smoothstep(0.13, 0.015, abs(boreX)) * smoothstep(0.08, 0.45, nz) * (1.0 - opalescence * 0.55);
    bodyCol *= (1.0 - faintCord * 0.30);

    vec3 causticGlow = vec3(1.00, 0.86, 0.38) * (oppLight * smoothstep(0.10, 0.78, nz) * 0.52) * uLightColor;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.94);
    col = bodyCol + causticGlow + glassHi;
    bounceColor = vec3(0.65, 0.45, 0.14);
  }
  if (!matDone && uMaterialId < 5.5) {
    matDone = true;
    // 5: Osmanli Kuka Agaci (organic palm-nut wood grain + vascular pores, deep patina gloss)
    float grainFlow = materialNoise(vec2(u * 7.0, v * 2.3));
    float grainStreak = materialNoise(vec2(u * 86.0 + grainFlow * 5.0, v * 6.0));
    float poreSeed = hash21(floor(vec2(u * 160.0, v * 48.0)));
    float pores = smoothstep(0.92, 0.99, poreSeed) * 0.55;
    vec3 freshWood = mix(vec3(0.32, 0.14, 0.04), vec3(0.56, 0.28, 0.09), grainStreak);
    vec3 agedEbony = mix(vec3(0.08, 0.028, 0.008), vec3(0.22, 0.09, 0.025), grainStreak);
    vec3 kukaCol = mix(freshWood, agedEbony, uPatina) * (1.0 - pores);

    float diff = pow(ndotlInner, 1.15);
    float waxGloss = 0.72 + 0.24 * uPatina;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, waxGloss);
    col = kukaCol * (0.20 + 0.95 * diff) * uLightColor + glassHi * (0.58 + 0.38 * uPatina);
    bounceColor = mix(vec3(0.34, 0.14, 0.04), vec3(0.12, 0.04, 0.01), uPatina);
  }
  if (!matDone && uMaterialId < 6.5) {
    matDone = true;
    // 6: Lapis Lazuli (deep ultramarine blue + calcite wisps + glittering 24K pyrite flecks)
    float vein = smoothstep(0.25, 0.85, luma(tex0));
    vec3 ultramarine = mix(vec3(0.025, 0.075, 0.28), vec3(0.10, 0.25, 0.62), vein);
    float calcite = smoothstep(0.84, 0.96, luma(tex0)) * 0.35;
    vec3 lapisBody = mix(ultramarine, vec3(0.72, 0.78, 0.92), calcite);

    float pyriteCell = hash21(floor(vec2(u * 135.0, v * 135.0)));
    float pyrite = smoothstep(0.966, 0.995, pyriteCell);
    float glintFacing = pow(max(dot(Ncoat, L), 0.2), 1.4);
    vec3 goldPyrite = vec3(1.00, 0.82, 0.28) * pyrite * (0.55 + 1.85 * glintFacing);

    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.92);
    col = lapisBody * (0.22 + 0.92 * ndotlInner) * uLightColor + goldPyrite + glassHi * 0.92;
    bounceColor = vec3(0.06, 0.16, 0.45);
  }
  if (!matDone && uMaterialId < 7.5) {
    matDone = true;
    // 7: Yemen Akiki (deep cherry-burgundy chalcedony bands + ruby subsurface glow)
    float swirl = smoothstep(0.15, 0.88, luma(tex0));
    float band = 0.5 + 0.5 * sin(v * 22.0 + swirl * 6.0 + u * 2.5);
    float hair = smoothstep(0.86, 0.98, 0.5 + 0.5 * sin(v * 38.0 + swirl * 9.0));
    vec3 agateBody = mix(vec3(0.14, 0.014, 0.012), vec3(0.56, 0.075, 0.032), band);
    agateBody = mix(agateBody, vec3(0.88, 0.42, 0.24), hair * 0.42);
    float oppLight = pow(clamp(dot(Ncoat, -L) * 0.5 + 0.50, 0.0, 1.0), 1.55);
    float limb = smoothstep(0.05, 0.84, 1.0 - nz * 0.68);
    vec3 rubyGlow = vec3(0.92, 0.16, 0.04) * (0.14 * ndotlInner + 0.58 * oppLight * limb) * uLightColor;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.94);
    col = agateBody * (0.24 + 0.92 * ndotlInner) * uLightColor + rubyGlow + glassHi * 0.96;
    bounceColor = vec3(0.42, 0.08, 0.04);
  }
  if (!matDone && uMaterialId < 8.5) {
    matDone = true;
    // 8: Iran Firuzesi (vibrant sky turquoise + iron-oxide spiderweb matrix veins)
    float swirl = smoothstep(0.16, 0.86, luma(tex0));
    vec3 skyTurq = mix(vec3(0.06, 0.56, 0.64), vec3(0.24, 0.80, 0.84), swirl);
    vec3 patGreen = mix(vec3(0.05, 0.48, 0.45), vec3(0.18, 0.70, 0.62), swirl);
    vec3 baseTurq = mix(skyTurq, patGreen, uPatina);
    float matrixDist = abs(luma(tex0) - 0.52);
    float spiderVein = smoothstep(0.055, 0.014, matrixDist) *
        smoothstep(0.25, 0.80, hash21(floor(vec2(u * 36.0, v * 36.0))) + 0.35);
    vec3 turqBody = mix(baseTurq, vec3(0.11, 0.07, 0.04), spiderVein * 0.86);
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.84);
    col = turqBody * (0.24 + 0.88 * ndotlInner) * uLightColor + glassHi * 0.82;
    bounceColor = vec3(0.08, 0.40, 0.44);
  }
  if (!matDone && uMaterialId < 9.5) {
    matDone = true;
    // 9: Kaplan Gozu (fibrous bronze bands + dynamic anisotropic chatoyancy silk eye, seamless phi)
    float fiber = 0.5 + 0.5 * sin(v * 44.0 + sin(rawPhi) * 1.4 + luma(tex0) * 3.8);
    vec3 bronzeBase = mix(vec3(0.10, 0.042, 0.008), vec3(0.42, 0.20, 0.04), fiber);
    vec3 H = normalize(L + V);
    float chatBand = exp(-pow(dot(Ncoat, vec3(0.0, 1.0, 0.0)) * 3.4 - H.y * 2.2, 2.0)) *
        smoothstep(0.15, 0.75, nz);
    vec3 silkSheen = vec3(1.00, 0.72, 0.18) * chatBand * (0.45 + 0.55 * fiber) * 0.92 * uLightColor;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.93);
    col = bronzeBase * (0.22 + 0.88 * ndotlInner) * uLightColor + silkSheen + glassHi * 0.92;
    bounceColor = vec3(0.45, 0.24, 0.04);
  }
  if (!matDone && uMaterialId < 10.5) {
    matDone = true;
    // 10: Osmanli Sedef (luminous nacre + pastel thin-film iridescence)
    float swirl = smoothstep(0.18, 0.86, luma(tex0));
    vec3 pearlBase = mix(vec3(0.68, 0.65, 0.59), vec3(0.84, 0.81, 0.75), swirl);
    float nacreLayers = materialNoise(vec2(u * 10.0, v * 18.0));
    float iridPhase = ndotv * 1.10 + nacreLayers * 0.38 + swirl * 0.12;
    vec3 irid = 0.5 + 0.5 * cos(6.28318 * (iridPhase + vec3(0.0, 0.33, 0.67)));
    float iridStrength = (0.07 + pow(1.0 - ndotv, 1.35) * 0.19) * (0.65 + 0.35 * nacreLayers);
    vec3 nacre = pearlBase * (0.30 + 0.62 * ndotlInner) * uLightColor +
        irid * iridStrength * uLightColor;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.86);
    col = nacre * 0.86 + glassHi * 0.68;
    bounceColor = vec3(0.36, 0.34, 0.31);
  }
  if (!matDone && uMaterialId < 11.5) {
    matDone = true;
    // 11: Kraliyet Ametisti (Beer-Lambert transparent violet crystal + inner cord + lavender caustic)
    float crystal = smoothstep(0.14, 0.88, luma(tex0));
    vec3 sigma = mix(vec3(1.15, 3.85, 0.62), vec3(1.45, 4.45, 0.85), uPatina);
    float oppLight = pow(clamp(dot(Ncoat, -L) * 0.55 + 0.45, 0.0, 1.0), 1.75);
    float forwardScatter = pow(clamp(ndotlCoat * 0.70 + 0.22, 0.0, 1.0), 1.35);
    float rimThick = 1.0 - nz * 0.65;
    float opticalDepth = mix(2.15, 0.36, oppLight * smoothstep(0.05, 0.72, nz)) +
        rimThick * 1.08 - forwardScatter * 0.52;
    opticalDepth = max(opticalDepth * mix(1.15, 0.84, crystal) * (1.0 + warmthShift), 0.12);

    vec3 transmittance = exp(-sigma * opticalDepth);
    vec3 glassBody = transmittance * (0.88 + 1.06 * oppLight * smoothstep(0.06, 0.78, nz)) * uLightColor;

    float pinch = mix(0.62, 1.18, smoothstep(0.95, 0.15, abs(p.y)));
    float boreX = (p.x * (1.0 - 0.34 * nz)) / pinch;
    float cordSoft = smoothstep(0.14, 0.015, abs(boreX)) * smoothstep(0.05, 0.45, nz);
    float twistCord = 0.5 + 0.5 * sin(p.y * 28.0 + boreX * 14.0);
    float boreEdgeGlint = exp(-pow((boreX + 0.095) / 0.032, 2.0)) *
        smoothstep(0.10, 0.60, nz) * (0.20 + 0.35 * oppLight);
    glassBody *= (1.0 - cordSoft * (0.44 + 0.16 * twistCord));
    glassBody += vec3(0.84, 0.52, 1.00) * boreEdgeGlint;

    float backWallArc = smoothstep(0.07, 0.34, nz) * smoothstep(0.64, 0.28, nz) *
        pow(clamp(dot(Ncoat, -L), 0.0, 1.0), 1.35);
    vec3 causticGlow = (vec3(0.76, 0.38, 1.00) * (backWallArc * 0.84) +
        vec3(0.60, 0.22, 0.96) * (oppLight * smoothstep(0.12, 0.80, nz) * 0.42)) * uLightColor;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.97);
    float thinRim = pow(1.0 - ndotv, 4.9);
    col = glassBody + causticGlow + glassHi * 1.06 + vec3(0.68, 0.26, 0.95) * (thinRim * 0.36);
    bounceColor = vec3(0.38, 0.12, 0.62);
  }
  if (!matDone && uMaterialId < 12.5) {
    matDone = true;
    // 12: Pelesenk Agaci (crimson-auburn rosewood grain + satin wax patina)
    float grainFlow = materialNoise(vec2(u * 9.0, v * 2.0));
    float grainStreak = materialNoise(vec2(u * 115.0 + grainFlow * 8.0, v * 5.0));
    grainStreak = mix(grainStreak, materialNoise(vec2(u * 42.0, v * 2.0)), 0.35);
    float poreSeed = hash21(floor(vec2(u * 150.0, v * 52.0)));
    float pores = smoothstep(0.93, 0.99, poreSeed) * 0.48;
    vec3 freshRose = mix(vec3(0.24, 0.055, 0.032), vec3(0.52, 0.14, 0.075), grainStreak);
    vec3 agedBurgundy = mix(vec3(0.11, 0.018, 0.012), vec3(0.30, 0.065, 0.038), grainStreak);
    vec3 roseCol = mix(freshRose, agedBurgundy, uPatina) * (1.0 - pores);

    float diff = pow(ndotlInner, 1.12);
    float waxGloss = 0.78 + 0.16 * uPatina;
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, waxGloss);
    col = roseCol * (0.20 + 0.92 * diff) * uLightColor + glassHi * (0.62 + 0.32 * uPatina);
    bounceColor = mix(vec3(0.32, 0.08, 0.04), vec3(0.16, 0.03, 0.02), uPatina);
  }
  if (!matDone && uMaterialId < 14.5) {
    matDone = true;
    // 14: Malakit Tasi (concentric emerald-forest organic mineral bands)
    float ringCoord = length(vec2((u - 0.5) * 2.4, (v - 0.5) * 1.6)) * 18.0 + luma(tex0) * 5.2;
    float bands = 0.5 + 0.5 * sin(ringCoord + sin(ringCoord * 0.45) * 1.4);
    float fineBand = 0.5 + 0.5 * sin(ringCoord * 3.1 + u * 8.0);
    vec3 deepMal = vec3(0.012, 0.09, 0.038);
    vec3 emeraldMal = vec3(0.04, 0.38, 0.16);
    vec3 mintMal = vec3(0.24, 0.72, 0.40);
    vec3 malCol = mix(deepMal, emeraldMal, smoothstep(0.15, 0.85, bands));
    malCol = mix(malCol, mintMal, smoothstep(0.68, 0.96, fineBand) * 0.55);
    vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.90);
    col = malCol * (0.22 + 0.90 * ndotlInner) * uLightColor + glassHi * 0.90;
    bounceColor = vec3(0.05, 0.34, 0.14);
  }
  if (!matDone && uMaterialId < 15.5) {
    matDone = true;
    // 15: 925 Gumus (solid sterling silver machined mirror + fine lathe brush)
    float latheGrain = 0.985 + 0.015 * sin(p.y * 140.0 + luma(tex0) * 2.0);
    vec3 f0 = vec3(0.94, 0.96, 0.99);
    vec3 darkSilver = vec3(0.09, 0.105, 0.135);
    vec3 envS = metalEnv(Rcoat, L, rimL, uLightColor);
    float fresS = pow(1.0 - ndotv, 3.8);
    col = (darkSilver * (0.34 + 0.90 * ndotlCoat) +
        f0 * (0.44 * ndotlCoat + envS * 1.28 + fresS * 0.48)) * latheGrain;
    bounceColor = vec3(0.26, 0.28, 0.32);
  }
  if (!matDone) {
    // 16: Saf Altin (24K polished solid gold, #D4AF37, metalness 1.0, roughness 0.18, opaque zero-emission)
    float lathePolish = 0.99 + 0.01 * sin(p.y * 165.0 + luma(tex0) * 2.2);
    float microScratch = hash21(floor(vec2(u * 210.0, v * 96.0)));
    float scratchMod = mix(0.93, 1.04, smoothstep(0.76, 0.98, microScratch));
    vec3 f0Gold = vec3(1.00, 0.76, 0.30);
    vec3 deepGold = vec3(0.085, 0.058, 0.010);
    vec3 Ng = normalize(Ncoat + vec3((microScratch - 0.5) * 0.028, 0.0, 0.0));
    vec3 Rg = reflect(-V, Ng);
    float ndlG = max(dot(Ng, L), 0.0);
    vec3 envG = metalEnv(Rg, L, rimL, uLightColor);
    float fresG = pow(1.0 - max(dot(Ng, V), 0.04), 4.2);
    float bevelEdgeSpec = smoothstep(0.84, 0.97, abs(p.y)) * (0.18 + 0.45 * ndotlCoat);
    col = (deepGold * (0.28 + 0.84 * ndlG) +
        f0Gold * (0.36 * ndlG + envG * 1.18 + fresG * 0.42 + bevelEdgeSpec)) *
        lathePolish * scratchMod;
    bounceColor = vec3(0.32, 0.24, 0.06);
  }

  // Optional Silver / Gold Cakma equatorial pin inlay (uInlay > 0.5)
  if (uInlay > 0.5 && uMetalDurak < 0.5 && abs(p.y) < 0.15) {
    float sector = (2.0 * PI) / 8.0;
    float ang = mod(rawPhi + sector * 0.5, sector) - sector * 0.5;
    float dPin = length(vec2(ang * 2.7, p.y * 1.55));
    float pinMask = smoothstep(0.155, 0.115, dPin) * smoothstep(0.10, 0.35, nz);
    if (pinMask > 0.005) {
      float pinSeat = smoothstep(0.18, 0.13, dPin) * (1.0 - pinMask);
      col *= (1.0 - 0.72 * pinSeat);
      vec3 Npin = normalize(Ncoat + vec3(ang * 3.5, p.y * 2.2, 0.0));
      vec3 Rpin = reflect(-V, Npin);
      vec3 pinMetal = uMetalType < 0.5 ? vec3(1.00, 0.79, 0.34) : vec3(0.94, 0.96, 0.99);
      vec3 pinCol = pinMetal * (0.45 + max(dot(Npin, L), 0.0) * 0.7 + metalEnv(Rpin, L, rimL, uLightColor) * 1.25);
      col = mix(col, pinCol, pinMask);
    }
  }

  // Countersunk drilled string bore recess
  float boreYStart = (uShape > 8.5) ? 0.92 : 0.83;
  float holeR = smoothstep(0.16, 0.035, abs(p.x)) * smoothstep(boreYStart, 0.985, abs(p.y));
  col *= (1.0 - 0.86 * holeR);

  // Neighbor contact crease AO + warm mutual color bounce
  float aoTop = 1.0 - uProxTop * 0.72 * smoothstep(-0.35, -0.98, p.y) * (0.50 + 0.50 * nz);
  float aoBot = 1.0 - uProxBot * 0.72 * smoothstep(0.35, 0.98, p.y) * (0.50 + 0.50 * nz);
  float bounceBandT = uProxTop * smoothstep(-0.45, -0.78, p.y) * (1.0 - smoothstep(-0.78, -0.98, p.y));
  float bounceBandB = uProxBot * smoothstep(0.45, 0.78, p.y) * (1.0 - smoothstep(0.78, 0.98, p.y));
  col = col * aoTop * aoBot + bounceColor * (bounceBandT + bounceBandB) * 0.42;

  float vpY = px.y / max(uSize.y, 1.0);
  float vig = smoothstep(0.01, 0.15, vpY) * smoothstep(0.99, 0.82, vpY);
  col *= vig;
  col = acesFilm(col * 1.08);

  fragColor = vec4(col * shapeMask, shapeMask);
}
