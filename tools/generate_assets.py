#!/usr/bin/env python3
"""Generate photorealistic jewelry-grade 3D GLBs, seamless macro stone textures,
imame base textures, and dramatic chiaroscuro KTX1 studio IBL for TesbihEl.
"""

import io
import json
import math
import os
import struct
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS_DIR = os.path.join(ROOT, "assets", "models")
TEX_SRC_DIR = os.path.join(ROOT, "assets", "textures_src")
TEX_OUT_DIR = os.path.join(ROOT, "assets", "textures")
ENV_DIR = os.path.join(ROOT, "assets", "env")


def pad4(data: bytes, pad_byte: int = 0) -> bytes:
    rem = len(data) % 4
    return data if rem == 0 else data + bytes([pad_byte]) * (4 - rem)


def encode_png_bytes(arr_uint8: np.ndarray) -> bytes:
    mode = "RGBA" if arr_uint8.shape[2] == 4 else "RGB"
    img = Image.fromarray(arr_uint8, mode=mode)
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def build_glb(
    positions: np.ndarray,
    normals: np.ndarray,
    tangents: np.ndarray,
    uvs: np.ndarray,
    indices: np.ndarray,
    base_color_png: bytes,
    mr_png: bytes,
    normal_png: bytes | None = None,
    emissive_png: bytes | None = None,
    emissive_factor=(0.0, 0.0, 0.0),
    clearcoat: float = 0.0,
    clearcoat_roughness: float = 0.06,
    ior: float | None = None,
    double_sided: bool = False,
) -> bytes:
    pos_f32 = positions.astype(np.float32).tobytes()
    norm_f32 = normals.astype(np.float32).tobytes()
    tan_f32 = tangents.astype(np.float32).tobytes()
    uv_f32 = uvs.astype(np.float32).tobytes()
    idx_u16 = indices.astype(np.uint16).tobytes()

    bin_parts = []
    buffer_views = []
    offset = 0

    def add_view(raw: bytes, target: int | None = None) -> int:
        nonlocal offset
        padded = pad4(raw, 0)
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
        if target is not None:
            view["target"] = target
        buffer_views.append(view)
        bin_parts.append(padded)
        offset += len(padded)
        return len(buffer_views) - 1

    bv_pos = add_view(pos_f32, 34962)
    bv_norm = add_view(norm_f32, 34962)
    bv_tan = add_view(tan_f32, 34962)
    bv_uv = add_view(uv_f32, 34962)
    bv_idx = add_view(idx_u16, 34963)

    bv_base_img = add_view(base_color_png)
    bv_mr_img = add_view(mr_png)
    images = [
        {"bufferView": bv_base_img, "mimeType": "image/png"},
        {"bufferView": bv_mr_img, "mimeType": "image/png"},
    ]
    textures = [{"sampler": 0, "source": 0}, {"sampler": 0, "source": 1}]

    normal_tex_idx = None
    if normal_png is not None:
        bv_norm_img = add_view(normal_png)
        normal_tex_idx = len(textures)
        images.append({"bufferView": bv_norm_img, "mimeType": "image/png"})
        textures.append({"sampler": 0, "source": len(images) - 1})

    emissive_tex_idx = None
    if emissive_png is not None:
        bv_em_img = add_view(emissive_png)
        emissive_tex_idx = len(textures)
        images.append({"bufferView": bv_em_img, "mimeType": "image/png"})
        textures.append({"sampler": 0, "source": len(images) - 1})

    pmin = positions.min(axis=0).astype(float).tolist()
    pmax = positions.max(axis=0).astype(float).tolist()
    vcount = len(positions)
    icount = len(indices)

    accessors = [
        {"bufferView": bv_pos, "componentType": 5126, "count": vcount, "type": "VEC3", "min": pmin, "max": pmax},
        {"bufferView": bv_norm, "componentType": 5126, "count": vcount, "type": "VEC3"},
        {"bufferView": bv_tan, "componentType": 5126, "count": vcount, "type": "VEC4"},
        {"bufferView": bv_uv, "componentType": 5126, "count": vcount, "type": "VEC2"},
        {"bufferView": bv_idx, "componentType": 5123, "count": icount, "type": "SCALAR"},
    ]

    material: dict = {
        "name": "JewelryPBR",
        "doubleSided": double_sided,
        "pbrMetallicRoughness": {
            "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
            "baseColorTexture": {"index": 0},
            "metallicFactor": 1.0,
            "roughnessFactor": 1.0,
            "metallicRoughnessTexture": {"index": 1},
        },
    }
    if normal_tex_idx is not None:
        material["normalTexture"] = {"index": normal_tex_idx, "scale": 1.0}
    if emissive_tex_idx is not None:
        material["emissiveTexture"] = {"index": emissive_tex_idx}
        material["emissiveFactor"] = [float(c) for c in emissive_factor]

    extensions = {}
    extensions_used = []
    if clearcoat > 0.0:
        extensions["KHR_materials_clearcoat"] = {
            "clearcoatFactor": float(clearcoat),
            "clearcoatRoughnessFactor": float(clearcoat_roughness),
        }
        extensions_used.append("KHR_materials_clearcoat")
    if ior is not None:
        extensions["KHR_materials_ior"] = {"ior": float(ior)}
        extensions_used.append("KHR_materials_ior")
    if extensions:
        material["extensions"] = extensions

    gltf = {
        "asset": {"version": "2.0", "generator": "TesbihEl-JewelryGenerator"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0}],
        "meshes": [
            {
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": 0,
                            "NORMAL": 1,
                            "TANGENT": 2,
                            "TEXCOORD_0": 3,
                        },
                        "indices": 4,
                        "material": 0,
                    }
                ]
            }
        ],
        "materials": [material],
        "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
        "textures": textures,
        "images": images,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": offset}],
    }
    if extensions_used:
        gltf["extensionsUsed"] = extensions_used

    json_bytes = pad4(json.dumps(gltf, separators=(",", ":")).encode("utf-8"), 0x20)
    bin_bytes = b"".join(bin_parts)
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_bytes)

    header = struct.pack("<III", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<II", len(bin_bytes), 0x004E4942) + bin_bytes
    return header + json_chunk + bin_chunk


def compute_smooth_normals(positions, indices):
    normals = np.zeros_like(positions, dtype=np.float64)
    for i0, i1, i2 in indices.reshape(-1, 3):
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        fn = np.cross(p1 - p0, p2 - p0)
        normals[i0] += fn
        normals[i1] += fn
        normals[i2] += fn
    norms = np.linalg.norm(normals, axis=1, keepdims=True)
    norms[norms < 1e-8] = 1.0
    return (normals / norms).astype(np.float32)


def compute_tangents(positions, normals, uvs, indices):
    n_verts = len(positions)
    tan1 = np.zeros((n_verts, 3), dtype=np.float64)
    tan2 = np.zeros((n_verts, 3), dtype=np.float64)
    for i0, i1, i2 in indices.reshape(-1, 3):
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        w0, w1, w2 = uvs[i0], uvs[i1], uvs[i2]
        e1, e2 = p1 - p0, p2 - p0
        du1, dv1 = w1[0] - w0[0], w1[1] - w0[1]
        du2, dv2 = w2[0] - w0[0], w2[1] - w0[1]
        denom = du1 * dv2 - du2 * dv1
        r = 1.0 / denom if abs(denom) > 1e-8 else 0.0
        sdir = (e1 * dv2 - e2 * dv1) * r
        tdir = (e2 * du1 - e1 * du2) * r
        tan1[i0] += sdir
        tan1[i1] += sdir
        tan1[i2] += sdir
        tan2[i0] += tdir
        tan2[i1] += tdir
        tan2[i2] += tdir

    tangents = np.zeros((n_verts, 4), dtype=np.float32)
    for i in range(n_verts):
        n = normals[i].astype(np.float64)
        t = tan1[i]
        t_ortho = t - n * np.dot(n, t)
        norm = np.linalg.norm(t_ortho)
        if norm < 1e-6:
            up = np.array([0.0, 1.0, 0.0]) if abs(n[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
            t_ortho = np.cross(up, n)
            t_ortho /= np.linalg.norm(t_ortho)
        else:
            t_ortho /= norm
        w = -1.0 if np.dot(np.cross(n, t_ortho), tan2[i]) < 0.0 else 1.0
        tangents[i] = [t_ortho[0], t_ortho[1], t_ortho[2], w]
    return tangents


def make_lathe(profile_points, radial_segments=48, petal_mod=0.0, petal_count=4):
    n_rings = len(profile_points)
    positions, uvs = [], []
    arc = [0.0]
    for j in range(1, n_rings):
        dr = profile_points[j][0] - profile_points[j - 1][0]
        dy = profile_points[j][1] - profile_points[j - 1][1]
        arc.append(arc[-1] + math.hypot(dr, dy))
    total_arc = max(arc[-1], 1e-6)

    for j, (r, y) in enumerate(profile_points):
        v = arc[j] / total_arc
        petal_weight = max(0.0, 1.0 - v * 2.1) if petal_mod > 0.0 else 0.0
        for i in range(radial_segments + 1):
            u = i / radial_segments
            theta = u * 2.0 * math.pi
            mod_r = r * (1.0 + petal_mod * petal_weight * math.cos(theta * petal_count))
            positions.append([mod_r * math.cos(theta), y, mod_r * math.sin(theta)])
            uvs.append([u, v])

    positions = np.array(positions, dtype=np.float32)
    uvs = np.array(uvs, dtype=np.float32)

    indices = []
    stride = radial_segments + 1
    for j in range(n_rings - 1):
        for i in range(radial_segments):
            a = j * stride + i
            b = a + 1
            c = (j + 1) * stride + i
            d = c + 1
            indices.extend([a, c, b, b, c, d])
    indices = np.array(indices, dtype=np.uint16)

    normals = np.zeros_like(positions, dtype=np.float64)
    for i0, i1, i2 in indices.reshape(-1, 3):
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        fn = np.cross(p1 - p0, p2 - p0)
        normals[i0] += fn
        normals[i1] += fn
        normals[i2] += fn
    for j in range(n_rings):
        a = j * stride
        b = j * stride + radial_segments
        avg = normals[a] + normals[b]
        normals[a] = avg
        normals[b] = avg
    norms = np.linalg.norm(normals, axis=1, keepdims=True)
    norms[norms < 1e-8] = 1.0
    normals = (normals / norms).astype(np.float32)
    tangents = compute_tangents(positions, normals, uvs, indices)
    return positions, normals, tangents, uvs, indices


def concat_meshes(meshes):
    pos_list, norm_list, tan_list, uv_list, idx_list = [], [], [], [], []
    v_offset = 0
    for p, n, t, u, ix in meshes:
        pos_list.append(p)
        norm_list.append(n)
        tan_list.append(t)
        uv_list.append(u)
        idx_list.append(ix.astype(np.uint32) + v_offset)
        v_offset += len(p)
    return (
        np.concatenate(pos_list, axis=0),
        np.concatenate(norm_list, axis=0),
        np.concatenate(tan_list, axis=0),
        np.concatenate(uv_list, axis=0),
        np.concatenate(idx_list, axis=0).astype(np.uint16),
    )


def extrude_polygon_3d(poly2d_xy, half_depth: float):
    n = len(poly2d_xy)
    pts = np.array(poly2d_xy, dtype=np.float64)
    cx, cy = pts.mean(axis=0)
    positions, uvs, indices = [], [], []

    for k in range(n):
        positions.append([pts[k][0], pts[k][1], half_depth])
        uvs.append([k / n, 0.0])
    for k in range(n):
        positions.append([pts[k][0], pts[k][1], -half_depth])
        uvs.append([k / n, 1.0])

    front_center = len(positions)
    positions.append([cx, cy, half_depth * 1.25])
    uvs.append([0.5, 0.5])
    back_center = len(positions)
    positions.append([cx, cy, -half_depth * 1.25])
    uvs.append([0.5, 0.5])

    for k in range(n):
        kn = (k + 1) % n
        indices.extend([k, n + k, kn, kn, n + k, n + kn])
        indices.extend([front_center, k, kn])
        indices.extend([back_center, n + kn, n + k])

    positions = np.array(positions, dtype=np.float32)
    uvs = np.array(uvs, dtype=np.float32)
    indices = np.array(indices, dtype=np.uint16)
    normals = compute_smooth_normals(positions, indices)
    tangents = compute_tangents(positions, normals, uvs, indices)
    return positions, normals, tangents, uvs, indices


def make_crescent_star_tip_mesh():
    collar = make_lathe(
        [(0.008, 0.042), (0.018, 0.036), (0.020, 0.022), (0.010, 0.014)],
        radial_segments=28,
    )
    crescent_pts = []
    n_arc = 32
    for i in range(n_arc):
        a = math.radians(142.0 - (284.0 * i / (n_arc - 1)))
        crescent_pts.append((0.045 * math.cos(a) - 0.004, -0.034 + 0.045 * math.sin(a)))
    for i in range(n_arc):
        a = math.radians(-136.0 + (272.0 * i / (n_arc - 1)))
        crescent_pts.append((0.034 * math.cos(a) + 0.013, -0.034 + 0.034 * math.sin(a)))
    crescent = extrude_polygon_3d(crescent_pts, half_depth=0.009)

    star_pts = []
    for k in range(10):
        ang = math.pi * 0.5 + k * math.pi / 5.0
        r = 0.017 if k % 2 == 0 else 0.0072
        star_pts.append((0.021 + r * math.cos(ang), -0.034 + r * math.sin(ang)))
    star = extrude_polygon_3d(star_pts, half_depth=0.008)
    return concat_meshes([collar, crescent, star])


def make_tulip_tip_mesh():
    profile = [
        (0.006, -0.088),
        (0.021, -0.072),
        (0.035, -0.046),
        (0.038, -0.016),
        (0.029, 0.010),
        (0.015, 0.028),
        (0.022, 0.042),
        (0.010, 0.050),
    ]
    return make_lathe(profile, radial_segments=42, petal_mod=0.25, petal_count=4)


def bead_profile(shape: str, n=36):
    pts = []
    # Bore chamfer rings at bottom and top
    if shape == "sphere":
        r_max, y_half = 0.061, 0.054
    elif shape == "arpa":
        r_max, y_half = 0.053, 0.064
    else:  # fici
        r_max, y_half = 0.057, 0.058

    pts.append((0.009, -y_half * 0.96))
    pts.append((0.017, -y_half * 1.00))
    for k in range(1, n - 1):
        t = k / (n - 1)
        ang = (t - 0.5) * math.pi
        if shape == "sphere":
            r = r_max * math.cos(ang)
            y = y_half * math.sin(ang)
        elif shape == "arpa":
            r = r_max * (math.cos(ang) ** 0.72)
            y = y_half * math.sin(ang)
        else:
            c = math.cos(ang)
            r = r_max * (0.46 + 0.54 * (c ** 0.65))
            y = y_half * math.sin(ang)
        pts.append((max(r, 0.016), y))
    pts.append((0.017, y_half * 1.00))
    pts.append((0.009, y_half * 0.96))
    return pts


def marker_profile():
    # Turned dual-shoulder metal disc separator
    return [
        (0.010, -0.016),
        (0.022, -0.016),
        (0.036, -0.012),
        (0.058, -0.007),
        (0.064, -0.003),
        (0.064, 0.003),
        (0.058, 0.007),
        (0.036, 0.012),
        (0.022, 0.016),
        (0.010, 0.016),
    ]


def tassel_bead_profile():
    # Cylindrical kazaz braided sleeve bead
    return [
        (0.009, -0.024),
        (0.020, -0.022),
        (0.024, -0.014),
        (0.025, 0.000),
        (0.024, 0.014),
        (0.020, 0.022),
        (0.009, 0.024),
    ]


def tassel_drop_profile():
    return [
        (0.003, -0.088),
        (0.016, -0.062),
        (0.029, -0.022),
        (0.025, 0.014),
        (0.014, 0.038),
        (0.008, 0.048),
    ]


def imame_profile():
    """Master-turned Ottoman imame (44 rings):
    - Top neck & double collar ring (hatime): v in [0.06..0.15]
    - Clean cylindrical engraving barrel: v in [0.18..0.82]
    - Bottom crown collar: v in [0.85..0.94]
    """
    return [
        (0.012, -0.305),  # bottom finial bore
        (0.028, -0.292),
        (0.044, -0.270),
        (0.052, -0.246),  # bottom crown ring peak (v ~ 0.90)
        (0.036, -0.220),  # waist groove
        (0.048, -0.195),  # collar lip (v ~ 0.85)
        (0.068, -0.155),  # barrel bottom bevel (v = 0.82)
        (0.075, -0.110),
        (0.078, -0.055),
        (0.079, 0.000),
        (0.078, 0.055),
        (0.074, 0.110),
        (0.066, 0.150),   # barrel top bevel (v = 0.18)
        (0.046, 0.182),   # upper hatime lower groove (v ~ 0.14)
        (0.058, 0.205),   # hatime ring 1
        (0.040, 0.225),   # groove
        (0.054, 0.246),   # hatime ring 2 (v ~ 0.08)
        (0.032, 0.270),
        (0.014, 0.295),   # top cord hole
    ]


def make_imame_mesh_with_clean_uv(radial_segments=72):
    pts = imame_profile()
    # Interpolate extra vertical rings inside the barrel so lighting & normal map stay ultra-smooth
    dense_pts = []
    for j in range(len(pts) - 1):
        r0, y0 = pts[j]
        r1, y1 = pts[j + 1]
        steps = 3 if (6 <= j < 12) else 2
        for s in range(steps):
            t = s / steps
            dense_pts.append((r0 + (r1 - r0) * t, y0 + (y1 - y0) * t))
    dense_pts.append(pts[-1])

    n_rings = len(dense_pts)
    y_min = dense_pts[0][1]
    y_max = dense_pts[-1][1]

    positions, uvs = [], []
    for r, y in dense_pts:
        # Linear vertical mapping: y_max -> v=0.02, y_min -> v=0.98
        v = 0.98 - ((y - y_min) / (y_max - y_min)) * 0.96
        for i in range(radial_segments + 1):
            u = i / radial_segments
            theta = math.pi * 0.5 - (u - 0.5) * 2.0 * math.pi
            positions.append([r * math.cos(theta), y, r * math.sin(theta)])
            uvs.append([u, v])

    positions = np.array(positions, dtype=np.float32)
    uvs = np.array(uvs, dtype=np.float32)
    stride = radial_segments + 1
    indices = []
    for j in range(n_rings - 1):
        for i in range(radial_segments):
            a = j * stride + i
            b = a + 1
            c = (j + 1) * stride + i
            d = c + 1
            # Outward-facing CCW winding
            indices.extend([a, b, c, b, d, c])
    indices = np.array(indices, dtype=np.uint16)

    normals = np.zeros_like(positions, dtype=np.float64)
    for i0, i1, i2 in indices.reshape(-1, 3):
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        fn = np.cross(p1 - p0, p2 - p0)
        normals[i0] += fn
        normals[i1] += fn
        normals[i2] += fn
    for j in range(n_rings):
        a = j * stride
        b = j * stride + radial_segments
        avg = normals[a] + normals[b]
        normals[a] = avg
        normals[b] = avg
    norms = np.linalg.norm(normals, axis=1, keepdims=True)
    norms[norms < 1e-8] = 1.0
    normals = (normals / norms).astype(np.float32)
    tangents = compute_tangents(positions, normals, uvs, indices)
    return positions, normals, tangents, uvs, indices


def make_cord_loop_mesh():
    """Tighter, realistic teardrop hand-tasbeeh curve matching TesbihPhysics."""
    n_u = 180
    n_v = 12
    tube_r = 0.0095
    centers = []
    for i in range(n_u):
        t = (i / n_u) * 2.0 * math.pi
        x = 0.36 * math.sin(t) * (1.0 - 0.30 * math.cos(t))
        y = 0.72 * math.cos(t) + 0.06
        centers.append(np.array([x, y, 0.0], dtype=np.float64))

    positions, normals, uvs = [], [], []
    for i in range(n_u + 1):
        p = centers[i % n_u]
        p_next = centers[(i + 1) % n_u]
        p_prev = centers[(i - 1) % n_u]
        tangent = p_next - p_prev
        tangent /= np.linalg.norm(tangent)
        binorm = np.array([0.0, 0.0, 1.0])
        norm = np.cross(binorm, tangent)
        norm /= np.linalg.norm(norm)
        for j in range(n_v + 1):
            ang = (j / n_v) * 2.0 * math.pi
            radial = norm * math.cos(ang) + binorm * math.sin(ang)
            positions.append(p + radial * tube_r)
            normals.append(radial)
            uvs.append([(i / n_u) * 36.0, j / n_v])

    positions = np.array(positions, dtype=np.float32)
    normals = np.array(normals, dtype=np.float32)
    uvs = np.array(uvs, dtype=np.float32)
    stride = n_v + 1
    indices = []
    for i in range(n_u):
        for j in range(n_v):
            a = i * stride + j
            b = a + 1
            c = (i + 1) * stride + j
            d = c + 1
            indices.extend([a, c, b, b, c, d])
    indices = np.array(indices, dtype=np.uint16)
    tangents = compute_tangents(positions, normals, uvs, indices)
    return positions, normals, tangents, uvs, indices


def load_macro_source(filename: str, size: int = 512) -> np.ndarray:
    path = os.path.join(TEX_SRC_DIR, filename)
    img = Image.open(path).convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    return np.asarray(img, dtype=np.float64) / 255.0


def make_seamless_crop(src: np.ndarray, shift_x: int, shift_y: int) -> np.ndarray:
    """Shift and horizontally cosine-crossfade across the U seam for zero-seam cylindrical wrapping."""
    h, w, _ = src.shape
    rolled = np.roll(np.roll(src, shift_x, axis=1), shift_y, axis=0)
    mirrored = rolled[:, ::-1, :]
    x = np.linspace(0.0, 1.0, w)[None, :, None]
    # Smooth cosine weight: 1 in center, 0.5 at seam edges so left=right
    edge = 0.5 - 0.5 * np.cos(2.0 * math.pi * x)
    # Keep 75% pure texture in middle, blend gently near edges u=0/1
    blend_w = np.clip((np.abs(x - 0.5) - 0.32) / 0.18, 0.0, 1.0)
    blend_w = 0.5 * (1.0 - np.cos(math.pi * blend_w)) * 0.5
    out = rolled * (1.0 - blend_w) + mirrored * blend_w
    return np.clip(out * (0.94 + 0.06 * edge * 0.0 + 0.06), 0.0, 1.0)


def build_bead_pbr_maps(
    theme_id: str,
    src_arr: np.ndarray,
    variant: int,
    patina: bool = False,
):
    h, w, _ = src_arr.shape
    shifts = [(0, 0), (170, 140), (340, 290)]
    sx, sy = shifts[variant % 3]
    tex = make_seamless_crop(src_arr, sx, sy)

    # Slight natural per-bead brightness/warmth variation
    tone = 1.0 + (variant - 1) * 0.055
    tex = np.clip(tex * tone, 0.0, 1.0)

    # Apply patina aging
    if patina:
        if theme_id == "kehribar":
            # Deep cherry-cognac amber darkening
            tex[..., 0] = np.clip(tex[..., 0] * 0.82, 0.0, 1.0)
            tex[..., 1] = np.clip(tex[..., 1] * 0.52, 0.0, 1.0)
            tex[..., 2] = np.clip(tex[..., 2] * 0.38, 0.0, 1.0)
        elif theme_id == "yesim":
            tex = np.clip(tex * 0.82, 0.0, 1.0)
        else:
            tex = np.clip(tex * 0.85, 0.0, 1.0)

    # Polar Contact Ambient Occlusion at bead bore ends (v < 0.16 and v > 0.84)
    v = np.linspace(0.0, 1.0, h)[:, None, None]
    ao_low = np.clip(v / 0.16, 0.0, 1.0)
    ao_high = np.clip((1.0 - v) / 0.16, 0.0, 1.0)
    ao_edge = np.minimum(ao_low, ao_high)
    ao_smooth = ao_edge * ao_edge * (3.0 - 2.0 * ao_edge)
    polar_ao = 0.28 + 0.72 * ao_smooth
    albedo = np.clip(tex * polar_ao, 0.0, 1.0)

    # Micro roughness from local texture luminance variance
    lum = 0.299 * tex[..., 0] + 0.587 * tex[..., 1] + 0.114 * tex[..., 2]
    if theme_id == "kehribar":
        base_r = 0.06 if patina else 0.09
        rough = np.clip(base_r + (1.0 - lum) * 0.05, 0.04, 0.18)
    elif theme_id == "yesim":
        base_r = 0.08 if patina else 0.12
        rough = np.clip(base_r + (1.0 - lum) * 0.08, 0.06, 0.26)
    else:  # oltu
        base_r = 0.10 if patina else 0.14
        rough = np.clip(base_r + (0.25 - np.clip(lum, 0.0, 0.25)) * 0.25, 0.08, 0.28)

    mr = np.zeros((h, w, 3), dtype=np.uint8)
    mr[..., 1] = np.clip(rough * 255.0, 0, 255).astype(np.uint8)

    # Subtle natural mineral normal relief
    gx = np.roll(lum, -1, axis=1) - np.roll(lum, 1, axis=1)
    gy = np.roll(lum, -1, axis=0) - np.roll(lum, 1, axis=0)
    strength = 0.45 if theme_id == "oltu" else 0.30
    nx, ny, nz = -gx * strength, -gy * strength, np.ones_like(gx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    n_rgb = np.stack([(nx * inv) * 0.5 + 0.5, (ny * inv) * 0.5 + 0.5, (nz * inv) * 0.5 + 0.5], axis=-1)

    # Subtle internal subsurface glow mask (brighter in warm translucent center, dark at poles)
    emissive_png = None
    if theme_id in ("kehribar", "yesim"):
        core_mask = (0.35 + 0.65 * ao_smooth) * np.clip(lum * 1.15, 0.0, 1.0)[..., None]
        em_rgb = np.clip(tex * core_mask, 0.0, 1.0)
        emissive_png = encode_png_bytes((em_rgb * 255.0).astype(np.uint8))

    return (
        encode_png_bytes((albedo * 255.0).astype(np.uint8)),
        encode_png_bytes(mr),
        encode_png_bytes(np.clip(n_rgb * 255.0, 0, 255).astype(np.uint8)),
        emissive_png,
    )


def save_imame_base_texture(theme_id: str, src_arr: np.ndarray, patina: bool, out_path: str):
    tex = make_seamless_crop(src_arr, 90, 90)
    if patina:
        if theme_id == "kehribar":
            tex[..., 0] = np.clip(tex[..., 0] * 0.80, 0.0, 1.0)
            tex[..., 1] = np.clip(tex[..., 1] * 0.50, 0.0, 1.0)
            tex[..., 2] = np.clip(tex[..., 2] * 0.36, 0.0, 1.0)
        elif theme_id == "yesim":
            tex = np.clip(tex * 0.82, 0.0, 1.0)
        else:
            tex = np.clip(tex * 0.86, 0.0, 1.0)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    Image.fromarray(np.clip(tex * 255.0, 0, 255).astype(np.uint8), mode="RGB").save(out_path, format="PNG")


def generate_tassel_textures(style: str, size: int = 128):
    y_grid, x_grid = np.mgrid[0:size, 0:size]
    # Braided horizontal & diagonal kazaz wire weave
    weave = np.sin((y_grid / size * 22.0 + np.sin(x_grid / size * 10.0) * 0.7) * math.pi)
    braid = 0.5 + 0.5 * weave

    albedo = np.zeros((size, size, 3), dtype=np.uint8)
    mr = np.zeros((size, size, 3), dtype=np.uint8)
    if style == "silver_kazaz":
        base = np.array([224, 230, 238], dtype=np.float64)
        col = base * (0.78 + 0.22 * braid[..., None])
        albedo[:] = np.clip(col, 0, 255).astype(np.uint8)
        mr[..., 1] = np.clip(38 + (1.0 - braid) * 32, 0, 255).astype(np.uint8)
        mr[..., 2] = 255
    elif style == "gold_system":
        base = np.array([236, 192, 88], dtype=np.float64)
        col = base * (0.78 + 0.22 * braid[..., None])
        albedo[:] = np.clip(col, 0, 255).astype(np.uint8)
        mr[..., 1] = np.clip(32 + (1.0 - braid) * 28, 0, 255).astype(np.uint8)
        mr[..., 2] = 255
    else:  # silk
        base = np.array([104, 24, 28], dtype=np.float64)
        col = base * (0.72 + 0.28 * braid[..., None])
        albedo[:] = np.clip(col, 0, 255).astype(np.uint8)
        mr[..., 1] = 170
        mr[..., 2] = 0

    gx = np.roll(braid, -1, axis=1) - np.roll(braid, 1, axis=1)
    gy = np.roll(braid, -1, axis=0) - np.roll(braid, 1, axis=0)
    nx, ny, nz = -gx * 1.6, -gy * 1.6, np.ones_like(gx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    n_rgb = np.stack([(nx * inv) * 0.5 + 0.5, (ny * inv) * 0.5 + 0.5, (nz * inv) * 0.5 + 0.5], axis=-1)
    return encode_png_bytes(albedo), encode_png_bytes(mr), encode_png_bytes(np.clip(n_rgb * 255.0, 0, 255).astype(np.uint8))


def generate_metal_textures(rgb_color, roughness: float, size: int = 64):
    albedo = np.zeros((size, size, 3), dtype=np.uint8)
    albedo[..., 0] = int(rgb_color[0] * 255)
    albedo[..., 1] = int(rgb_color[1] * 255)
    albedo[..., 2] = int(rgb_color[2] * 255)
    mr = np.zeros((size, size, 3), dtype=np.uint8)
    mr[..., 1] = int(roughness * 255)
    mr[..., 2] = 255
    return encode_png_bytes(albedo), encode_png_bytes(mr)


def generate_cord_textures(rgb_color, size: int = 128):
    y_grid, x_grid = np.mgrid[0:size, 0:size]
    twist = np.sin((x_grid / size * 6.0 + y_grid / size * 2.5) * math.pi) * 0.5 + 0.5
    albedo = np.zeros((size, size, 3), dtype=np.uint8)
    for c in range(3):
        albedo[..., c] = np.clip((rgb_color[c] * (0.55 + 0.45 * twist)) * 255.0, 0, 255).astype(np.uint8)
    mr = np.zeros((size, size, 3), dtype=np.uint8)
    mr[..., 1] = 210
    gx = np.roll(twist, -1, axis=1) - np.roll(twist, 1, axis=1)
    gy = np.roll(twist, -1, axis=0) - np.roll(twist, 1, axis=0)
    nx, ny, nz = -gx * 1.4, -gy * 1.4, np.ones_like(gx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    n_rgb = np.stack([(nx * inv) * 0.5 + 0.5, (ny * inv) * 0.5 + 0.5, (nz * inv) * 0.5 + 0.5], axis=-1)
    return encode_png_bytes(albedo), encode_png_bytes(mr), encode_png_bytes(np.clip(n_rgb * 255.0, 0, 255).astype(np.uint8))


def generate_studio_ibl_ktx(out_path: str):
    """Daana-inspired dramatic chiaroscuro studio HDRI:
    88% deep velvet black, one razor-sharp upper-left warm softbox strip,
    and one crisp cool right-back rim strip to separate black jet from #000000.
    """
    base_size = 64
    levels = 7

    def face_dir(face: int, u: np.ndarray, v: np.ndarray):
        if face == 0:
            return np.ones_like(u), -v, -u
        elif face == 1:
            return -np.ones_like(u), -v, u
        elif face == 2:
            return u, np.ones_like(u), v
        elif face == 3:
            return u, -np.ones_like(u), -v
        elif face == 4:
            return u, -v, np.ones_like(u)
        else:
            return -u, -v, -np.ones_like(u)

    def eval_chiaroscuro(dx, dy, dz, blur: float):
        inv_l = 1.0 / np.sqrt(dx * dx + dy * dy + dz * dz)
        nx, ny, nz = dx * inv_l, dy * inv_l, dz * inv_l

        # 88% deep dark studio surround
        col = np.zeros((*nx.shape, 3), dtype=np.float64)
        col[..., :] = 0.015

        # 1) Crisp upper-left-front warm softbox window
        k_dot = np.clip(nx * (-0.54) + ny * 0.60 + nz * 0.59, -1.0, 1.0)
        key_sharp = np.clip((k_dot - (0.78 - blur * 0.55)) / (0.14 + blur * 0.45), 0.0, 1.0)
        key_glow = np.clip(k_dot, 0.0, 1.0) ** (48.0 * (1.0 - blur * 0.85) + 3.0)
        key = np.clip(key_sharp * 0.85 + key_glow * 0.65, 0.0, 1.2)
        col[..., 0] += key * 1.00
        col[..., 1] += key * 0.94
        col[..., 2] += key * 0.84

        # 2) Thin cool silver-blue rim strip (right-back)
        r_dot = np.clip(nx * 0.78 + ny * 0.22 + nz * (-0.58), -1.0, 1.0)
        rim = np.clip((r_dot - (0.82 - blur * 0.5)) / (0.10 + blur * 0.4), 0.0, 1.0)
        col[..., 0] += rim * 0.55
        col[..., 1] += rim * 0.70
        col[..., 2] += rim * 0.92

        # 3) Very subtle front-lower catchlight so engraved gold/silver bevels glint softly
        f_dot = np.clip(nx * 0.12 + ny * (-0.25) + nz * 0.96, 0.0, 1.0) ** (18.0 * (1.0 - blur * 0.7) + 2.0)
        col[..., 0] += f_dot * 0.16
        col[..., 1] += f_dot * 0.15
        col[..., 2] += f_dot * 0.14

        srgb = np.clip(col, 0.0, 1.0) ** (1.0 / 2.2)
        out = np.zeros((*nx.shape, 4), dtype=np.uint8)
        out[..., :3] = np.clip(srgb * 255.0, 0, 255).astype(np.uint8)
        out[..., 3] = 255
        return out

    # Low ambient SH with strong directional contrast
    sh_vals = [
        (0.09, 0.085, 0.08),   # L00 (4x darker than before -> dramatic shadows!)
        (0.09, 0.08, 0.065),   # L1-1
        (0.03, 0.03, 0.035),   # L10
        (-0.08, -0.07, -0.055),# L11
        (0.0, 0.0, 0.0),
        (0.0, 0.0, 0.0),
        (0.015, 0.015, 0.015),
        (0.0, 0.0, 0.0),
        (0.025, 0.02, 0.018),
    ]
    sh_str = " ".join(f"{r:.6f} {g:.6f} {b:.6f}" for r, g, b in sh_vals)
    kv_entry = pad4(struct.pack("<I", 3 + len(sh_str) + 1) + b"sh\x00" + (sh_str + "\x00").encode("ascii"), 0)

    header = struct.pack(
        "<12s13I",
        b"\xabKTX 11\xbb\r\n\x1a\n",
        0x04030201,
        0x1401,
        1,
        0x1908,
        0x8058,
        0x1908,
        base_size,
        base_size,
        0,
        0,
        6,
        levels,
        len(kv_entry),
    )

    mip_blobs = []
    for lvl in range(levels):
        sz = max(1, base_size >> lvl)
        blur = lvl / max(1, levels - 1)
        coords = (np.arange(sz, dtype=np.float64) + 0.5) / sz * 2.0 - 1.0
        uu, vv = np.meshgrid(coords, coords)
        face_bytes = []
        for f in range(6):
            dx, dy, dz = face_dir(f, uu, vv)
            face_bytes.append(eval_chiaroscuro(dx, dy, dz, blur).tobytes())
        mip_blobs.append(struct.pack("<I", sz * sz * 4) + b"".join(face_bytes))

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(header + kv_entry + b"".join(mip_blobs))


def main():
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(TEX_OUT_DIR, exist_ok=True)
    os.makedirs(ENV_DIR, exist_ok=True)

    themes = {
        "oltu": {
            "src": "oltu_macro.png",
            "shape": "sphere",
            "clearcoat": 1.0,
            "clearcoat_rough": 0.08,
            "ior": 1.52,
            "emissive": (0.0, 0.0, 0.0),
            "metal_color": (0.89, 0.91, 0.95),
            "metal_rough": 0.14,
            "cord_color": (0.10, 0.11, 0.13),
        },
        "kehribar": {
            "src": "amber_macro.png",
            "shape": "arpa",
            "clearcoat": 1.0,
            "clearcoat_rough": 0.035,
            "ior": 1.54,
            "emissive": (0.16, 0.045, 0.005),
            "metal_color": (0.95, 0.78, 0.36),
            "metal_rough": 0.13,
            "cord_color": (0.28, 0.05, 0.05),
        },
        "yesim": {
            "src": "jade_macro.png",
            "shape": "fici",
            "clearcoat": 1.0,
            "clearcoat_rough": 0.05,
            "ior": 1.66,
            "emissive": (0.01, 0.05, 0.025),
            "metal_color": (0.95, 0.78, 0.36),
            "metal_rough": 0.13,
            "cord_color": (0.07, 0.15, 0.09),
        },
    }

    for tid, cfg in themes.items():
        tdir = os.path.join(MODELS_DIR, tid)
        os.makedirs(tdir, exist_ok=True)
        src_arr = load_macro_source(cfg["src"], size=512)

        save_imame_base_texture(tid, src_arr, patina=False, out_path=os.path.join(TEX_OUT_DIR, f"{tid}_imame_base.png"))
        save_imame_base_texture(tid, src_arr, patina=True, out_path=os.path.join(TEX_OUT_DIR, f"{tid}_imame_patina.png"))

        pos, norm, tan, uv, idx = make_lathe(bead_profile(cfg["shape"], n=36), radial_segments=48)
        for v in range(3):
            b_png, mr_png, n_png, em_png = build_bead_pbr_maps(tid, src_arr, v, patina=False)
            with open(os.path.join(tdir, f"bead_{v}.glb"), "wb") as f:
                f.write(build_glb(
                    pos, norm, tan, uv, idx, b_png, mr_png, n_png,
                    emissive_png=em_png,
                    emissive_factor=cfg["emissive"],
                    clearcoat=cfg["clearcoat"],
                    clearcoat_roughness=cfg["clearcoat_rough"],
                    ior=cfg["ior"],
                ))

            bp_png, mrp_png, np_png, emp_png = build_bead_pbr_maps(tid, src_arr, v, patina=True)
            with open(os.path.join(tdir, f"bead_patina_{v}.glb"), "wb") as f:
                f.write(build_glb(
                    pos, norm, tan, uv, idx, bp_png, mrp_png, np_png,
                    emissive_png=emp_png,
                    emissive_factor=tuple(c * 0.75 for c in cfg["emissive"]),
                    clearcoat=cfg["clearcoat"],
                    clearcoat_roughness=max(0.025, cfg["clearcoat_rough"] - 0.015),
                    ior=cfg["ior"],
                ))

        m_alb, m_mr = generate_metal_textures(cfg["metal_color"], cfg["metal_rough"])
        mp, mn, mt, muv, midx = make_lathe(marker_profile(), radial_segments=44)
        with open(os.path.join(tdir, "marker.glb"), "wb") as f:
            f.write(build_glb(mp, mn, mt, muv, midx, m_alb, m_mr))

        cp, cn, ct, cuv, cidx = make_cord_loop_mesh()
        c_alb, c_mr, c_norm = generate_cord_textures(cfg["cord_color"])
        with open(os.path.join(tdir, "cord_loop.glb"), "wb") as f:
            f.write(build_glb(cp, cn, ct, cuv, cidx, c_alb, c_mr, c_norm))

    tassel_dir = os.path.join(MODELS_DIR, "tassels")
    os.makedirs(tassel_dir, exist_ok=True)
    tb_p, tb_n, tb_t, tb_u, tb_i = make_lathe(tassel_bead_profile(), radial_segments=32)
    drop_p, drop_n, drop_t, drop_u, drop_i = make_lathe(tassel_drop_profile(), radial_segments=36)
    cs_p, cs_n, cs_t, cs_u, cs_i = make_crescent_star_tip_mesh()
    tul_p, tul_n, tul_t, tul_u, tul_i = make_tulip_tip_mesh()

    for style in ("silver_kazaz", "gold_system", "silk"):
        t_alb, t_mr, t_norm = generate_tassel_textures(style)
        with open(os.path.join(tassel_dir, f"bead_{style}.glb"), "wb") as f:
            f.write(build_glb(tb_p, tb_n, tb_t, tb_u, tb_i, t_alb, t_mr, t_norm))
        with open(os.path.join(tassel_dir, f"tip_drop_{style}.glb"), "wb") as f:
            f.write(build_glb(drop_p, drop_n, drop_t, drop_u, drop_i, t_alb, t_mr, t_norm))
        with open(os.path.join(tassel_dir, f"tip_crescent_star_{style}.glb"), "wb") as f:
            f.write(build_glb(cs_p, cs_n, cs_t, cs_u, cs_i, t_alb, t_mr, t_norm, double_sided=True))
        with open(os.path.join(tassel_dir, f"tip_tulip_{style}.glb"), "wb") as f:
            f.write(build_glb(tul_p, tul_n, tul_t, tul_u, tul_i, t_alb, t_mr, t_norm))

    ip, inorm, itan, iuv, iidx = make_imame_mesh_with_clean_uv(radial_segments=72)
    pos_b = pad4(ip.astype(np.float32).tobytes(), 0)
    norm_b = pad4(inorm.astype(np.float32).tobytes(), 0)
    tan_b = pad4(itan.astype(np.float32).tobytes(), 0)
    uv_b = pad4(iuv.astype(np.float32).tobytes(), 0)
    idx_b = pad4(iidx.astype(np.uint16).tobytes(), 0)
    with open(os.path.join(MODELS_DIR, "imame_mesh.bin"), "wb") as f:
        f.write(pos_b + norm_b + tan_b + uv_b + idx_b)

    imame_json = {
        "vertexCount": int(len(ip)),
        "indexCount": int(len(iidx)),
        "posLen": int(len(ip.astype(np.float32).tobytes())),
        "normLen": int(len(inorm.astype(np.float32).tobytes())),
        "tanLen": int(len(itan.astype(np.float32).tobytes())),
        "uvLen": int(len(iuv.astype(np.float32).tobytes())),
        "idxLen": int(len(iidx.astype(np.uint16).tobytes())),
        "posPadded": len(pos_b),
        "normPadded": len(norm_b),
        "tanPadded": len(tan_b),
        "uvPadded": len(uv_b),
        "idxPadded": len(idx_b),
        "min": np.round(ip.min(axis=0), 6).tolist(),
        "max": np.round(ip.max(axis=0), 6).tolist(),
    }
    with open(os.path.join(MODELS_DIR, "imame_mesh.json"), "w", encoding="utf-8") as f:
        json.dump(imame_json, f, separators=(",", ":"))

    generate_studio_ibl_ktx(os.path.join(ENV_DIR, "studio_ibl.ktx"))
    print("Generated photorealistic 3D GLBs, imame base textures, and chiaroscuro IBL.")


if __name__ == "__main__":
    main()
