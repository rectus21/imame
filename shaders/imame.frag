#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uCenter;
uniform vec2 uHalfSize;
uniform float uSpin;
uniform float uMaterialId;
uniform float uMetalType;
uniform float uCraftDir;
uniform float uPatina;
uniform vec3 uBaseCol;
uniform vec3 uGrainCol;
uniform float uFocusAlpha;
uniform vec3 uLightDir;
uniform vec3 uLightColor;
uniform float uImameShape;

uniform sampler2D uStoneTex;
uniform sampler2D uGlyphMask;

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

float imameProfile(float t, float shape) {
  if (shape < 0.5) {
    // 0: Klasik Armut (Classic Ottoman pear silhouette)
    float topNeck = mix(0.24, 0.36, smoothstep(0.0, 0.06, t));
    float topRing = 0.13 * sin(clamp((t - 0.055) / 0.115, 0.0, 1.0) * PI);
    float bellyK = clamp((t - 0.155) / 0.665, 0.0, 1.0);
    float belly = 0.36 + 0.64 * pow(sin(bellyK * PI * 0.60 + 0.14), 1.32);

    float waistBlend = smoothstep(0.795, 0.835, t);
    float botK = clamp((t - 0.815) / 0.135, 0.0, 1.0);
    float botCrown = mix(0.66, 0.82, smoothstep(0.0, 0.25, botK)) - 0.26 * pow(botK, 1.7);
    float tipBlend = smoothstep(0.935, 1.0, t);

    float r = mix(topNeck + topRing, belly, smoothstep(0.145, 0.185, t));
    if (t < 0.155) r = topNeck + topRing;
    r = mix(r, botCrown, waistBlend);
    return mix(r, 0.24, tipBlend);
  } else if (shape < 1.5) {
    // 1: Suzme Saray (Slender palace spire)
    float topNeck = mix(0.20, 0.28, smoothstep(0.0, 0.06, t));
    float topRing = 0.11 * sin(clamp((t - 0.055) / 0.115, 0.0, 1.0) * PI);
    float bellyK = clamp((t - 0.155) / 0.665, 0.0, 1.0);
    float belly = 0.28 + 0.44 * pow(sin(bellyK * PI * 0.68 + 0.10), 1.20);

    float waistBlend = smoothstep(0.795, 0.835, t);
    float botK = clamp((t - 0.815) / 0.135, 0.0, 1.0);
    float botCrown = mix(0.54, 0.64, smoothstep(0.0, 0.25, botK)) - 0.20 * pow(botK, 1.7);
    float tipBlend = smoothstep(0.935, 1.0, t);

    float r = mix(topNeck + topRing, belly, smoothstep(0.145, 0.185, t));
    if (t < 0.155) r = topNeck + topRing;
    r = mix(r, botCrown, waistBlend);
    return mix(r, 0.20, tipBlend);
  } else if (shape < 2.5) {
    // 2: Bogumlu Minare (Ringed Ottoman minaret)
    float topNeck = mix(0.22, 0.34, smoothstep(0.0, 0.06, t));
    float topRing = 0.16 * sin(clamp((t - 0.055) / 0.115, 0.0, 1.0) * PI);
    float bellyK = clamp((t - 0.155) / 0.665, 0.0, 1.0);
    float ring1 = 0.11 * exp(-pow((t - 0.28) / 0.045, 2.0));
    float ring2 = 0.11 * exp(-pow((t - 0.72) / 0.045, 2.0));
    float belly = 0.62 + 0.16 * sin(bellyK * PI) + ring1 + ring2;

    float waistBlend = smoothstep(0.795, 0.835, t);
    float botK = clamp((t - 0.815) / 0.135, 0.0, 1.0);
    float botCrown = mix(0.62, 0.76, smoothstep(0.0, 0.25, botK)) - 0.24 * pow(botK, 1.7);
    float tipBlend = smoothstep(0.935, 1.0, t);

    float r = mix(topNeck + topRing, belly, smoothstep(0.145, 0.185, t));
    if (t < 0.155) r = topNeck + topRing;
    r = mix(r, botCrown, waistBlend);
    return mix(r, 0.22, tipBlend);
  } else if (shape < 3.5) {
    // 3: Lale Kadeh (Chaliced Ottoman tulip silhouette)
    float topNeck = mix(0.22, 0.36, smoothstep(0.0, 0.06, t));
    float topRing = 0.12 * sin(clamp((t - 0.055) / 0.115, 0.0, 1.0) * PI);
    float bellyK = clamp((t - 0.155) / 0.665, 0.0, 1.0);
    float upperBloom = 0.56 * exp(-pow((bellyK - 0.34) / 0.28, 2.0));
    float lowerWaist = 0.16 * exp(-pow((bellyK - 0.80) / 0.16, 2.0));
    float belly = 0.34 + upperBloom + lowerWaist;

    float waistBlend = smoothstep(0.795, 0.835, t);
    float botK = clamp((t - 0.815) / 0.135, 0.0, 1.0);
    float botCrown = mix(0.62, 0.78, smoothstep(0.0, 0.25, botK)) - 0.26 * pow(botK, 1.7);
    float tipBlend = smoothstep(0.935, 1.0, t);

    float r = mix(topNeck + topRing, belly, smoothstep(0.145, 0.185, t));
    if (t < 0.155) r = topNeck + topRing;
    r = mix(r, botCrown, waistBlend);
    return mix(r, 0.22, tipBlend);
  } else {
    // 4: Tok Fici (Broad stout barrel silhouette)
    float topNeck = mix(0.30, 0.42, smoothstep(0.0, 0.06, t));
    float topRing = 0.15 * sin(clamp((t - 0.055) / 0.115, 0.0, 1.0) * PI);
    float bellyK = clamp((t - 0.155) / 0.665, 0.0, 1.0);
    float bShift = 2.0 * bellyK - 1.0;
    float belly = 0.88 * sqrt(max(0.18, 1.0 - 0.20 * bShift * bShift));

    float waistBlend = smoothstep(0.795, 0.835, t);
    float botK = clamp((t - 0.815) / 0.135, 0.0, 1.0);
    float botCrown = mix(0.76, 0.86, smoothstep(0.0, 0.25, botK)) - 0.30 * pow(botK, 1.7);
    float tipBlend = smoothstep(0.935, 1.0, t);

    float r = mix(topNeck + topRing, belly, smoothstep(0.145, 0.185, t));
    if (t < 0.155) r = topNeck + topRing;
    r = mix(r, botCrown, waistBlend);
    return mix(r, 0.26, tipBlend);
  }
}

