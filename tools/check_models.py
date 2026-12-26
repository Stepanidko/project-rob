"""Compare built UAV, pickup, and launcher geometry with the reference set."""

from __future__ import annotations

import importlib.util
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAP = ROOT / "src" / "map" / "Map.rbxmx"

spec = importlib.util.spec_from_file_location("check_ground", ROOT / "tools" / "check_ground.py")
ground = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ground)

# 1 stud = 1 ft. Real lengths: Orlan-10 5.91 ft, Forpost 19.19 ft, TB2 21.33 ft.
# Sokol stays at the accepted readable body length; Korshun and Grif follow the foot sizes.
REFERENCES = {
    "sokol": {"name": "Orlan-10", "ratio": 3.1 / 1.8, "length": 6.2, "span": 10.6, "layout": ("Fin", "Prop", "Wing")},
    "korshun": {
        "name": "Forpost",
        "ratio": 8.55 / 5.85,
        "length": 19.2,
        "span": 28.1,
        "layout": ("BoomL", "BoomR", "Camera", "FinL", "FinR"),
    },
    "grif": {
        "name": "Bayraktar TB2",
        "ratio": 12.0 / 6.5,
        "length": 21.3,
        "span": 39.4,
        "layout": ("BoomL", "VtailL", "VtailR", "Camera"),
    },
}


def axis_extent(part, axis):
    sx, sy, sz = part["size"]
    rot = part["rot"]
    if axis == "x":
        return abs(rot[0]) * sx / 2 + abs(rot[1]) * sy / 2 + abs(rot[2]) * sz / 2, part["x"]
    if axis == "y":
        return abs(rot[3]) * sx / 2 + abs(rot[4]) * sy / 2 + abs(rot[5]) * sz / 2, part["y"]
    return abs(rot[6]) * sx / 2 + abs(rot[7]) * sy / 2 + abs(rot[8]) * sz / 2, part["z"]


def bounds(parts, axis):
    lows, highs = [], []
    for part in parts:
        half, center = axis_extent(part, axis)
        lows.append(center - half)
        highs.append(center + half)
    return min(lows), max(highs)


def main() -> int:
    text = MAP.read_text(encoding="utf-8")
    failed = 0
    measured = {}
    for drone_id, ref in REFERENCES.items():
        parts = ground.parse_parts(ground.model_chunk(text, f"Display_{drone_id}"))
        names = {part["name"] for part in parts}
        missing = [name for name in ref["layout"] if name not in names]
        wing = next((part for part in parts if part["name"] == "Wing"), None)
        body = next((part for part in parts if part["name"] == "Body"), None)
        if not wing or not body or missing:
            print(f"BAD {drone_id}: missing {missing or 'Wing/Body'}")
            failed += 1
            continue
        z0, z1 = bounds(parts, "z")
        x0, x1 = bounds(parts, "x")
        overall = z1 - z0
        span = wing["size"][0]
        # Sokol's nose prop and tail extend past the fuselage; the reference ratio uses the body length.
        length = body["size"][0] if drone_id == "sokol" else overall
        ratio = span / length
        measured[drone_id] = overall
        length_ok = abs(length - ref["length"]) <= (0.2 if drone_id == "sokol" else 1.6)
        span_ok = abs(span - ref["span"]) <= 0.4
        ratio_ok = abs(ratio - ref["ratio"]) <= 0.18
        high_wing = wing["y"] > body["y"] + body["size"][1] / 2 - 0.05
        ok = length_ok and span_ok and ratio_ok and high_wing and not missing
        print(
            f"{'OK' if ok else 'BAD'} {drone_id} vs {ref['name']}: "
            f"length {length:.2f}, overall {overall:.2f}, span {span:.2f}, ratio {ratio:.2f}, ref {ref['ratio']:.2f}, "
            f"high wing {high_wing}"
        )
        if not ok:
            failed += 1
        if drone_id == "grif":
            left = next(part for part in parts if part["name"] == "VtailL")
            right = next(part for part in parts if part["name"] == "VtailR")
            boom_l = next(part for part in parts if part["name"] == "BoomL")
            boom_r = next(part for part in parts if part["name"] == "BoomR")
            # Inverted V: left tail rolls negative, right tail rolls positive, and each tail sits on its boom.
            inverted = left["rot"][1] > 0.2 and right["rot"][1] < -0.2
            on_booms = abs(left["x"] - boom_l["x"]) <= 0.2 and abs(right["x"] - boom_r["x"]) <= 0.2
            print(
                f"{'OK' if inverted and on_booms else 'BAD'} grif inverted V: "
                f"left roll {math.degrees(math.asin(max(-1, min(1, left['rot'][1])))):.1f}, "
                f"tails on booms {on_booms}"
            )
            if not (inverted and on_booms):
                failed += 1

    pickup = ground.parse_parts(ground.model_chunk(text, "LaunchPickup"))
    body = next(part for part in pickup if part["name"] == "Body")
    wheel = next(part for part in pickup if part["name"] == "Wheel1")
    left = [part for part in pickup if part["name"] in ("FenderFL", "FenderRL")]
    right = [part for part in pickup if part["name"] in ("FenderFR", "FenderRR")]
    # The truck faces +X, so width is the Z span of the outer fender faces.
    width = bounds(right, "z")[1] - bounds(left, "z")[0]
    rail = next(part for part in pickup if part["name"] == "LaunchRail")
    checks = {
        "length": (body["size"][2], 19.4, 0.3),
        "width": (body["size"][0], 7.3, 0.3),
        "fender width": (width, 7.4, 0.35),
        "tire": (wheel["size"][1], 2.92, 0.08),
        "rail": (rail["size"][2], 21.0, 0.2),
    }
    for label, (got, want, tol) in checks.items():
        ok = abs(got - want) <= tol
        print(f"{'OK' if ok else 'BAD'} pickup {label}: {got:.2f}, ref {want:.2f}")
        if not ok:
            failed += 1

    cat_rail = next(part for part in ground.parse_parts(text) if part["name"] == "CatapultRail")
    grif_len = measured.get("grif", 21.3)
    rail_ratio = cat_rail["size"][2] / grif_len
    ok = 3.0 <= rail_ratio <= 4.2
    print(f"{'OK' if ok else 'BAD'} launcher rail/grif length: {rail_ratio:.2f} ({cat_rail['size'][2]:.1f}/{grif_len:.2f})")
    if not ok:
        failed += 1

    print("FAIL" if failed else "PASS", failed)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
