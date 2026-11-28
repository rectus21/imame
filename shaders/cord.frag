#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uBeadPos;
uniform vec3 uCordColor;
uniform float uCordWidth;
uniform float uCordX;
uniform float uSpotY;
uniform float uHideBelowY;
uniform vec4 uOcc0;
uniform vec4 uOcc1;
uniform vec4 uOcc2;
uniform vec4 uOcc3;
uniform vec3 uCausticTint;
uniform vec3 uLightDir;
uniform vec3 uLightColor;
uniform vec3 uBgTint;
uniform float uBackdrop;
uniform vec3 uThemeAccent;
uniform sampler2D uBackdropTex;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash12(i);
  float b = hash12(i + vec2(1.0, 0.0));
  float c = hash12(i + vec2(0.0, 1.0));
  float d = hash12(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
  float sum = 0.0;
  float amp = 0.5;
  for (int i = 0; i < 3; i++) {
    sum += amp * vnoise(p);
    p = p * 2.03 + vec2(17.1, 31.7);
    amp *= 0.5;
  }
  return sum;
}

vec3 acesFilm(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

vec3 backdropSurfaceShadow(vec2 px, vec4 occ, vec3 L, vec3 causticTint, float strength) {
  if (occ.z <= 1.0 || occ.w <= 1.0 || strength <= 0.001) return vec3(1.0, 1.0, 1.0);

  // Elevated 6mm strand throws a soft projected umbra & translucent caustic onto the studio table
  float dz = occ.z * 1.45;
  vec2 rayAtSurface = px - (L.xy / max(L.z, 0.38)) * dz;
  vec2 d = (rayAtSurface - occ.xy) / (occ.zw * 1.32);
  float dist = length(d);
  float umbra = smoothstep(0.55, 1.55, dist);
  float atten = mix(1.0 - 0.68 * strength, 1.0, umbra);
  float caustic = exp(-dist * dist * 2.2) * (1.0 - smoothstep(0.90, 1.60, dist)) * strength;
  return vec3(atten) + causticTint * (caustic * 0.24);
}

vec3 occShadow(vec2 px, vec4 occ, vec3 L, vec3 causticTint) {
  if (occ.z <= 1.0 || occ.w <= 1.0) return vec3(1.0);

  float dz = occ.z * 0.96;
  vec2 rayAtBead = px + (L.xy / max(L.z, 0.35)) * dz;
  vec2 d = (rayAtBead - occ.xy) / occ.zw;
  float castDist = length(d);
  float castShad = smoothstep(0.66, 1.34, castDist);

  float causticCore = exp(-castDist * castDist * 3.8) * (1.0 - smoothstep(0.95, 1.45, castDist));

  vec2 directD = (px - occ.xy) / (occ.zw * vec2(1.18, 1.32));
  float contactAo = smoothstep(0.74, 1.34, length(directD));
  float umbra = min(castShad, mix(0.14, 1.0, contactAo));

  return mix(vec3(0.04), vec3(1.0), umbra) + causticTint * (causticCore * 0.62 * contactAo);
}

vec2 coverUv(vec2 uv, vec2 viewSize, float imgAspect) {
  float viewAspect = viewSize.x / max(viewSize.y, 1.0);
  vec2 res = uv;
  if (viewAspect > imgAspect) {
    float scaleY = imgAspect / viewAspect;
    res.y = (uv.y - 0.5) * scaleY + 0.5;
  } else {
    float scaleX = viewAspect / imgAspect;
    res.x = (uv.x - 0.5) * scaleX + 0.5;
  }
  return clamp(res, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec2 uv = px / max(uSize, vec2(1.0));

  vec3 L = normalize(uLightDir);
  vec3 rimL = normalize(vec3(0.84, 0.16, 0.52));

  vec2 spotCenter = vec2(uCordX - 18.0 + L.x * 46.0, uSpotY - 22.0 + L.y * 36.0);
  vec2 spotDelta = (px - spotCenter) /
      vec2(max(uSize.x * 0.46, 150.0), max(uSize.y * 0.36, 190.0));
  float spotPool = exp(-dot(spotDelta, spotDelta) * 1.18);

  float vigY = smoothstep(0.012, 0.18, uv.y) * smoothstep(0.988, 0.80, uv.y);
  vec2 edgeD = (uv - vec2(0.5)) * vec2(1.35, 1.0);
  float radialVig = smoothstep(1.12, 0.18, length(edgeD));
  float vig = vigY * (0.28 + 0.72 * radialVig);

  // 6 procedural studio backdrop surfaces (kept low-key so beads remain the hero)
  vec3 bg = vec3(0.0);
  float surfaceShadowStrength = 0.0;

  if (uBackdrop > 0.5 && uBackdrop < 1.5) {
    // 1: Saf OLED
    bg = uBgTint * (spotPool * 0.65) * vigY;
    surfaceShadowStrength = 0.0;
  } else if (uBackdrop >= 1.5 && uBackdrop < 2.5) {
    // 2: Ceviz Masa (oiled Ottoman walnut cathedral grain + satin wood reflection)
    float n = fbm(px * vec2(0.012, 0.0035));
    float ring = 0.5 + 0.5 * sin(px.x * 0.048 + n * 7.5 + sin(px.y * 0.008) * 1.2);
    float microFiber = vnoise(px * vec2(0.35, 0.06)) * 0.14;
    vec3 walnutCol = mix(vec3(0.032, 0.014, 0.006), vec3(0.16, 0.075, 0.032), ring);
    walnutCol *= (0.90 + microFiber);
    float woodSheen = (0.22 + 0.88 * spotPool) * (0.85 + 0.15 * ring);
    bg = (walnutCol * woodSheen * uLightColor + uBgTint * spotPool * 0.45) * vig;
    surfaceShadowStrength = 0.85;
  } else if (uBackdrop >= 2.5 && uBackdrop < 3.5) {
    // 3: Koyu Mermer (Nero Marquina smoky dark slate + warm-gold & silver veins)
    float m = fbm(px * 0.0065);
    float ridge1 = pow(1.0 - abs(fbm(px * vec2(0.009, 0.011) + vec2(m * 1.8)) * 2.0 - 1.0), 8.0);
    float ridge2 = pow(1.0 - abs(fbm(px * vec2(0.016, 0.013) + vec2(4.2 - m)) * 2.0 - 1.0), 10.0);
    vec3 slate = mix(vec3(0.032, 0.036, 0.048), vec3(0.105, 0.120, 0.150), m);
    slate = mix(slate, vec3(0.28, 0.30, 0.35), clamp(ridge1 * 0.65, 0.0, 0.7));
    slate += vec3(0.38, 0.31, 0.18) * clamp(ridge2 * 0.72, 0.0, 0.7);
    bg = (slate * (0.24 + 0.86 * spotPool) * uLightColor + uBgTint * spotPool * 0.35) * vig;
    surfaceShadowStrength = 0.80;
  } else if (uBackdrop >= 3.5) {
    // 4..9: photographic backdrop textures (4=768x1376, 5..9=864x1536 sharp)
    //   4 İznik Çini · 5 Zümrüt Kadife · 6 Lacivert Mermer · 7 Bordo Kadife · 8 Turkuaz Çini · 9 Fecir Gökyüzü
    float gammaK = 1.62;
    float vigBase = 0.74;
    float lightBase = 0.66;
    float lightGain = 0.46;
    float tintK = 0.12;
    float imgAspect = 0.5625;
    surfaceShadowStrength = 0.76;
    if (uBackdrop < 4.5) {
      gammaK = 1.72; vigBase = 0.72; lightBase = 0.62; lightGain = 0.48; tintK = 0.14;
      imgAspect = 0.55814;
      surfaceShadowStrength = 0.84;
    } else if (uBackdrop >= 5.5 && uBackdrop < 6.5) {
      // Lacivert Mermer: bright gold veins & sharp cobalt mist
      gammaK = 1.60; vigBase = 0.72; lightBase = 0.64; lightGain = 0.46; tintK = 0.10;
      surfaceShadowStrength = 0.78;
    } else if (uBackdrop >= 6.5 && uBackdrop < 7.5) {
      // Bordo Kadife & sırma işleme
      gammaK = 1.58; vigBase = 0.74; lightBase = 0.66; lightGain = 0.46; tintK = 0.12;
      surfaceShadowStrength = 0.74;
    } else if (uBackdrop >= 7.5 && uBackdrop < 8.5) {
      // Turkuaz Çini: bright & crisp ceramic tile center with shaded header band
      gammaK = 1.88; vigBase = 0.62; lightBase = 0.52; lightGain = 0.44; tintK = 0.08;
      surfaceShadowStrength = 0.84;
    } else if (uBackdrop >= 8.5) {
      // Fecir Gökyüzü: dawn sky clouds & warm horizon
      gammaK = 1.55; vigBase = 0.76; lightBase = 0.68; lightGain = 0.40; tintK = 0.10;
      surfaceShadowStrength = 0.68;
    }
    vec2 texUv = coverUv(uv, uSize, imgAspect);
    vec3 rawTex = texture(uBackdropTex, texUv).rgb;
    vec3 linTex = pow(max(rawTex, vec3(0.0)), vec3(gammaK));
    float artVig = vigBase + (1.0 - vigBase) * radialVig;
    float lightMod = lightBase + lightGain * spotPool;
    bg = (linTex * lightMod * uLightColor + uBgTint * spotPool * tintK) * artVig;
    if (uBackdrop >= 7.5 && uBackdrop < 8.5) {
      // Turkuaz Çini: targeted header band shade while center tile stays crisp
      bg *= mix(0.48, 1.0, smoothstep(0.03, 0.20, uv.y));
    }
  } else {
    // 0: Siyah Kadife (Obsidian Velvet + micro-nap sheen + subtle theme separation aura)
    float nap1 = vnoise(px * vec2(0.16, 0.30));
    float nap2 = vnoise(px * 0.75);
    float grazing = clamp(0.45 + 0.55 * (L.x * (uv.x - 0.5) + L.y * (uv.y - 0.5)), 0.15, 1.0);
    vec3 velvetBase = mix(vec3(0.018, 0.019, 0.025), vec3(0.068, 0.072, 0.088), nap1 * 0.65 + nap2 * 0.35);
    vec3 aura = uThemeAccent * (spotPool * 0.085);
    bg = (velvetBase * (0.25 + 0.90 * spotPool * grazing) * uLightColor +
        uBgTint * spotPool * 0.65 + aura) * vig;
    surfaceShadowStrength = 0.65;
  }

  if (surfaceShadowStrength > 0.001) {
    vec3 surfMod = vec3(1.0);
    surfMod = min(surfMod, backdropSurfaceShadow(px, uOcc0, L, uCausticTint, surfaceShadowStrength));
    surfMod = min(surfMod, backdropSurfaceShadow(px, uOcc1, L, uCausticTint, surfaceShadowStrength));
    surfMod = min(surfMod, backdropSurfaceShadow(px, uOcc2, L, uCausticTint, surfaceShadowStrength));
    surfMod = min(surfMod, backdropSurfaceShadow(px, uOcc3, L, uCausticTint, surfaceShadowStrength));
    bg *= surfMod;
  }

  float plyWave = sin((px.y - uBeadPos) * 0.62);
  float dynWidth = uCordWidth * (0.93 + 0.09 * abs(plyWave));
  float dx = px.x - uCordX;
  float edgeDist = abs(dx);
  vec3 col = bg;

  if (edgeDist <= dynWidth + 1.5 && dynWidth > 0.5) {
    float nx = clamp(dx / dynWidth, -1.0, 1.0);
    float nz = sqrt(max(0.0, 1.0 - nx * nx));

    float sY = (px.y - uBeadPos) * 0.60;
    float strandPhase = sY + nx * 2.70;
    float strandRidge = sin(strandPhase);
    float subRidge = cos(sY * 0.60 - nx * 2.25);
    float creviceAo = smoothstep(-0.98, 0.25, strandRidge) * smoothstep(-0.98, 0.35, subRidge);

    vec3 N = normalize(vec3(
      nx + cos(strandPhase) * 0.42,
      -strandRidge * 0.32 + subRidge * 0.16,
      nz
    ));

    float ndotl = max(dot(N, L), 0.0);
    float rim = pow(max(dot(N, rimL), 0.0), 2.8) * 0.46;
    vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
    float kajiya = pow(1.0 - abs(dot(normalize(vec3(-0.35, 0.85, 0.38)), H)), 5.0);
    float spec = pow(max(dot(N, H), 0.0), 28.0) * (0.28 + 0.28 * kajiya) * (0.45 + 0.55 * creviceAo);

    vec3 shadow = vec3(1.0);
    shadow = min(shadow, occShadow(px, uOcc0, L, uCausticTint));
    shadow = min(shadow, occShadow(px, uOcc1, L, uCausticTint));
    shadow = min(shadow, occShadow(px, uOcc2, L, uCausticTint));
    shadow = min(shadow, occShadow(px, uOcc3, L, uCausticTint));

    float micro = (0.58 + 0.46 * creviceAo);
    float poolBoost = 0.78 + 0.46 * spotPool;
    vec3 cordShade = (uCordColor * micro * (0.14 + 1.12 * ndotl * uLightColor) * shadow +
        uLightColor * spec * shadow +
        uCordColor * rim * shadow) * poolBoost;

    float aa = 1.0 - smoothstep(dynWidth - 0.85, dynWidth + 1.0, edgeDist);
    float endMask = 1.0 - smoothstep(uHideBelowY - 4.0, uHideBelowY + 4.0, px.y);
    float cordFade = aa * vigY * endMask;
    col = mix(bg, cordShade * vigY, cordFade);
  }

  col = acesFilm(col * 1.06);
  col += (hash12(px) - 0.5) / 255.0;
  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(col, 1.0);
}
