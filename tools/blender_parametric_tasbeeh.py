"""Parametric Blender Python generator for authentic 3D tasbeeh cuts (GLB export).

Usage (Blender CLI):
  blender -b -P tools/blender_parametric_tasbeeh.py -- \\
      --cut all --length 11.2 --diameter 9.2 --bore 1.4 --bevel 0.45 --spacing 0.35 \\
      --out build/blender_models
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path


def parse_args(argv: list[str]) -> argparse.Namespace:
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = argv[1:]
    parser = argparse.ArgumentParser(description="Parametric 3D Tasbeeh GLB Builder")
    parser.add_argument(
        "--cut",
        choices=["beyzi", "silindir", "arpa", "kesme", "uzun_kesim", "all"],
        default="all",
        help="Bead cut profile to generate",
    )
    parser.add_argument("--length", type=float, default=11.0, help="Bead length in mm")
    parser.add_argument("--diameter", type=float, default=9.0, help="Bead diameter in mm")
    parser.add_argument("--bore", type=float, default=1.4, help="Cord bore diameter in mm")
    parser.add_argument("--bevel", type=float, default=0.42, help="Edge chamfer/fillet mm")
    parser.add_argument("--spacing", type=float, default=0.35, help="Bead gap in mm")
    parser.add_argument(
        "--segments", type=int, default=48, help="Lathe radial & profile resolution"
    )
    parser.add_argument("--out", type=str, default="build/blender_models", help="Output dir")
    return parser.parse_args(argv)


def build_bead_profile(
    cut: str,
    length: float,
    diameter: float,
    bore: float,
    bevel: float,
    steps: int = 36,
) -> list[tuple[float, float]]:
    """Returns (radius, z) lathe profile points including inner countersunk bore hole."""
    if cut == "uzun_kesim" and abs(length - 11.0) < 0.01 and abs(diameter - 9.0) < 0.01:
        length = 20.0
        diameter = 8.0
    half_len = length * 0.5
    max_r = diameter * 0.5
    bore_r = min(max_r * 0.45, max(0.35, bore * 0.5))
    bevel_clamped = min(bevel, half_len * 0.32, (max_r - bore_r) * 0.65)
    pts: list[tuple[float, float]] = []

    # Countersunk entry bore -> outer waist -> countersunk exit bore
    pts.append((bore_r, -half_len))
    pts.append((bore_r + bevel_clamped * 0.35, -half_len))

    for i in range(steps + 1):
        t = i / steps  # 0..1 from bottom to top
        y = -1.0 + 2.0 * t
        ay = abs(y)
        z = y * half_len
        if cut == "beyzi":
            ovoid = 1.0 + 0.07 * y * (1.0 - ay)
            r_frac = math.sqrt(max(0.0, 1.0 - ay * ay)) * ovoid
            r = max(bore_r + bevel_clamped * 0.35, max_r * r_frac)
        elif cut == "uzun_kesim":
            corner_y = 0.88
            if ay <= corner_y:
                r = max_r
            else:
                ky = min(1.0, (ay - corner_y) / (1.0 - corner_y))
                r = (max_r - bevel_clamped) + bevel_clamped * math.sqrt(max(0.0, 1.0 - ky * ky))
                z = math.copysign(half_len - bevel_clamped + bevel_clamped * ky, y)
            r = max(bore_r + bevel_clamped * 0.35, r)
        elif cut == "silindir":
            corner_y = 0.78
            if ay <= corner_y:
                r = max_r
            else:
                ky = min(1.0, (ay - corner_y) / (1.0 - corner_y))
                r = (max_r - bevel_clamped) + bevel_clamped * math.sqrt(max(0.0, 1.0 - ky * ky))
                z = math.copysign(half_len - bevel_clamped + bevel_clamped * ky, y)
            r = max(bore_r + bevel_clamped * 0.35, r)
        elif cut == "kesme":
            chamfer = 0.0
            if ay > 0.70:
                chamfer = min(1.0, (ay - 0.70) / 0.30)
            waist = 1.0 - 0.04 * y * y
            r = max_r * (waist * (1.0 - chamfer) + 0.72 * chamfer)
            r = max(bore_r + bevel_clamped * 0.35, r)
        else:  # arpa
            r = max(bore_r + bevel_clamped * 0.35, max_r * math.sqrt(max(0.0, 1.0 - ay * ay)))
        pts.append((r, z))

    pts.append((bore_r + bevel_clamped * 0.35, half_len))
    pts.append((bore_r, half_len))
    return pts


def build_imame_profile(length: float, diameter: float) -> list[tuple[float, float]]:
    """Returns a matching Ottoman pear-profile imame with cord channel."""
    total_h = length * 3.1
    max_r = diameter * 0.62
    bore_r = max(0.4, diameter * 0.09)
    pts: list[tuple[float, float]] = [(bore_r, 0.0)]
    for i in range(49):
        t = i / 48.0
        z = t * total_h
        belly = math.sin(min(1.0, max(0.0, (t - 0.14) / 0.68)) * math.pi * 0.65)
        r = bore_r + (max_r - bore_r) * (0.28 + 0.72 * max(0.0, belly) ** 1.25)
        pts.append((r, z))
    pts.append((bore_r, total_h))
    return pts


def revolve_profile_in_blender(name: str, profile: list[tuple[float, float]], segs: int):
    import bpy  # type: ignore

    verts = []
    faces = []
    n_prof = len(profile)
    for s in range(segs):
        theta = (2.0 * math.pi * s) / segs
        ct = math.cos(theta)
        st = math.sin(theta)
        for r, z in profile:
            verts.append((r * ct * 0.001, r * st * 0.001, z * 0.001))

    for s in range(segs):
        s_next = (s + 1) % segs
        base = s * n_prof
        next_base = s_next * n_prof
        for p in range(n_prof - 1):
            faces.append((base + p, next_base + p, next_base + p + 1, base + p + 1))

    mesh = bpy.data.meshes.new(f"{name}_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def export_cuts_with_blender(args: argparse.Namespace) -> None:
    import bpy  # type: ignore

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    cuts = (
        ["beyzi", "silindir", "arpa", "kesme", "uzun_kesim"]
        if args.cut == "all"
        else [args.cut]
    )

    for cut in cuts:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bead_prof = build_bead_profile(
            cut=cut,
            length=args.length,
            diameter=args.diameter,
            bore=args.bore,
            bevel=args.bevel,
        )
        bead_obj = revolve_profile_in_blender(f"bead_{cut}", bead_prof, args.segments)
        bead_obj.location = (0.0, 0.0, 0.0)

        imame_prof = build_imame_profile(args.length, args.diameter)
        imame_obj = revolve_profile_in_blender(f"imame_{cut}", imame_prof, args.segments)
        imame_obj.location = (0.0, 0.0, -(args.length + args.spacing) * 0.002)

        glb_path = out_dir / f"tasbeeh_{cut}.glb"
        bpy.ops.export_scene.gltf(filepath=str(glb_path), export_format="GLB")
        print(f"Exported parametric GLB: {glb_path}")


if __name__ == "__main__":
    parsed = parse_args(sys.argv)
    try:
        import bpy  # type: ignore  # noqa: F401
    except ImportError:
        cuts = (
            ["beyzi", "silindir", "arpa", "kesme", "uzun_kesim"]
            if parsed.cut == "all"
            else [parsed.cut]
        )
        for c in cuts:
            prof = build_bead_profile(c, parsed.length, parsed.diameter, parsed.bore, parsed.bevel)
            eff_len = 20.0 if (c == "uzun_kesim" and abs(parsed.length - 11.0) < 0.01) else parsed.length
            eff_dia = 8.0 if (c == "uzun_kesim" and abs(parsed.diameter - 9.0) < 0.01) else parsed.diameter
            print(f"[dry-run] cut={c} profile_pts={len(prof)} span={eff_len}x{eff_dia}mm")
        sys.exit(0)
    export_cuts_with_blender(parsed)