vec3 studioSoftbox(vec3 Ncoat, vec3 V, vec3 L, vec3 rimL, vec3 lCol, float gloss) {
  vec3 R = reflect(-V, Ncoat);
  vec3 boxUp = normalize(vec3(0.24, 0.91, -0.33));
  vec3 boxRight = normalize(cross(boxUp, L));
  vec2 proj = vec2(dot(R, boxRight), dot(R, boxUp));
  float facing = max(dot(R, L), 0.0);

  vec2 q = abs(proj) / vec2(0.16, 0.38) - vec2(0.45);
  float stripDist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
  float softbox = exp(-max(stripDist, 0.0) * max(stripDist, 0.0) * mix(3.2, 6.2, gloss)) *
      smoothstep(0.38, 0.85, facing);

  vec3 H = normalize(L + V);
  float ndoth = max(dot(Ncoat, H), 0.0);
  float ndotv = max(dot(Ncoat, V), 0.03);
  float hotCore = pow(ndoth, mix(140.0, 290.0, gloss)) * 1.45;
  float silkAura = pow(ndoth, 28.0) * 0.18;

  float rimFres = pow(1.0 - ndotv, 4.9) * smoothstep(0.05, 0.86, dot(Ncoat, rimL));
  float wrapEdge = pow(1.0 - ndotv, 4.2) * 0.11;

  return lCol * (softbox * 1.18 + hotCore + silkAura) +
      mix(vec3(0.76, 0.86, 0.98), lCol, 0.25) * (rimFres * 0.74) +
      vec3(0.28, 0.30, 0.32) * wrapEdge;
}

vec3 metalEnv(vec3 R, vec3 L, vec3 rimL, vec3 lCol) {
  float k1 = pow(max(dot(R, L), 0.0), 16.0) * 0.80 +
      pow(max(dot(R, L), 0.0), 95.0) * 1.75;
  float k2 = pow(max(dot(R, rimL), 0.0), 14.0) * 0.72;
  float band = smoothstep(0.18, 0.55, abs(R.y + 0.12)) * 0.18;
  float sky = smoothstep(-0.25, 0.80, -R.y) * 0.16;
  return lCol * k1 + vec3(0.78, 0.86, 0.98) * k2 + vec3(band + sky);
}

