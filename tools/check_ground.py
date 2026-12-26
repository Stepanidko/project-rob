"""Measure grounded map objects against the island or pavement surface."""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

MAP = Path(__file__).resolve().parents[1] / "src" / "map" / "Map.rbxmx"
GROUND = 14.0
PAVE_TOP = GROUND - 0.08 + 1.2
TOLERANCE = 0.06

GROUNDED = {
    "Hangar": GROUND,
    "HangarGateL": GROUND,
    "HangarGateR": GROUND,
    "HangarDoor": GROUND,
    "Tower": GROUND,
    "Bunker": GROUND,
    "BunkerMound": GROUND,
    "AssemblyTable": GROUND,
    "Catapult": PAVE_TOP,
    "CatapultFootL": PAVE_TOP,
    "CatapultFootR": PAVE_TOP,
    "CatapultLegFL": PAVE_TOP,
    "CatapultLegFR": PAVE_TOP,
    "CatapultLegRL": PAVE_TOP,
    "CatapultLegRR": PAVE_TOP,
    "Stand_sokol": GROUND,
    "Stand_korshun": GROUND,
    "Stand_grif": GROUND,
    "AttackerSpawn": GROUND,
    "DefenderSpawn": GROUND,
    "Lobby": GROUND,
    "IslandSpawn": GROUND,
    "House1": GROUND,
    "House2": GROUND,
    "House3": GROUND,
    "House4": GROUND,
    "House5": GROUND,
    "House6": GROUND,
    "House7": GROUND,
    "TownHall": GROUND,
    "warehouse_a": GROUND,
    "warehouse_b": GROUND,
    "fuel": GROUND,
    "radar": GROUND,
    "power": GROUND,
    "DefenderBase": GROUND - 0.08,
    "BaseHQ": GROUND,
    "Barracks": GROUND,
    "BaseRoad": GROUND - 0.08,
    "Tank1": GROUND,
    "Tank2": GROUND,
    "Tank3": GROUND,
    "Tank4": GROUND,
    "Column": GROUND,
    "BridgePier1": GROUND,
    "BridgePier2": GROUND,
    "BridgePier3": GROUND,
    "BridgeBPier1": GROUND,
    "BridgeBPier2": GROUND,
    "BridgeBPier3": GROUND,
    "TransformerA": GROUND,
    "TransformerB": GROUND,
    "Pier": GROUND,
    "ManpadsCrate1": GROUND,
    "ManpadsCrate2": GROUND,
    "ManpadsCrate3": GROUND,
    "MainRoad": GROUND - 0.08,
    "CrossRoad": GROUND - 0.08,
    "Runway": GROUND - 0.08,
    "TaxiwayParallel": GROUND - 0.08,
    "TaxiExitNorth": GROUND - 0.08,
    "TaxiExitSouth": GROUND - 0.08,
    "TaxiToApron": GROUND - 0.08,
    "Apron": GROUND - 0.08,
}

ITEM = re.compile(
    r'<Item class="(Part|WedgePart|SpawnLocation|VehicleSeat|Seat)"[^>]*>'
    r"<Properties>(.*?)</Properties>",
    re.S,
)


def prop(block: str, name: str) -> str | None:
    match = re.search(rf'<string name="{name}">([^<]*)</string>', block)
    return match.group(1) if match else None


def vector(block: str) -> tuple[float, float, float] | None:
    match = re.search(
        r'<Vector3 name="size"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z></Vector3>',
        block,
    )
    if not match:
        return None
    return float(match.group(1)), float(match.group(2)), float(match.group(3))


def frame(block: str) -> tuple[float, float, float, list[float]] | None:
    match = re.search(
        r'<CoordinateFrame name="CFrame"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>'
        r"<R00>([^<]+)</R00><R01>([^<]+)</R01><R02>([^<]+)</R02>"
        r"<R10>([^<]+)</R10><R11>([^<]+)</R11><R12>([^<]+)</R12>"
        r"<R20>([^<]+)</R20><R21>([^<]+)</R21><R22>([^<]+)</R22>",
        block,
    )
    if not match:
        return None
    x, y, z = float(match.group(1)), float(match.group(2)), float(match.group(3))
    rot = [float(match.group(i)) for i in range(4, 13)]
    return x, y, z, rot


def shape_of(block: str, class_name: str) -> str:
    if class_name != "Part":
        return "Block"
    match = re.search(r'<token name="shape">(\d+)</token>', block)
    token = int(match.group(1)) if match else 1
    return {0: "Ball", 1: "Block", 2: "Cylinder"}.get(token, "Block")


def parse_parts(text: str) -> list[dict]:
    parts = []
    for match in ITEM.finditer(text):
        block = match.group(2)
        name = prop(block, "Name")
        size = vector(block)
        placed = frame(block)
        if not name or not size or not placed:
            continue
        x, y, z, rot = placed
        parts.append(
            {
                "name": name,
                "size": size,
                "x": x,
                "y": y,
                "z": z,
                "rot": rot,
                "shape": shape_of(block, match.group(1)),
                "start": match.start(),
            }
        )
    return parts


