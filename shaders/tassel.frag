#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uPivot;
uniform float uAngle;
uniform float uScale;
uniform float uStyle;   // 0 silver 1 gold 2 silk 3 engraved 4 sirma 5 kamci 6 boncuklu
uniform float uTip;     // 0 drop 1 crescent+star 2 tulip 3 pearl
uniform float uFocusAlpha;
uniform vec3 uLightDir;
uniform vec3 uLightColor;
uniform float uTime;
uniform float uAngVel;
uniform vec3 uSilkCol;
uniform vec3 uBeadCol;

out vec4 fragColor;

const float PI = 3.14159265;

// Style parameters (assigned once in main).
float gSilk = 0.0;
float gWhip = 0.0;
float gSirma = 0.0;
float gEng = 0.0;
float gGold = 0.0;
float gMetal = 0.0;
float gTheta = 0.0;
float gOmega = 0.0;
float gTime = 0.0;
float gPx = 0.01;

vec3 acesFilm(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

float h11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

vec4 h14(float p) {
  vec4 p4 = fract(vec4(p) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
  p4 += dot(p4, p4.wzxy + 33.33);
  return fract((p4.xxyz + p4.yzzw) * p4.zywx);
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

float sdVesica(vec2 p, float r, float d) {
  p = abs(p);
  float b = sqrt(max(r * r - d * d, 0.0001));
  return ((p.y - b) * d > p.x * b) ? length(p - vec2(0.0, b)) : length(p - vec2(-d, 0.0)) - r;
}

vec3 metalEnv(vec3 R, vec3 L, vec3 rimL, vec3 lCol) {
  float k1 = pow(max(dot(R, L), 0.0), 16.0) * 0.80 +
      pow(max(dot(R, L), 0.0), 95.0) * 1.75;
  float k2 = pow(max(dot(R, rimL), 0.0), 14.0) * 0.72;
  float band = smoothstep(0.18, 0.55, abs(R.y + 0.12)) * 0.18;
  return lCol * k1 + vec3(0.78, 0.86, 0.98) * k2 + vec3(band);
}

vec3 metalShade(vec3 N, vec3 f0, vec3 shadowCol, float mt) {
  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 L = normalize(uLightDir);
  vec3 rimL = normalize(vec3(0.84, 0.20, 0.50));
  vec3 R = reflect(-V, N);
  float ndotl = max(dot(N, L), 0.0);
  float fresnel = pow(1.0 - max(dot(N, V), 0.04), 3.6);
  vec3 envM = metalEnv(R, L, rimL, uLightColor);
  return (shadowCol * (0.32 + 0.90 * ndotl) +
      f0 * (0.44 * ndotl + envM * 1.25 + fresnel * 0.48)) * mt;
}

// Kajiya-Kay style anisotropic silk: primary white lobe + shifted tinted lobe.
vec3 silkShade(vec3 N, vec3 T, vec3 base, float sh) {
  vec3 L = normalize(uLightDir);
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  vec3 t1 = normalize(T + N * (0.36 + sh));
  vec3 t2 = normalize(T + N * (0.10 + sh));
  float th1 = dot(t1, H);
  float th2 = dot(t2, H);
  float s1 = exp(-th1 * th1 * 420.0);
  float s2 = exp(-th2 * th2 * 70.0);
  float tl = dot(T, L);
  float kk = sqrt(max(1.0 - tl * tl, 0.0));
  float lam = clamp(dot(N, L) * 0.5 + 0.5, 0.0, 1.0);
  float lit = smoothstep(-0.25, 0.35, dot(N, L));
  float diff = mix(lam * lam, kk, 0.35);
  vec3 tint = base * 1.6;
  float fres = pow(1.0 - clamp(N.z, 0.0, 1.0), 2.2);
  return base * (0.20 + 1.00 * diff) * uLightColor +
      uLightColor * s1 * 0.32 * lit +
      tint * s2 * 0.13 * lit +
      base * fres * 0.22;
}

void over(inout vec3 c, inout float a, vec3 src, float sa) {
  c = c * (1.0 - sa) + src * sa;
  a = a * (1.0 - sa) + sa;
}

// ---------------------------------------------------------------- body
float skirtHW(float y) {
  if (gWhip > 0.5) {
    float kk = clamp((y - 0.28) / 0.74, 0.0, 1.0);
    return mix(0.052, 0.088, smoothstep(0.0, 0.32, kk)) *
        (1.0 - smoothstep(0.30, 1.0, kk)) + 0.010;
  }
  float k = clamp((y - 0.28) / 0.61, 0.0, 1.0);
  float w = mix(0.096, 0.170, pow(k, 0.72));
  if (gSirma > 0.5) w *= 0.92;
  return w * (1.0 - 0.07 * smoothstep(0.75, 1.0, k));
}

float fiberX(vec4 r, float lf, float y) {
  float k = clamp((y - 0.28) / 0.62, 0.0, 1.0);
  float xr = r.x * 2.0 - 1.0;
  float lock = floor((xr * 0.5 + 0.5) * 6.0);
  xr = clamp(xr + (h11(lock + 17.0) - 0.5) * 0.5, -1.0, 1.0);
  float x = xr * skirtHW(y) * (0.90 + 0.05 * lf);
  x += (r.z - 0.5) * 0.075 * pow(k, 1.4) * (1.0 - gWhip * 0.7);
  x += sin(y * (9.0 + 10.0 * r.y) + r.w * 6.2832) * 0.011 * (0.25 + k) * (1.0 - gMetal * 0.6);
  float h = clamp((y - 0.28) / 0.62, 0.0, 1.0);
  float h2 = h * h;
  float soft = 1.0 - gMetal * 0.45;
  x -= gTheta * (0.20 + 0.24 * r.y) * (y - 0.28) * h * soft;
  x -= gOmega * (0.030 + 0.034 * r.w) * h2 * soft;
  x += sin(gTime * 8.0 + r.z * 6.2832 + y * 6.0) * 0.011 * h2 *
      clamp(abs(gOmega) * 0.8, 0.0, 1.0) * soft;
  return x;
}

float capHW(float y) {
  float k = y / 0.285;
  return 0.034 + 0.018 * smoothstep(0.0, 0.10, k) +
      0.068 * smoothstep(0.08, 0.40, k) -
      0.020 * smoothstep(0.45, 0.78, k) +
      0.024 * smoothstep(0.80, 0.86, k);
}

// ---------------------------------------------------------------- finial
float tulipBase(vec2 q, float id) {
  // q is relative to the calyx centre.
  if (id < 0.5) {
    return sdVesica(q - vec2(0.0, -0.205), 0.34, 0.285);
  } else if (id < 2.5) {
    float s = id < 1.5 ? -1.0 : 1.0;
    vec2 o = q - vec2(s * 0.030, -0.035);
    float a = s * 0.52;
    vec2 rp = vec2(o.x * cos(a) - o.y * sin(a), o.x * sin(a) + o.y * cos(a));
    return sdVesica(rp - vec2(0.0, -0.150), 0.30, 0.250);
  }
  float w = mix(0.020, 0.064, smoothstep(0.045, -0.045, q.y));
  float cup = max(abs(q.x) - w, abs(q.y - 0.012) - 0.050);
  return cup - 0.006;
}

// Hanging tulip: calyx on top, petals open downward.
float tulipPart(vec2 q, float id) {
  return tulipBase(vec2(q.x, -q.y), id);
}

float dropHW(float y) {
  float ty = (y - 0.88) / 0.42;
  return max(mix(0.052, 0.125, sin(clamp(ty, 0.0, 1.0) * PI * 0.82)) *
      (1.0 - pow(max(ty - 0.55, 0.0), 2.0) * 1.4), 0.001);
}

float dropSdf(vec2 q) {
  float ty = (q.y - 0.88) / 0.42;
  float dropW = mix(0.052, 0.125, sin(clamp(ty, 0.0, 1.0) * PI * 0.82)) *
      (1.0 - pow(max(ty - 0.55, 0.0), 2.0) * 1.4);
  float s = abs(q.x) - max(dropW, 0.001);
  s = max(s, ty - 0.98);
  return max(s, -ty);
}

float crescentStarSdf(vec2 q) {
  vec2 cp = vec2(q.x, q.y - 1.13);
  float outerC = length(cp) - 0.145;
  float innerC = length(cp - vec2(0.048, 0.0)) - 0.110;
  float crescent = max(outerC, -innerC);
  float star = sdStar5(cp - vec2(0.088, 0.0), 0.052, 0.44);
  return min(crescent, star);
}

float finSdf(vec2 q, float tip) {
  vec2 cq = vec2(q.x / 0.050, (q.y - 0.895) / 0.030);
  float collar = (length(cq) - 1.0) * 0.030;
  float stem = max(abs(q.x) - 0.013, max(0.88 - q.y, q.y - 1.06));
  float s = min(collar, stem);
  if (tip < 0.5) {
    s = min(s, dropSdf(q));
  } else if (tip < 1.5) {
    s = min(s, crescentStarSdf(q));
  } else if (tip < 2.5) {
    vec2 t = q - vec2(0.0, 0.99);
    s = min(s, min(min(tulipPart(t, 0.0), tulipPart(t, 1.0)),
        min(tulipPart(t, 2.0), tulipPart(t, 3.0))));
  } else {
    float ball = length(q - vec2(0.0, 1.14)) - 0.118;
    float cap = max(abs(q.x) - 0.036, abs(q.y - 1.012) - 0.022);
    s = min(s, min(ball, cap));
  }
  return s;
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 d = (px - uPivot) / max(uScale, 1.0);
  gPx = 1.0 / max(uScale, 1.0);

  float ca = cos(uAngle);
  float sa = sin(uAngle);
  vec2 p = vec2(d.x * ca + d.y * sa, -d.x * sa + d.y * ca);

  if (abs(p.x) > 0.5 || p.y < -0.05 || p.y > 1.56) {
    fragColor = vec4(0.0);
    return;
  }

  float st = uStyle;
  gSilk = (abs(st - 2.0) < 0.5 || abs(st - 5.0) < 0.5 || abs(st - 6.0) < 0.5) ? 1.0 : 0.0;
  gWhip = abs(st - 5.0) < 0.5 ? 1.0 : 0.0;
  gSirma = abs(st - 4.0) < 0.5 ? 1.0 : 0.0;
  gEng = abs(st - 3.0) < 0.5 ? 1.0 : 0.0;
  float isBead = abs(st - 6.0) < 0.5 ? 1.0 : 0.0;
  gGold = (abs(st - 1.0) < 0.5 || gSirma > 0.5) ? 1.0 : 0.0;
  gMetal = 1.0 - gSilk;
  gTheta = uAngle;
  gOmega = uAngVel;
  gTime = uTime;

  float tipShift = gWhip > 0.5 ? 0.14 : 0.0;
  float aa = gPx * 0.8;

  vec3 L = normalize(uLightDir);
  vec3 silkCol = uSilkCol;
  vec3 silverF0 = vec3(0.93, 0.95, 0.98);
  vec3 goldF0 = vec3(1.00, 0.79, 0.34);
  vec3 silverSh = vec3(0.08, 0.095, 0.125);
  vec3 goldSh = vec3(0.11, 0.055, 0.008);

  vec3 accC = vec3(0.0);
  float accA = 0.0;

  // The tip hangs from a central core that lags gently behind the swing.
  float coreBend = -(gTheta * 0.16 + gOmega * 0.035) *
      pow(clamp((p.y - 0.28) / 0.7, 0.0, 1.2), 2.0);

  // ---- central core cord (back-most): ties the tip to the cap.
  {
    float y = p.y;
    float cov = clamp((0.0085 + aa * 0.5 - abs(p.x - coreBend)) / aa, 0.0, 1.0) *
        smoothstep(0.18, 0.30, y) *
        (1.0 - smoothstep(0.98 + tipShift, 1.04 + tipShift, y));
    if (cov > 0.002) {
      float u = clamp((p.x - coreBend) / 0.0085, -1.0, 1.0);
      vec3 base = gSilk > 0.5 ? silkCol * 0.45
          : (gGold > 0.5 ? goldF0 : silverF0) * 0.30;
      float ao = 0.45 + 0.35 * smoothstep(0.28, 0.6, y);
      over(accC, accA, base * (0.6 + 0.4 * (1.0 - abs(u))) * ao, cov);
    }
  }

  // ---- fibres: 3 depth layers x 20 individual strands
  if (p.y > 0.14 && p.y < 1.14 + tipShift) {
    float y = p.y;
    float density = gSilk > 0.5 ? (gWhip > 0.5 ? 0.92 : 1.0)
        : (gSirma > 0.5 ? 1.0 : 0.62);
    for (int l = 0; l < 3; l++) {
      float lf = float(l);
      float depthShade = 0.50 + 0.25 * lf;
      float soft = 1.0 + (2.0 - lf) * 0.35;
      for (int j = 0; j < 20; j++) {
        float id = float(l * 20 + j);
        vec4 r = h14(id + 1.0);
        vec4 r2 = h14(id * 1.7 + 31.0);
        if (r2.w > density) continue;

        float wBase;
        if (gSilk > 0.5) wBase = mix(0.0062, 0.0105, r2.y);
        else if (gSirma > 0.5) wBase = mix(0.0042, 0.0070, r2.y);
        else wBase = mix(0.0085, 0.0140, r2.y);
        if (gWhip > 0.5) wBase *= 0.85;

        float endY;
        if (gWhip > 0.5) endY = 1.03 + (r2.x - 0.55) * 0.20;
        else endY = 0.915 + (r2.x - 0.5) * 0.15 - r2.z * 0.03;
        if (y > endY + 0.01) continue;

        float x = fiberX(r, lf, y);
        float dx = p.x - x;
        float taper = smoothstep(endY, endY - 0.14, y);
        float w = max(wBase * (0.30 + 0.70 * taper), 0.5 * gPx);
        float aaF = aa * soft;
        if (abs(dx) > w + aaF) continue;
        float cov = clamp((w + aaF * 0.5 - abs(dx)) / aaF, 0.0, 1.0);
        cov *= smoothstep(endY, endY - 0.05, y) * smoothstep(0.17, 0.30, y);
        cov *= mix(0.85, 1.0, taper);
        if (cov <= 0.003) continue;

        float u = clamp(dx / w, -1.0, 1.0);
        float nz = sqrt(max(1.0 - u * u * 0.6, 0.0));
        float slope = (fiberX(r, lf, y + 0.012) - x) / 0.012;

        // ambient occlusion: under the cap lip, at the roots, inside the tassel
        float ao = mix(0.30, 1.0, smoothstep(0.27, 0.50, y));
        ao *= mix(0.70, 1.0, smoothstep(0.0, 0.5, abs(x) / max(skirtHW(y), 0.02)));
        ao *= depthShade;

        vec3 col;
        if (gSilk > 0.5) {
          float vv = (r.z - 0.5) * 0.14;
          vec3 base = silkCol * (1.0 + vv) *
              vec3(1.0 + (r.y - 0.5) * 0.10, 1.0, 1.0 - (r.y - 0.5) * 0.12);
          vec3 T = normalize(vec3(slope, 1.0, 0.0));
          vec3 N = normalize(vec3(u * 0.75, 0.0, nz));
          float sh = (r.y - 0.5) * 0.30 + 0.16 * sin(y * 12.0 + r.z * 6.2832);
          col = silkShade(N, T, base, sh) * ao;
        } else {
          vec3 f0;
          vec3 shc;
          if (gEng > 0.5) {
            float glt = step(0.5, r.z);
            f0 = mix(silverF0, goldF0, glt);
            shc = mix(silverSh, goldSh, glt);
          } else if (gGold > 0.5) {
            f0 = goldF0 * (0.92 + 0.08 * r.z);
            shc = goldSh;
          } else {
            f0 = silverF0 * (0.94 + 0.06 * r.z);
            shc = silverSh;
          }
          float tiltY = 0.0;
          float mt = 1.0;
          if (gSirma > 0.5) {
            float ph = y * 44.0 + u * 2.2 + r.x * 9.0;
            float band = fract(ph);
            tiltY = (band - 0.5) * 0.9;
            mt = 0.70 + 0.30 * sin(band * PI);
          } else {
            float link = sin(y * (60.0 + 20.0 * r.y) + r.x * 6.2832);
            tiltY = link * 0.34;
            mt = 0.70 + 0.30 * (0.5 + 0.5 * link);
            if (gEng > 0.5) mt *= mix(0.55, 1.0, step(0.0, sin(y * 22.0 + r.w * 8.0)));
          }
          vec3 N = normalize(vec3(u * 0.85, tiltY, nz));
          col = metalShade(N, f0, shc, mt);
          float glt = pow(0.5 + 0.5 * sin(y * (24.0 + 14.0 * r.y) + r.z * 40.0), 26.0) *
              step(0.5, r.w);
          col += vec3(1.0, 0.96, 0.85) * glt * 1.3;
          col *= ao * 1.15;
        }
        over(accC, accA, col, cov);
      }
    }

    // ---- beads threaded on a few strands (Boncuklu)
    if (isBead > 0.5) {
      for (int b = 0; b < 10; b++) {
        float id = float(b * 6 + 3);
        float lf = floor(id / 20.0);
        vec4 r = h14(id + 1.0);
        for (int m = 0; m < 2; m++) {
          float fm = float(m);
          float by = 0.46 + 0.20 * fm + 0.16 * r.y + 0.06 * r.x;
          float bx = fiberX(r, lf, by);
          float br = 0.030 + 0.006 * r.z;
          vec2 bd = vec2(p.x - bx, y - by);
          float rr = length(bd);
          if (rr > br + aa) continue;
          float cov = clamp((br + aa * 0.5 - rr) / aa, 0.0, 1.0);
          vec2 n2 = bd / br;
          vec3 N = normalize(vec3(n2, sqrt(max(1.0 - dot(n2, n2), 0.02))));
          vec3 Hh = normalize(L + vec3(0.0, 0.0, 1.0));
          float dif = max(dot(N, L), 0.0);
          float spc = pow(max(dot(N, Hh), 0.0), 40.0);
          vec3 c = uBeadCol * (0.18 + 0.95 * dif) * uLightColor +
              uLightColor * spc * 0.8 +
              uBeadCol * pow(1.0 - N.z, 3.0) * 0.2;
          c *= mix(0.55, 1.0, smoothstep(0.30, 0.55, by));
          over(accC, accA, c, cov);
        }
      }
    }
  }

  // ---- cap (knot): wrapped / braided, rounded lip, over the strand roots
  if (p.y < 0.34) {
    float y = p.y;
    float hw = capHW(clamp(y, 0.0, 0.285));
    float rr = 0.020;
    vec2 qd = vec2(abs(p.x) - hw + rr, y - 0.285 + rr);
    float capSdf = length(max(qd, vec2(0.0))) + min(max(qd.x, qd.y), 0.0) - rr;
    float cov = clamp((aa * 0.5 - capSdf) / aa, 0.0, 1.0) * smoothstep(-0.02, 0.012, y);
    if (cov > 0.002) {
      float nx = clamp(p.x / max(hw, 0.01), -1.0, 1.0);
      float nz = sqrt(max(0.0, 1.0 - nx * nx));
      float e = 0.006;
      float dhw = (capHW(clamp(y + e, 0.0, 0.285)) - capHW(clamp(y - e, 0.0, 0.285))) /
          (2.0 * e);
      float k = y / 0.285;
      bool ring = k > 0.84;
      vec3 N = normalize(vec3(nx, -dhw * 0.9 * nz, nz));
      vec3 col;
      float ang = asin(nx);
      if (ring) {
        float rk = clamp((k - 0.84) / 0.16, 0.0, 1.0);
        float tiltY = (rk - 0.5) * 1.6;
        float mil = sin(ang * 16.0);
        N = normalize(vec3(nx + mil * 0.12, tiltY * nz, nz));
        bool goldRing = gSilk > 0.5 || gGold > 0.5 || gEng > 0.5;
        col = metalShade(N, goldRing ? goldF0 : silverF0, goldRing ? goldSh : silverSh,
            0.85 + 0.15 * mil);
        col *= mix(0.55, 1.0, smoothstep(0.0, 0.5, rk));
      } else if (gSilk > 0.5) {
        // single-direction helical silk wraps
        float ph = y * 54.0 + ang * 3.2;
        float band = fract(ph);
        float v = (h11(floor(ph) + 3.0) - 0.5) * 0.12;
        float bump = sin(band * PI);
        N = normalize(vec3(nx, -dhw * 0.9 * nz + (band - 0.5) * 0.85, nz));
        vec3 T = normalize(vec3(nz, 0.22, -nx));
        vec3 base = silkCol * (1.0 + v) * (0.62 + 0.45 * pow(bump, 0.6));
        col = silkShade(N, T, base, v * 2.0);
      } else if (gSirma > 0.5) {
        float ph = y * 60.0 + ang * 3.6;
        float band = fract(ph);
        N = normalize(vec3(nx, -dhw * 0.9 * nz + (band - 0.5) * 1.1, nz));
        col = metalShade(N, goldF0, goldSh, 0.60 + 0.45 * sin(band * PI));
      } else if (gEng > 0.5) {
        // gold diamonds raised on dark oxidised silver
        vec2 g = vec2(ang * 3.4, y * 40.0);
        vec2 f = fract(g) - 0.5;
        float dia = abs(f.x) + abs(f.y);
        float raised = smoothstep(0.40, 0.33, dia);
        vec3 f0 = mix(silverF0 * 0.62, goldF0, raised);
        vec3 shc = mix(vec3(0.03, 0.03, 0.04), goldSh, raised);
        N = normalize(vec3(nx - f.x * 0.5 * raised,
            -dhw * 0.9 * nz - f.y * 0.5 * raised, nz));
        col = metalShade(N, f0, shc, mix(0.42, 1.0, raised));
      } else {
        // kazaz braid: two crossing helices
        float pa = y * 46.0 + ang * 3.0;
        float pb = y * 46.0 - ang * 3.0;
        float ba = fract(pa);
        float bb = fract(pb);
        float crossK = 0.5 + 0.5 * sin(pa * PI) * sin(pb * PI);
        N = normalize(vec3(nx + (bb - ba) * 0.3,
            -dhw * 0.9 * nz + (ba + bb - 1.0) * 0.55, nz));
        col = metalShade(N, gGold > 0.5 ? goldF0 : silverF0,
            gGold > 0.5 ? goldSh : silverSh, 0.55 + 0.5 * crossK);
      }
      // knot AO at the top
      col *= mix(0.55, 1.0, smoothstep(0.0, 0.07, y));
      over(accC, accA, col, cov);
    }
    // soft contact shadow of the lip on the strands just below
    if (p.y >= 0.285) {
      float shd = smoothstep(0.34, 0.285, p.y) * 0.45 * smoothstep(0.14, 0.0, abs(p.x));
      accC *= 1.0 - shd * accA;
    }
  }

  // ---- finial (collar, stem, tip)
  {
    vec2 q = vec2(p.x - coreBend, p.y - tipShift);
    float tip = uTip;
    if (q.y > 0.80 && q.y < 1.44 && abs(q.x) < 0.30) {
      float sdf = finSdf(q, tip);
      float cov = clamp((aa * 0.5 - sdf) / aa, 0.0, 1.0);
      if (cov > 0.002) {
        bool goldMat = gSilk > 0.5 || gGold > 0.5;
        vec3 f0 = goldMat ? goldF0 : silverF0;
        vec3 shc = goldMat ? goldSh : silverSh;
        float inner = -sdf;
        vec3 col;
        vec2 pb = q - vec2(0.0, 1.14);
        bool onPearl = tip > 2.5 && length(pb) < 0.118 + aa * 0.5;
        if (onPearl) {
          vec2 n2 = pb / 0.118;
          vec3 Np = normalize(vec3(n2, sqrt(max(1.0 - dot(n2, n2), 0.02))));
          vec3 Hh = normalize(L + vec3(0.0, 0.0, 1.0));
          float dif = clamp(dot(Np, L) * 0.6 + 0.4, 0.0, 1.0);
          float fr = pow(1.0 - Np.z, 2.0);
          vec3 irid = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + fr * 1.3 + Np.y * 0.25));
          vec3 pc = vec3(0.95, 0.93, 0.89) * (0.30 + 0.78 * dif) * uLightColor;
          col = mix(pc, pc * (0.7 + 0.6 * irid), 0.55 * (0.35 + fr));
          col += irid * fr * 0.25;
          col += uLightColor * pow(max(dot(Np, Hh), 0.0), 55.0) * 0.9;
          col += uLightColor * pow(max(dot(Np, Hh), 0.0), 8.0) * 0.10;
        } else {
          vec3 N;
          float mtl = 1.0;
          if (tip > 1.5 && tip < 2.5) {
            // tulip: shade each petal on its own, with contact shadow between them
            vec2 t = q - vec2(0.0, 0.99);
            float sC = tulipPart(t, 0.0);
            float sL = tulipPart(t, 1.0);
            float sR = tulipPart(t, 2.0);
            float sK = tulipPart(t, 3.0);
            float pid = 3.0;
            float own = sK;
            if (sL < 0.0 || sR < 0.0) {
              pid = sL < sR ? 1.0 : 2.0;
              own = min(sL, sR);
            }
            if (sC < 0.0) {
              pid = 0.0;
              own = sC;
            }
            if (pid > 0.5) mtl *= mix(0.35, 1.0, smoothstep(0.0, 0.030, sC));
            if (pid > 2.5) mtl *= mix(0.50, 1.0, smoothstep(0.0, 0.030, min(sL, sR)));
            float eps = 0.004;
            vec2 pg = vec2(
                tulipPart(t + vec2(eps, 0.0), pid) - tulipPart(t - vec2(eps, 0.0), pid),
                tulipPart(t + vec2(0.0, eps), pid) - tulipPart(t - vec2(0.0, eps), pid));
            float bev = smoothstep(0.0, 0.05, -own);
            pg = normalize(pg + vec2(0.0001)) * (1.0 - bev);
            N = normalize(vec3(pg * 1.1, 0.80));
            mtl *= 0.80 + 0.20 * smoothstep(0.0, 0.05, -own);
          } else {
            float eps = 0.004;
            vec2 g = vec2(
                finSdf(q + vec2(eps, 0.0), tip) - finSdf(q - vec2(eps, 0.0), tip),
                finSdf(q + vec2(0.0, eps), tip) - finSdf(q - vec2(0.0, eps), tip));
            g = normalize(g + vec2(0.0001));
            if (tip < 0.5 && q.y > 0.92) {
              // drop: smooth surface of revolution (no centre-line crease)
              float hwD = dropHW(q.y);
              float nxD = clamp(q.x / hwD, -1.0, 1.0);
              float nzD = sqrt(max(1.0 - nxD * nxD, 0.0));
              float dwy = (dropHW(q.y + 0.01) - dropHW(q.y - 0.01)) / 0.02;
              N = normalize(vec3(nxD, -dwy * nzD, nzD + 0.08));
              mtl *= 0.85 + 0.15 * smoothstep(0.0, 0.02, inner);
            } else if (tip > 0.5 && tip < 1.5) {
              // cut metal: flat face with a steep chamfer rim
              float bev = smoothstep(0.0, 0.016, inner);
              N = normalize(vec3(g * (1.0 - bev) * 1.7, 1.0));
              float line = smoothstep(0.004, 0.0, abs(inner - 0.034));
              mtl *= 1.0 - 0.55 * line;
              mtl *= mix(0.80, 1.0, smoothstep(0.0, 0.016, inner));
            } else {
              float bev = smoothstep(0.0, 0.07, inner);
              float domeZ = sqrt(clamp(bev, 0.05, 1.0));
              N = normalize(vec3(g * (1.0 - bev * 0.42), domeZ * 1.28));
            }
          }
          if (gEng > 0.5) {
            float bandE = step(0.0, sin(q.y * 70.0));
            f0 = mix(silverF0, goldF0, 0.45 + 0.4 * bandE);
            mtl *= mix(0.55, 1.0, bandE);
            if (q.y < 0.92) f0 = goldF0;
          }
          col = metalShade(N, f0, shc, mtl);
        }
        // gentle contact shadow where the tip meets the strands
        col *= mix(0.78, 1.0, smoothstep(0.80, 0.90, q.y));
        over(accC, accA, col, cov);
      }
    }
  }

  float alpha = accA * uFocusAlpha;
  if (alpha <= 0.002) {
    fragColor = vec4(0.0);
    return;
  }
  vec3 straight = accC / max(accA, 0.0001);
  vec3 outc = acesFilm(straight * 1.08);
  fragColor = vec4(outc * alpha, alpha);
}