float hatimeRingMask(float t) {
  float topBand = smoothstep(0.060, 0.068, t) * (1.0 - smoothstep(0.145, 0.154, t));
  float topPin = smoothstep(0.172, 0.177, t) * (1.0 - smoothstep(0.184, 0.189, t));
  float botPin = smoothstep(0.812, 0.817, t) * (1.0 - smoothstep(0.824, 0.829, t));
  float botBand = smoothstep(0.842, 0.850, t) * (1.0 - smoothstep(0.930, 0.938, t));
  return clamp(topBand + topPin + botPin + botBand, 0.0, 1.0);
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 rel = px - uCenter;

  float t = (rel.y / max(uHalfSize.y, 1.0)) * 0.5 + 0.5;
  if (t < -0.02 || t > 1.02) {
    fragColor = vec4(0.0);
    return;
  }

  float tClamped = clamp(t, 0.0, 1.0);
  float profR = imameProfile(tClamped, uImameShape);
  float halfW = max(uHalfSize.x * profR, 1.5);
  float nx = rel.x / halfW;

  float dEndY = min(t, 1.0 - t) * (2.0 * uHalfSize.y);
  float dSideX = (1.0 - abs(nx)) * halfW;
  float dEdge = min(dSideX, dEndY);
  float alpha = smoothstep(-1.1, 1.1, dEdge) * uFocusAlpha;
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  nx = clamp(nx, -1.0, 1.0);
  float nz = sqrt(max(0.0, 1.0 - nx * nx));

  float epsT = 0.003;
  float dRdt = (imameProfile(clamp(tClamped + epsT, 0.0, 1.0), uImameShape) -
      imameProfile(clamp(tClamped - epsT, 0.0, 1.0), uImameShape)) / (2.0 * epsT);
  float slopeY = -dRdt * (uHalfSize.x / max(2.0 * uHalfSize.y, 1.0));
  vec3 Ngeom = normalize(vec3(nx, slopeY, nz));
  vec3 Ncoat = Ngeom;

  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 L = normalize(uLightDir);
  vec3 rimL = normalize(vec3(0.84, 0.20, 0.50));
  float ndotv = max(dot(Ncoat, V), 0.03);
  float ndotlCoat = max(dot(Ncoat, L), 0.0);

  float phi = atan(nx, max(nz, 0.05));
  float texU = fract((phi + uSpin) / (2.0 * PI) + 0.5);
  float texV = clamp(tClamped, 0.01, 0.99);
  vec2 refShift = (uMaterialId < 0.5)
      ? vec2(-Ncoat.x * 0.012, Ncoat.y * 0.012)
      : vec2(-Ncoat.x * 0.055, Ncoat.y * 0.055);
  vec2 stoneUv = vec2(fract(texU + refShift.x), clamp(texV + refShift.y, 0.01, 0.99));

  vec3 stoneTex = texture(uStoneTex, stoneUv).rgb;
  float duS = 0.003;
  float dvS = 0.003;
  float sR = luma(texture(uStoneTex, vec2(fract(stoneUv.x + duS), stoneUv.y)).rgb);
  float sL = luma(texture(uStoneTex, vec2(fract(stoneUv.x - duS), stoneUv.y)).rgb);
  float sD = luma(texture(uStoneTex, vec2(stoneUv.x, clamp(stoneUv.y + dvS, 0.01, 0.99))).rgb);
  float sU = luma(texture(uStoneTex, vec2(stoneUv.x, clamp(stoneUv.y - dvS, 0.01, 0.99))).rgb);
  vec3 Ninner = normalize(Ngeom + vec3(sL - sR, sU - sD, 0.0) * 0.15);
  float ndotlInner = max(dot(Ninner, L), 0.0);

  float relPhi = phi - uSpin;
  relPhi = mod(relPhi + PI, 2.0 * PI) - PI;
  float boxHalf = max(uHalfSize.y * 0.67, 1.0);
  float glyphU = 0.5 + (relPhi * uHalfSize.x * 0.86) / (2.0 * boxHalf);
  float glyphV = 0.5 + ((tClamped - 0.50) * (2.0 * uHalfSize.y)) / (2.0 * boxHalf);

  float gRaw = 0.0;
  float dgx = 0.0;
  float dgy = 0.0;
  float gShadowSrc = 0.0;

  if (abs(relPhi) < 1.32 && glyphU > 0.02 && glyphU < 0.98 &&
      glyphV > 0.02 && glyphV < 0.98) {
    float gStep = 0.0046;
    gRaw = texture(uGlyphMask, vec2(glyphU, glyphV)).r;
    float gR = texture(uGlyphMask, vec2(glyphU + gStep, glyphV)).r;
    float gL = texture(uGlyphMask, vec2(glyphU - gStep, glyphV)).r;
    float gD = texture(uGlyphMask, vec2(glyphU, glyphV + gStep)).r;
    float gU = texture(uGlyphMask, vec2(glyphU, glyphV - gStep)).r;
    dgx = (gL - gR) * 1.85;
    dgy = (gU - gD) * 1.85;
    gShadowSrc = texture(uGlyphMask, vec2(glyphU - 0.007, glyphV - 0.007)).r;
  }

  float ringM = hatimeRingMask(tClamped);
  float glyphM = smoothstep(0.24, 0.54, gRaw);
  float metalMask = max(ringM, glyphM);

  float ringEdge = smoothstep(0.064, 0.072, tClamped) * (1.0 - smoothstep(0.072, 0.080, tClamped)) +
      smoothstep(0.136, 0.144, tClamped) * (1.0 - smoothstep(0.144, 0.152, tClamped)) +
      smoothstep(0.844, 0.852, tClamped) * (1.0 - smoothstep(0.852, 0.860, tClamped)) +
      smoothstep(0.922, 0.930, tClamped) * (1.0 - smoothstep(0.930, 0.938, tClamped));
  float milgrain = cos((phi + uSpin) * 28.0) * ringEdge * 0.35;

  float ringUp = hatimeRingMask(clamp(tClamped - 0.004, 0.0, 1.0));
  float ringDn = hatimeRingMask(clamp(tClamped + 0.004, 0.0, 1.0));
  float dRingY = (ringUp - ringDn) * 0.9;

  vec3 Nmetal = normalize(Ngeom + vec3(dgx * uCraftDir + milgrain, dgy * uCraftDir + dRingY, 0.0) * 1.25);

  vec3 stoneCol = vec3(0.0);
  vec3 stoneBounce = vec3(0.0);
  {
    bool matDone = false;
    if (uMaterialId < 0.5) {
      matDone = true;
      float texLum = luma(stoneTex);
      float vein = smoothstep(0.34, 0.72, texLum) *
          (0.58 + 0.42 * smoothstep(0.18, 0.82, stoneTex.r - stoneTex.b + 0.5));
      float edgeWarmth = pow(1.0 - ndotv, 2.35);
      vec3 jetBody = mix(vec3(0.006, 0.007, 0.009), uBaseCol * 0.34, 0.42);
      vec3 warmVein = mix(vec3(0.022, 0.014, 0.008), vec3(0.090, 0.050, 0.018), vein) *
          vein * (0.18 + edgeWarmth * 0.54);
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.91);
      float bodyLight = 0.26 + 0.88 * pow(ndotlCoat, 1.45);
      stoneCol = jetBody * bodyLight * uLightColor + warmVein + glassHi * 0.82;
      stoneCol += mix(vec3(0.10, 0.12, 0.15), vec3(0.13, 0.085, 0.035), vein) *
          edgeWarmth * 0.26;
      stoneBounce = vec3(0.070, 0.075, 0.085);
    }
    if (!matDone && (uMaterialId < 1.5 || (uMaterialId >= 2.5 && uMaterialId < 3.5) || (uMaterialId >= 12.5 && uMaterialId < 13.5))) {
      matDone = true;
      bool isBal = (uMaterialId >= 2.5 && uMaterialId < 3.5);
      bool isVisne = (uMaterialId >= 12.5);
      float crystal = smoothstep(0.14, 0.88, luma(stoneTex));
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
      opticalDepth = max(opticalDepth * mix(1.18, 0.82, crystal), 0.10);

      vec3 transmittance = exp(-sigma * opticalDepth);
      vec3 glassBody = transmittance * (0.86 + 1.10 * oppLight * smoothstep(0.06, 0.78, nz)) * uLightColor;

      float boreZone = smoothstep(0.15, 0.23, tClamped) * (1.0 - smoothstep(0.77, 0.85, tClamped));
      float pinch = mix(0.68, 1.14, smoothstep(0.85, 0.50, tClamped) * smoothstep(0.15, 0.50, tClamped));
      float boreX = (nx * (1.0 - 0.30 * nz)) / pinch;
      float cordSoft = smoothstep(0.13, 0.015, abs(boreX)) * smoothstep(0.08, 0.45, nz) * boreZone;
      float twistCord = 0.5 + 0.5 * sin(tClamped * 95.0 + boreX * 16.0);
      float boreEdgeGlint = exp(-pow((boreX + 0.090) / 0.030, 2.0)) *
          smoothstep(0.10, 0.60, nz) * boreZone * (0.20 + 0.35 * oppLight);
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

      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.97);
      float thinRim = pow(1.0 - ndotv, 4.9);
      vec3 rimGlowCol = isVisne
          ? vec3(0.92, 0.14, 0.30)
          : (isBal ? vec3(1.00, 0.76, 0.22) : vec3(0.95, 0.26, 0.06));
      stoneCol = glassBody + causticGlow + glassHi * 1.08 + rimGlowCol * (thinRim * 0.38);
      stoneBounce = isVisne
          ? vec3(0.52, 0.08, 0.16)
          : (isBal ? vec3(0.65, 0.38, 0.06) : vec3(0.55, 0.12, 0.02));
    }
    if (!matDone && uMaterialId < 2.5) {
      matDone = true;
      vec3 jadeTex = mix(stoneTex, stoneTex * vec3(0.92, 1.05, 0.96), uPatina * 0.35);
      float oppLight = pow(clamp(dot(Ncoat, -L) * 0.5 + 0.50, 0.0, 1.0), 1.55);
      float limb = smoothstep(0.05, 0.84, 1.0 - nz * 0.68);
      vec3 bodyCol = mix(
        vec3(0.012, 0.055, 0.032),
        jadeTex * mix(uBaseCol * 1.45, vec3(0.14, 0.54, 0.34), 0.42),
        0.84
      );
      vec3 mintGlow = vec3(0.18, 0.88, 0.52) * (0.18 * ndotlInner + 0.62 * oppLight * limb) * uLightColor;

      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.92);
      stoneCol = bodyCol * (0.22 + 0.86 * ndotlInner) * uLightColor + mintGlow + glassHi * 0.96;
      stoneBounce = vec3(0.08, 0.36, 0.18);
    }
    if (!matDone && uMaterialId < 4.5) {
      matDone = true;
      float swirl = smoothstep(0.18, 0.88, luma(stoneTex));
      float milkyWave = 0.5 + 0.5 * sin(texU * 12.0 + texV * 7.0 + swirl * 3.5);
      float opalescence = mix(swirl, milkyWave, 0.45) * (0.65 + 0.35 * nz);
      vec3 sigma = mix(vec3(0.14, 0.56, 3.4), vec3(0.22, 0.88, 4.8), uPatina);

      float oppLight = pow(clamp(dot(Ncoat, -L) * 0.55 + 0.45, 0.0, 1.0), 1.65);
      float opticalDepth = mix(1.9, 0.35, oppLight * smoothstep(0.05, 0.72, nz)) + (1.0 - nz * 0.65) * 0.85;
      vec3 honeyGlass = exp(-sigma * opticalDepth);
      vec3 butterMilk = mix(vec3(0.96, 0.74, 0.28), vec3(1.00, 0.90, 0.60), milkyWave);

      vec3 bodyCol = mix(honeyGlass, butterMilk * (0.28 + 0.78 * ndotlInner), 0.48 * opalescence + 0.16) * uLightColor;
      float boreZone = smoothstep(0.15, 0.23, tClamped) * (1.0 - smoothstep(0.77, 0.85, tClamped));
      float pinch = mix(0.68, 1.14, smoothstep(0.85, 0.50, tClamped) * smoothstep(0.15, 0.50, tClamped));
      float boreX = (nx * (1.0 - 0.30 * nz)) / pinch;
      float faintCord = smoothstep(0.12, 0.015, abs(boreX)) * smoothstep(0.08, 0.45, nz) * boreZone * (1.0 - opalescence * 0.55);
      bodyCol *= (1.0 - faintCord * 0.28);

      vec3 causticGlow = vec3(1.00, 0.86, 0.38) * (oppLight * smoothstep(0.10, 0.78, nz) * 0.52) * uLightColor;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.94);
      stoneCol = bodyCol + causticGlow + glassHi;
      stoneBounce = vec3(0.65, 0.45, 0.14);
    }
    if (!matDone && uMaterialId < 5.5) {
      matDone = true;
      float grainStreak = smoothstep(0.20, 0.85, luma(texture(uStoneTex, vec2(fract(texU * 1.4), texV * 0.6)).rgb));
      float poreSeed = hash21(floor(vec2(texU * 160.0, texV * 85.0)));
      float pores = smoothstep(0.92, 0.99, poreSeed) * 0.55;
      vec3 freshWood = mix(vec3(0.32, 0.14, 0.04), vec3(0.56, 0.28, 0.09), grainStreak);
      vec3 agedEbony = mix(vec3(0.08, 0.028, 0.008), vec3(0.22, 0.09, 0.025), grainStreak);
      vec3 kukaCol = mix(freshWood, agedEbony, uPatina) * (1.0 - pores);

      float diff = pow(ndotlInner, 1.15);
      float waxGloss = 0.72 + 0.24 * uPatina;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, waxGloss);
      stoneCol = kukaCol * (0.20 + 0.95 * diff) * uLightColor + glassHi * (0.58 + 0.38 * uPatina);
      stoneBounce = mix(vec3(0.34, 0.14, 0.04), vec3(0.12, 0.04, 0.01), uPatina);
    }
    if (!matDone && uMaterialId < 6.5) {
      matDone = true;
      float vein = smoothstep(0.25, 0.85, luma(stoneTex));
      vec3 ultramarine = mix(vec3(0.025, 0.075, 0.28), vec3(0.10, 0.25, 0.62), vein);
      float calcite = smoothstep(0.84, 0.96, luma(stoneTex)) * 0.35;
      vec3 lapisBody = mix(ultramarine, vec3(0.72, 0.78, 0.92), calcite);

      float pyriteCell = hash21(floor(vec2(texU * 135.0, texV * 185.0)));
      float pyrite = smoothstep(0.966, 0.995, pyriteCell);
      float glintFacing = pow(max(dot(Ncoat, L), 0.2), 1.4);
      vec3 goldPyrite = vec3(1.00, 0.82, 0.28) * pyrite * (0.55 + 1.85 * glintFacing);

      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.92);
      stoneCol = lapisBody * (0.22 + 0.92 * ndotlInner) * uLightColor + goldPyrite + glassHi * 0.92;
      stoneBounce = vec3(0.06, 0.16, 0.45);
    }
    if (!matDone && uMaterialId < 7.5) {
      matDone = true;
      float swirl = smoothstep(0.15, 0.88, luma(stoneTex));
      float band = 0.5 + 0.5 * sin(texV * 22.0 + swirl * 6.0 + texU * 2.5);
      float hair = smoothstep(0.86, 0.98, 0.5 + 0.5 * sin(texV * 38.0 + swirl * 9.0));
      vec3 agateBody = mix(vec3(0.14, 0.014, 0.012), vec3(0.56, 0.075, 0.032), band);
      agateBody = mix(agateBody, vec3(0.88, 0.42, 0.24), hair * 0.42);
      float oppLight = pow(clamp(dot(Ncoat, -L) * 0.5 + 0.50, 0.0, 1.0), 1.55);
      float limb = smoothstep(0.05, 0.84, 1.0 - nz * 0.68);
      vec3 rubyGlow = vec3(0.92, 0.16, 0.04) * (0.14 * ndotlInner + 0.58 * oppLight * limb) * uLightColor;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.94);
      stoneCol = agateBody * (0.24 + 0.92 * ndotlInner) * uLightColor + rubyGlow + glassHi * 0.96;
      stoneBounce = vec3(0.42, 0.08, 0.04);
    }
    if (!matDone && uMaterialId < 8.5) {
      matDone = true;
      float swirl = smoothstep(0.16, 0.86, luma(stoneTex));
      vec3 skyTurq = mix(vec3(0.06, 0.56, 0.64), vec3(0.24, 0.80, 0.84), swirl);
      vec3 patGreen = mix(vec3(0.05, 0.48, 0.45), vec3(0.18, 0.70, 0.62), swirl);
      vec3 baseTurq = mix(skyTurq, patGreen, uPatina);
      float matrixDist = abs(luma(stoneTex) - 0.52);
      float spiderVein = smoothstep(0.055, 0.014, matrixDist) *
          smoothstep(0.25, 0.80, hash21(floor(vec2(texU * 36.0, texV * 54.0))) + 0.35);
      vec3 turqBody = mix(baseTurq, vec3(0.11, 0.07, 0.04), spiderVein * 0.86);
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.84);
      stoneCol = turqBody * (0.24 + 0.88 * ndotlInner) * uLightColor + glassHi * 0.82;
      stoneBounce = vec3(0.08, 0.40, 0.44);
    }
    if (!matDone && uMaterialId < 9.5) {
      matDone = true;
      float fiber = 0.5 + 0.5 * sin(texV * 44.0 + sin(phi + uSpin) * 1.4 + luma(stoneTex) * 3.8);
      vec3 bronzeBase = mix(vec3(0.10, 0.042, 0.008), vec3(0.42, 0.20, 0.04), fiber);
      vec3 H = normalize(L + V);
      float chatBand = exp(-pow(dot(Ncoat, vec3(0.0, 1.0, 0.0)) * 3.4 - H.y * 2.2, 2.0)) *
          smoothstep(0.15, 0.75, nz);
      vec3 silkSheen = vec3(1.00, 0.72, 0.18) * chatBand * (0.45 + 0.55 * fiber) * 0.92 * uLightColor;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.93);
      stoneCol = bronzeBase * (0.22 + 0.88 * ndotlInner) * uLightColor + silkSheen + glassHi * 0.92;
      stoneBounce = vec3(0.45, 0.24, 0.04);
    }
    if (!matDone && uMaterialId < 10.5) {
      matDone = true;
      float swirl = smoothstep(0.18, 0.86, luma(stoneTex));
      vec3 pearlBase = mix(vec3(0.68, 0.65, 0.59), vec3(0.84, 0.81, 0.75), swirl);
      float iridPhase = ndotv * 1.45 + swirl * 0.45;
      vec3 irid = 0.5 + 0.5 * cos(6.28318 * (iridPhase + vec3(0.0, 0.33, 0.67)));
      float iridStrength = pow(1.0 - ndotv, 1.35) * 0.22;
      vec3 nacre = pearlBase * (0.30 + 0.62 * ndotlInner) * uLightColor +
          irid * iridStrength * uLightColor;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.86);
      stoneCol = nacre * 0.86 + glassHi * 0.68;
      stoneBounce = vec3(0.36, 0.34, 0.31);
    }
    if (!matDone && uMaterialId < 11.5) {
      matDone = true;
      float crystal = smoothstep(0.14, 0.88, luma(stoneTex));
      vec3 sigma = mix(vec3(1.15, 3.85, 0.62), vec3(1.45, 4.45, 0.85), uPatina);
      float oppLight = pow(clamp(dot(Ncoat, -L) * 0.55 + 0.45, 0.0, 1.0), 1.75);
      float forwardScatter = pow(clamp(ndotlCoat * 0.70 + 0.22, 0.0, 1.0), 1.35);
      float rimThick = 1.0 - nz * 0.65;
      float opticalDepth = mix(2.15, 0.36, oppLight * smoothstep(0.05, 0.72, nz)) +
          rimThick * 1.08 - forwardScatter * 0.52;
      opticalDepth = max(opticalDepth * mix(1.15, 0.84, crystal), 0.12);

      vec3 transmittance = exp(-sigma * opticalDepth);
      vec3 glassBody = transmittance * (0.88 + 1.06 * oppLight * smoothstep(0.06, 0.78, nz)) * uLightColor;

      float boreZone = smoothstep(0.15, 0.23, tClamped) * (1.0 - smoothstep(0.77, 0.85, tClamped));
      float pinch = mix(0.68, 1.14, smoothstep(0.85, 0.50, tClamped) * smoothstep(0.15, 0.50, tClamped));
      float boreX = (nx * (1.0 - 0.30 * nz)) / pinch;
      float cordSoft = smoothstep(0.13, 0.015, abs(boreX)) * smoothstep(0.08, 0.45, nz) * boreZone;
      float twistCord = 0.5 + 0.5 * sin(tClamped * 95.0 + boreX * 16.0);
      float boreEdgeGlint = exp(-pow((boreX + 0.090) / 0.030, 2.0)) *
          smoothstep(0.10, 0.60, nz) * boreZone * (0.20 + 0.35 * oppLight);
      glassBody *= (1.0 - cordSoft * (0.44 + 0.16 * twistCord));
      glassBody += vec3(0.84, 0.52, 1.00) * boreEdgeGlint;

      float backWallArc = smoothstep(0.07, 0.34, nz) * smoothstep(0.64, 0.28, nz) *
          pow(clamp(dot(Ncoat, -L), 0.0, 1.0), 1.35);
      vec3 causticGlow = (vec3(0.76, 0.38, 1.00) * (backWallArc * 0.84) +
          vec3(0.60, 0.22, 0.96) * (oppLight * smoothstep(0.12, 0.80, nz) * 0.42)) * uLightColor;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.97);
      float thinRim = pow(1.0 - ndotv, 4.9);
      stoneCol = glassBody + causticGlow + glassHi * 1.06 + vec3(0.68, 0.26, 0.95) * (thinRim * 0.36);
      stoneBounce = vec3(0.42, 0.14, 0.68);
    }
    if (!matDone && uMaterialId < 12.5) {
      matDone = true;
      float grainStreak = 0.5 + 0.5 * sin(texU * 24.0 + sin(texV * 9.0) * 1.8 + luma(stoneTex) * 2.5);
      float poreSeed = hash21(floor(vec2(texU * 150.0, texV * 88.0)));
      float pores = smoothstep(0.93, 0.99, poreSeed) * 0.48;
      vec3 freshRose = mix(vec3(0.24, 0.055, 0.032), vec3(0.52, 0.14, 0.075), grainStreak);
      vec3 agedBurgundy = mix(vec3(0.11, 0.018, 0.012), vec3(0.30, 0.065, 0.038), grainStreak);
      vec3 roseCol = mix(freshRose, agedBurgundy, uPatina) * (1.0 - pores);

      float diff = pow(ndotlInner, 1.12);
      float waxGloss = 0.78 + 0.16 * uPatina;
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, waxGloss);
      stoneCol = roseCol * (0.20 + 0.92 * diff) * uLightColor + glassHi * (0.62 + 0.32 * uPatina);
      stoneBounce = mix(vec3(0.32, 0.08, 0.04), vec3(0.16, 0.03, 0.02), uPatina);
    }
    if (!matDone && uMaterialId < 14.5) {
      matDone = true;
      float ringCoord = length(vec2((texU - 0.5) * 2.4, (texV - 0.5) * 2.0)) * 18.0 + luma(stoneTex) * 5.2;
      float bands = 0.5 + 0.5 * sin(ringCoord + sin(ringCoord * 0.45) * 1.4);
      float fineBand = 0.5 + 0.5 * sin(ringCoord * 3.1 + texU * 8.0);
      vec3 malCol = mix(vec3(0.012, 0.09, 0.038), vec3(0.04, 0.38, 0.16), smoothstep(0.15, 0.85, bands));
      malCol = mix(malCol, vec3(0.24, 0.72, 0.40), smoothstep(0.68, 0.96, fineBand) * 0.55);
      vec3 glassHi = studioSoftbox(Ncoat, V, L, rimL, uLightColor, 0.90);
      stoneCol = malCol * (0.22 + 0.90 * ndotlInner) * uLightColor + glassHi * 0.90;
      stoneBounce = vec3(0.05, 0.34, 0.14);
    }
    if (!matDone && uMaterialId < 15.5) {
      matDone = true;
      float latheGrain = 0.92 + 0.08 * sin(tClamped * 190.0 + luma(stoneTex) * 2.0);
      vec3 f0 = vec3(0.94, 0.96, 0.99);
      vec3 darkSilver = vec3(0.09, 0.105, 0.135);
      vec3 envS = metalEnv(reflect(-V, Ncoat), L, rimL, uLightColor);
      float fresS = pow(1.0 - ndotv, 3.8);
      stoneCol = (darkSilver * (0.34 + 0.90 * ndotlCoat) +
          f0 * (0.44 * ndotlCoat + envS * 1.28 + fresS * 0.48)) * latheGrain;
      stoneBounce = vec3(0.26, 0.28, 0.32);
    }
    if (!matDone) {
      // 16: Saf Altin (24K polished solid gold, base #D4AF37, metalness 1.0, roughness 0.18, zero emission)
      float brushLathe = 0.95 + 0.05 * sin(tClamped * 220.0 + luma(stoneTex) * 2.4);
      float microScratch = hash21(floor(vec2(texU * 190.0, tClamped * 120.0)));
      float scratchMod = mix(0.93, 1.04, smoothstep(0.75, 0.98, microScratch));
      vec3 f0Gold = vec3(0.831, 0.686, 0.216);
      vec3 deepGold = vec3(0.085, 0.058, 0.010);
      vec3 Ng = normalize(Ncoat + vec3(0.0, (microScratch - 0.5) * 0.035, 0.0));
      vec3 envG = metalEnv(reflect(-V, Ng), L, rimL, uLightColor);
      float ndlG = max(dot(Ng, L), 0.0);
      float fresG = pow(1.0 - max(dot(Ng, V), 0.04), 4.2);
      stoneCol = (deepGold * (0.28 + 0.85 * ndlG) +
          f0Gold * (0.36 * ndlG + envG * 1.18 + fresG * 0.42)) * brushLathe * scratchMod;
      stoneBounce = vec3(0.32, 0.24, 0.06);
    }

    if (uCraftDir > 0.0) {
      float dropShad = smoothstep(0.25, 0.75, gShadowSrc) * (1.0 - glyphM);
      stoneCol *= (1.0 - 0.74 * dropShad);
    }
  }

  vec3 metalCol = vec3(0.0);
  {
    vec3 Rm = reflect(-V, Nmetal);
    float ndotlM = max(dot(Nmetal, L), 0.0);
    float fresM = pow(1.0 - max(dot(Nmetal, V), 0.04), 3.8);
    vec3 f0 = uMetalType < 0.5
        ? vec3(1.00, 0.79, 0.34)
        : vec3(0.93, 0.95, 0.98);
    vec3 darkMetal = uMetalType < 0.5
        ? vec3(0.11, 0.055, 0.008)
        : vec3(0.08, 0.095, 0.125);
    vec3 envM = metalEnv(Rm, L, rimL, uLightColor);
    float cavity = (uCraftDir < 0.0 && glyphM > 0.1) ? 0.66 : 1.0;

    metalCol = (darkMetal * (0.34 + 0.90 * ndotlM) +
        f0 * (0.44 * ndotlM + envM * 1.25 + fresM * 0.46 + glyphM * 0.24) +
        stoneBounce * (ringM * 0.18)) * cavity;
  }

  vec3 col = mix(stoneCol, metalCol, metalMask);
  col = acesFilm(col * 1.08);
  fragColor = vec4(col * alpha, alpha);
}