def bottom(part: dict) -> float:
    sx, sy, sz = part["size"]
    rot = part["rot"]
    if part["shape"] == "Ball":
        extent = max(sx, sy, sz) / 2
    elif part["shape"] == "Cylinder":
        axis_y = rot[3]
        radius = sy / 2
        extent = abs(axis_y) * (sx / 2) + radius * math.sqrt(max(0.0, 1.0 - axis_y * axis_y))
    else:
        extent = abs(rot[3]) * sx / 2 + abs(rot[4]) * sy / 2 + abs(rot[5]) * sz / 2
    return part["y"] - extent


def model_chunk(text: str, name: str) -> str:
    marker = f'<string name="Name">{name}</string>'
    at = text.find(marker)
    if at < 0:
        return ""
    start = text.rfind('<Item class="Model"', 0, at)
    depth = 0
    i = start
    while i < len(text):
        next_open = text.find("<Item ", i)
        next_close = text.find("</Item>", i)
        if next_close < 0:
            break
        if next_open >= 0 and next_open < next_close:
            depth += 1
            i = next_open + 5
        else:
            depth -= 1
            i = next_close + 7
            if depth == 0:
                return text[start:i]
    return text[start:]


def report(name: str, gap: float, detail: str) -> bool:
    ok = abs(gap) <= TOLERANCE
    print(f"{'OK' if ok else 'BAD'} {name}: {detail}, gap {gap:.3f}")
    return ok


def main() -> int:
    text = MAP.read_text(encoding="utf-8")
    parts = parse_parts(text)
    found = {}
    for part in parts:
        if part["name"] in GROUNDED and part["name"] not in found:
            found[part["name"]] = part

    failed = 0
    for name, surface in GROUNDED.items():
        part = found.get(name)
        if not part:
            print(f"MISSING {name}")
            failed += 1
            continue
        gap = bottom(part) - surface
        if not report(name, gap, f"bottom {bottom(part):.3f}, surface {surface:.3f}"):
            failed += 1

    for door in parts:
        if door["name"].endswith("Door") and door["name"] not in GROUNDED:
            gap = bottom(door) - GROUND
            if not report(door["name"], gap, f"bottom {bottom(door):.3f}, surface {GROUND:.3f}"):
                failed += 1

    for drone_id in ("sokol", "korshun", "grif"):
        stand = found.get(f"Stand_{drone_id}")
        chunk = model_chunk(text, f"Display_{drone_id}")
        pieces = parse_parts(chunk)
        if not stand or not pieces:
            print(f"MISSING Display_{drone_id}")
            failed += 1
            continue
        stand_top = stand["y"] + stand["size"][1] / 2
        lowest = min(pieces, key=bottom)
        gap = bottom(lowest) - stand_top
        if not report(
            f"Display_{drone_id}.{lowest['name']}",
            gap,
            f"bottom {bottom(lowest):.3f}, stand {stand_top:.3f}",
        ):
            failed += 1

    surfaces = {"LaunchPickup": PAVE_TOP, "PickupMG1": GROUND, "PickupMG2": GROUND}
    for model_name, surface in surfaces.items():
        chunk = model_chunk(text, model_name)
        pieces = parse_parts(chunk)
        wheels = [part for part in pieces if part["name"].startswith("Wheel")]
        if len(wheels) < 4:
            print(f"BAD {model_name}: wheels {len(wheels)}")
            failed += 1
            continue
        for wheel in wheels:
            axis_y = abs(wheel["rot"][3])
            if axis_y > 0.2:
                print(f"BAD {model_name}.{wheel['name']}: axle is not sideways")
                failed += 1
            gap = bottom(wheel) - surface
            if not report(
                f"{model_name}.{wheel['name']}",
                gap,
                f"bottom {bottom(wheel):.3f}, surface {surface:.3f}",
            ):
                failed += 1
        sunk = [part for part in pieces if bottom(part) < surface - TOLERANCE]
        for part in sunk:
            print(f"BAD {model_name}.{part['name']}: sunk to {bottom(part):.3f}, surface {surface:.3f}")
            failed += 1

    rail = next((part for part in parts if part["name"] == "CatapultRail"), None)
    carriage = next((part for part in parts if part["name"] == "CatapultCarriage"), None)
    if not rail or not carriage:
        print("MISSING CatapultRail or CatapultCarriage")
        failed += 1
    else:
        for name, part in (("CatapultRail", rail), ("CatapultCarriage", carriage)):
            gap = bottom(part) - PAVE_TOP
            ok = gap >= -TOLERANCE
            print(f"{'OK' if ok else 'BAD'} {name}: bottom {bottom(part):.3f}, runway {PAVE_TOP:.3f}, clear {gap:.3f}")
            if not ok:
                failed += 1
        # Local -Z is the look direction. A rising rail has its look end higher than the start.
        look_y = -rail["rot"][5]
        low_end_higher = look_y > 0.05
        print(f"{'OK' if low_end_higher else 'BAD'} CatapultRail look rises: look Y {look_y:.3f}")
        if not low_end_higher:
            failed += 1

    print("FAIL" if failed else "PASS", failed)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
