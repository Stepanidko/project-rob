"""Build a static Roblox Map.rbxmx so islands exist in Edit mode."""

from __future__ import annotations

import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "src" / "map" / "Map.rbxmx"

MAT = {
    "SmoothPlastic": 272,
    "Wood": 512,
    "WoodPlanks": 528,
    "Slate": 800,
    "Concrete": 816,
    "DiamondPlate": 1056,
    "Metal": 1088,
    "Grass": 1280,
    "Sand": 1296,
    "Asphalt": 1376,
    "Glass": 1568,
    "Rubber": 1312,
}
SHAPE = {"Ball": 0, "Block": 1, "Cylinder": 2}

I1 = (-1200.0, 10.0, 0.0)
I2 = (1200.0, 10.0, 0.0)


class CF:
    def __init__(self, x=0.0, y=0.0, z=0.0, r=None):
        self.x, self.y, self.z = float(x), float(y), float(z)
        self.r = r or [1, 0, 0, 0, 1, 0, 0, 0, 1]

    def pos(self):
        return (self.x, self.y, self.z)


def vadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def vsub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vmul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def vdot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def vcross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def vnorm(a):
    l = math.sqrt(vdot(a, a)) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


def cf_new(x, y, z):
    return CF(x, y, z)


def cf_look(pos, target):
    look = vnorm(vsub(target, pos))
    z = vmul(look, -1)
    up = (0.0, 1.0, 0.0)
    x = vcross(up, z)
    if vdot(x, x) < 1e-8:
        x = (1.0, 0.0, 0.0)
    x = vnorm(x)
    y = vcross(z, x)
    return CF(
        pos[0],
        pos[1],
        pos[2],
        [x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2]],
    )


def cf_mul(a: CF, b: CF) -> CF:
    ar, br = a.r, b.r
    r = [
        ar[0] * br[0] + ar[1] * br[3] + ar[2] * br[6],
        ar[0] * br[1] + ar[1] * br[4] + ar[2] * br[7],
        ar[0] * br[2] + ar[1] * br[5] + ar[2] * br[8],
        ar[3] * br[0] + ar[4] * br[3] + ar[5] * br[6],
        ar[3] * br[1] + ar[4] * br[4] + ar[5] * br[7],
        ar[3] * br[2] + ar[4] * br[5] + ar[5] * br[8],
        ar[6] * br[0] + ar[7] * br[3] + ar[8] * br[6],
        ar[6] * br[1] + ar[7] * br[4] + ar[8] * br[7],
        ar[6] * br[2] + ar[7] * br[5] + ar[8] * br[8],
    ]
    px = a.x + ar[0] * b.x + ar[1] * b.y + ar[2] * b.z
    py = a.y + ar[3] * b.x + ar[4] * b.y + ar[5] * b.z
    pz = a.z + ar[6] * b.x + ar[7] * b.y + ar[8] * b.z
    return CF(px, py, pz, r)


def cf_offset(cf: CF, x, y, z) -> CF:
    return cf_mul(cf, CF(x, y, z))


def cf_angles(rx, ry, rz) -> CF:
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    # Rz * Ry * Rx, matching common Roblox composition for simple cases we use
    rxm = CF(0, 0, 0, [1, 0, 0, 0, cx, -sx, 0, sx, cx])
    rym = CF(0, 0, 0, [cy, 0, sy, 0, 1, 0, -sy, 0, cy])
    rzm = CF(0, 0, 0, [cz, -sz, 0, sz, cz, 0, 0, 0, 1])
    return cf_mul(cf_mul(rzm, rym), rxm)


def island(base, dx, dy, dz):
    return (base[0] + dx, base[1] + dy, base[2] + dz)


class Builder:
    def __init__(self):
        self.n = 0
        self.chunks: list[str] = []

    def ref(self) -> str:
        self.n += 1
        return f"RBX{self.n}"

    def color(self, rgb):
        r, g, b = rgb
        return r * 65536 + g * 256 + b

    def cf_xml(self, cf: CF) -> str:
        r = cf.r
        return (
            f"<CoordinateFrame name=\"CFrame\">"
            f"<X>{cf.x:.5f}</X><Y>{cf.y:.5f}</Y><Z>{cf.z:.5f}</Z>"
            f"<R00>{r[0]:.6f}</R00><R01>{r[1]:.6f}</R01><R02>{r[2]:.6f}</R02>"
            f"<R10>{r[3]:.6f}</R10><R11>{r[4]:.6f}</R11><R12>{r[5]:.6f}</R12>"
            f"<R20>{r[6]:.6f}</R20><R21>{r[7]:.6f}</R21><R22>{r[8]:.6f}</R22>"
            f"</CoordinateFrame>"
        )

    def part(
        self,
        name,
        size,
        cf: CF,
        color,
        material="SmoothPlastic",
        anchored=True,
        collide=True,
        transparency=0.0,
        shape="Block",
        children="",
        class_name="Part",
    ) -> str:
        rid = self.ref()
        extra = ""
        if class_name == "Part":
            extra = f'<token name="shape">{SHAPE[shape]}</token>'
        return (
            f'<Item class="{class_name}" referent="{rid}"><Properties>'
            f'<string name="Name">{name}</string>'
            f'<bool name="Anchored">{str(anchored).lower()}</bool>'
            f'<bool name="CanCollide">{str(collide).lower()}</bool>'
            f'<float name="Transparency">{transparency}</float>'
            f'<token name="Material">{MAT.get(material, 272)}</token>'
            f'<Color3uint8 name="Color3uint8">{self.color(color)}</Color3uint8>'
            f'<Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>'
            f"{self.cf_xml(cf)}{extra}"
            f"</Properties>{children}</Item>"
        ), rid

    def label(self, text, height=4) -> str:
        return (
            f'<Item class="BillboardGui" referent="{self.ref()}"><Properties>'
            f'<string name="Name">Label</string>'
            f'<Vector3 name="StudsOffset"><X>0</X><Y>{height}</Y><Z>0</Z></Vector3>'
            f'<bool name="AlwaysOnTop">true</bool>'
            f'<bool name="Enabled">false</bool>'
            f'<UDim2 name="Size"><XS>0</XS><XO>200</XO><YS>0</YS><YO>30</YO></UDim2>'
            f"</Properties>"
            f'<Item class="TextLabel" referent="{self.ref()}"><Properties>'
            f'<string name="Name">Text</string>'
            f'<string name="Text">{text}</string>'
            f'<bool name="TextScaled">true</bool>'
            f'<float name="BackgroundTransparency">1</float>'
            f'<float name="TextStrokeTransparency">0.35</float>'
            f'<Color3 name="TextColor3"><R>1</R><G>1</G><B>1</B></Color3>'
            f'<UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>'
            f"</Properties></Item></Item>"
        )

    def prompt(self, action, obj) -> str:
        return (
            f'<Item class="ProximityPrompt" referent="{self.ref()}"><Properties>'
            f'<string name="Name">ProximityPrompt</string>'
            f'<string name="ActionText">{action}</string>'
            f'<string name="ObjectText">{obj}</string>'
            f'<float name="HoldDuration">0.15</float>'
            f'<float name="MaxActivationDistance">14</float>'
            f'<bool name="RequiresLineOfSight">false</bool>'
            f"</Properties></Item>"
        )

    def weld(self, a, b) -> str:
        return (
            f'<Item class="WeldConstraint" referent="{self.ref()}"><Properties>'
            f'<string name="Name">WeldConstraint</string>'
            f'<Ref name="Part0">{a}</Ref><Ref name="Part1">{b}</Ref>'
            f"</Properties></Item>"
        )


def main():
    b = Builder()
    items: list[str] = []

    def add_part(*args, label=None, prompt=None, **kwargs):
        xml, rid = b.part(*args, **kwargs)
        extra = ""
        if label:
            extra += b.label(label, (args[1][1] if len(args) > 1 else 4) / 2 + 4)
        if prompt:
            extra += b.prompt(*prompt)
        if extra:
            xml = xml.replace("</Item>", extra + "</Item>", 1) if xml.endswith("</Item>") else xml
            # insert children before closing of this part: last </Item>
            xml = xml[: xml.rfind("</Item>")] + extra + "</Item>"
        items.append(xml)
        return rid

    # rebuild add_part more cleanly
    items.clear()

    def add(name, size, cf, color, **kw):
        label = kw.pop("label", None)
        prompt = kw.pop("prompt", None)
        xml, rid = b.part(name, size, cf, color, **kw)
        extra = ""
        if label:
            extra += b.label(label, size[1] / 2 + 4)
        if prompt:
            extra += b.prompt(*prompt)
        if extra:
            xml = xml[: xml.rfind("</Item>")] + extra + "</Item>"
        items.append(xml)
        return rid

    add("Water", (5200, 6, 2800), cf_new(0, -3, 0), (36, 92, 140), material="Glass", transparency=0.22, collide=False)
    add("Island1Sand", (16, 1080, 1080), cf_mul(cf_new(I1[0], 2, I1[2]), cf_angles(0, 0, math.radians(90))), (196, 178, 124), material="Sand", shape="Cylinder")
    add("Island1Ground", (8, 1000, 1000), cf_mul(cf_new(I1[0], 10, I1[2]), cf_angles(0, 0, math.radians(90))), (86, 124, 68), material="Grass", shape="Cylinder", label="Остров 1: аэродром")
    add("Island2Sand", (16, 1080, 1080), cf_mul(cf_new(I2[0], 2, I2[2]), cf_angles(0, 0, math.radians(90))), (196, 178, 124), material="Sand", shape="Cylinder")
    add("Island2Ground", (8, 1000, 1000), cf_mul(cf_new(I2[0], 10, I2[2]), cf_angles(0, 0, math.radians(90))), (82, 118, 66), material="Grass", shape="Cylinder")
    add("River", (240, 3.4, 2800), cf_new(0, 0.6, 0), (28, 78, 118), material="Glass", transparency=0.18, collide=False)
    add("RiverBankL", (18, 2.2, 2800), cf_new(-128, 1.4, 0), (92, 84, 58), material="Sand")
    add("RiverBankR", (18, 2.2, 2800), cf_new(128, 1.4, 0), (92, 84, 58), material="Sand")

    # Island cylinder is 8 studs tall, centered at I1.y=10, so the grass top is y=14.
    # Pavement is sunk 0.08 into the grass and every taxi piece shares the same top.
    ground_top = I1[1] + 4.0
    pave_h = 1.2
    pave_bottom = ground_top - 0.08
    pave_y = pave_bottom + pave_h / 2 - I1[1]
    mark_h = 0.08
    mark_y = pave_bottom + pave_h + mark_h / 2 - I1[1]

    add("Runway", (64, pave_h, 900), cf_new(*island(I1, -160, pave_y, 0)), (38, 40, 44), material="Asphalt", label="Аэродром")
    add("RunwayEdgeL", (1.4, mark_h, 900), cf_new(*island(I1, -191, mark_y, 0)), (230, 230, 220), collide=False)
    add("RunwayEdgeR", (1.4, mark_h, 900), cf_new(*island(I1, -129, mark_y, 0)), (230, 230, 220), collide=False)
    for i in range(-20, 21):
        add("Dash", (1.8, mark_h, 14), cf_new(*island(I1, -160, mark_y, i * 22)), (230, 230, 220), collide=False)
    for z in (-430, 430):
        for xoff in (-24, -16, -8, 0, 8, 16, 24):
            add("Threshold", (4.6, mark_h, 20), cf_new(*island(I1, -160 + xoff, mark_y, z)), (230, 230, 220), collide=False)

    add("TaxiwayParallel", (28, pave_h, 820), cf_new(*island(I1, -48, pave_y, 0)), (58, 60, 64), material="Asphalt", label="Рулёжная дорожка")
    # Exits run from the runway centerline to the taxiway centerline, so both joints overlap.
    add("TaxiExitNorth", (112, pave_h, 24), cf_new(*island(I1, -104, pave_y, 240)), (58, 60, 64), material="Asphalt")
    add("TaxiExitSouth", (112, pave_h, 24), cf_new(*island(I1, -104, pave_y, -240)), (58, 60, 64), material="Asphalt")
    add("TaxiToApron", (96, pave_h, 24), cf_new(*island(I1, 8, pave_y, 36)), (58, 60, 64), material="Asphalt")
    add("Apron", (190, pave_h, 140), cf_new(*island(I1, 96, pave_y, 36)), (64, 66, 70), material="Asphalt", label="Перрон")

    def building(name, pos, size, color, roof, label=None, door=(4.4, 7.6, 0.35)):
        # pos.y is ignored: the body sits on the grass.
        grounded = (pos[0], ground_top + size[1] / 2, pos[2])
        cf = cf_new(*grounded)
        add(name, size, cf, color, material="Concrete", label=label)
        add(name + "Roof", (size[0] + 2.0, 1.4, size[2] + 2.0), cf_offset(cf, 0, size[1] / 2 + 0.7, 0), roof, material="Slate")
        add(name + "Door", door, cf_offset(cf, 0, -size[1] / 2 + door[1] / 2, -size[2] / 2 - 0.12), (48, 36, 28), material="Wood", collide=False)

    tower_x, tower_z = I1[0] + 250, I1[2] - 250
    add("Tower", (18, 52, 18), cf_new(tower_x, ground_top + 26, tower_z), (168, 172, 176), material="Concrete", label="Вышка")
    add("TowerCab", (28, 8, 28), cf_new(tower_x, ground_top + 52 + 4, tower_z), (150, 156, 160), material="Concrete")
    add("TowerWindowN", (22, 3.2, 0.3), cf_new(tower_x, ground_top + 56, tower_z - 14.1), (92, 124, 142), material="Glass", transparency=0.35, collide=False)
    add("TowerWindowS", (22, 3.2, 0.3), cf_new(tower_x, ground_top + 56, tower_z + 14.1), (92, 124, 142), material="Glass", transparency=0.35, collide=False)
    add("TowerWindowE", (0.3, 3.2, 22), cf_new(tower_x + 14.1, ground_top + 56, tower_z), (92, 124, 142), material="Glass", transparency=0.35, collide=False)
    add("TowerWindowW", (0.3, 3.2, 22), cf_new(tower_x - 14.1, ground_top + 56, tower_z), (92, 124, 142), material="Glass", transparency=0.35, collide=False)
    add("TowerRoof", (30, 1.2, 30), cf_new(tower_x, ground_top + 60 + 0.6, tower_z), (62, 66, 70), material="Metal")
    add("TowerDoor", (4.2, 7.4, 0.35), cf_new(tower_x, ground_top + 3.7, tower_z - 9.2), (48, 36, 28), material="Wood", collide=False)

    hangar_h = 36
    hangar_x, hangar_z = I1[0] + 250, I1[2] + 80
    hangar_cf = cf_new(hangar_x, ground_top + hangar_h / 2, hangar_z)
    add("Hangar", (168, hangar_h, 96), hangar_cf, (96, 102, 108), material="Metal", label="Ангар БПЛА")
    add("HangarRoof", (176, 2.4, 104), cf_offset(hangar_cf, 0, hangar_h / 2 + 1.2, 0), (70, 76, 82), material="Metal")
    add("HangarGateL", (32, 24, 1.2), cf_new(hangar_x - 16.6, ground_top + 12, hangar_z - 48.4), (58, 64, 70), material="Metal")
    add("HangarGateR", (32, 24, 1.2), cf_new(hangar_x + 16.6, ground_top + 12, hangar_z - 48.4), (58, 64, 70), material="Metal")
    add("HangarGateTop", (68, 4.5, 1.3), cf_new(hangar_x, ground_top + 26.2, hangar_z - 48.4), (50, 54, 60), material="Metal")
    add("HangarDoor", (4.6, 8.0, 0.35), cf_new(hangar_x + 62, ground_top + 4.0, hangar_z - 48.2), (48, 36, 28), material="Wood", collide=False)

    building("Bunker", island(I1, 230, 0, 230), (80, 20, 52), (74, 80, 66), (58, 64, 52), "Бункер", door=(5.5, 8.5, 0.4))
    add("BunkerMound", (96, 6, 66), cf_new(I1[0] + 230, ground_top + 3.0, I1[2] + 230), (78, 96, 58), material="Grass", transparency=0.35, collide=False)
    add("AssemblyTable", (16, 2.2, 9), cf_new(I1[0] + 150, ground_top + 1.1, I1[2] + 150), (70, 78, 62), material="DiamondPlate", label="Сборка БПЛА", prompt=("Собрать", "Стенд сборки"))
    add("Laptop", (4.6, 0.45, 3.2), cf_new(I1[0] + 188, ground_top + 20 + 0.25, I1[2] + 230), (24, 26, 30), material="Metal", label="Ноутбук задания", prompt=("Открыть", "Ноутбук"))

    pave_top = pave_bottom + pave_h
    cat_h = 1.4
    cat_cf = cf_look(
        (-160 + I1[0], pave_top + cat_h / 2, -250 + I1[2]),
        (-160 + I1[0], pave_top + cat_h / 2, -400 + I1[2]),
    )
    # Real UAV catapults use a rail about 3 to 4 fuselage lengths long, raised 10 to 15 degrees.
    add("Catapult", (8.5, cat_h, 82), cat_cf, (64, 70, 52), material="DiamondPlate", label="Пусковая установка", prompt=("Запуск", "Пусковая установка"))
    # Pitch +12 raises local -Z, which is the launch look, so the rail climbs toward the far end.
    rail_cf = cf_mul(cf_offset(cat_cf, 0, 8.6, 0), cf_angles(math.radians(12), 0, 0))
    add("CatapultRail", (1.15, 0.28, 76), rail_cf, (176, 178, 150), material="Metal")
    add("CatapultRailL", (0.22, 0.55, 76), cf_offset(rail_cf, -0.72, 0.28, 0), (96, 100, 74), material="Metal")
    add("CatapultRailR", (0.22, 0.55, 76), cf_offset(rail_cf, 0.72, 0.28, 0), (96, 100, 74), material="Metal")
    add("CatapultCarriage", (1.8, 0.35, 2.4), cf_offset(rail_cf, 0, 0.42, 28), (48, 50, 44), material="Metal")
    add("CatapultPiston", (0.7, 0.7, 36), cf_offset(cat_cf, 1.6, 2.4, 4), (52, 54, 48), material="Metal")
    add("CatapultTank", (1.3, 1.3, 4.2), cf_offset(cat_cf, -2.4, 1.3, 30), (70, 74, 62), material="Metal")
    add("CatapultWinch", (2.2, 1.4, 2.0), cf_offset(cat_cf, 0, 1.5, 34), (42, 44, 40), material="Metal")
    add("CatapultFootL", (2.4, 0.32, 8), cf_offset(cat_cf, -3.6, -cat_h / 2 + 0.16, 30), (52, 54, 46), material="Metal")
    add("CatapultFootR", (2.4, 0.32, 8), cf_offset(cat_cf, 3.6, -cat_h / 2 + 0.16, 30), (52, 54, 46), material="Metal")
    for leg_name, lx, lz, leg_h in (
        ("CatapultLegFL", -3.4, 34, 2.07),
        ("CatapultLegFR", 3.4, 34, 2.07),
        ("CatapultLegRL", -3.4, -34, 16.53),
        ("CatapultLegRR", 3.4, -34, 16.53),
    ):
        add(leg_name, (0.7, leg_h, 0.7), cf_offset(cat_cf, lx, -cat_h / 2 + leg_h / 2, lz), (48, 50, 42), material="Metal")
    add("CatapultBraceF", (7.5, 0.28, 0.7), cf_offset(cat_cf, 0, -cat_h / 2 + 2.07, 34), (48, 50, 42), material="Metal")
    add("CatapultBraceR", (7.5, 0.28, 0.7), cf_offset(cat_cf, 0, -cat_h / 2 + 16.53, -34), (48, 50, 42), material="Metal")

    def uav_layout(drone_id):
        specs = {
            "sokol": {"body": (214, 196, 150), "wing": (232, 220, 176), "accent": (196, 92, 48), "dark": (36, 38, 34)},
            "korshun": {"body": (92, 104, 112), "wing": (64, 74, 82), "accent": (186, 78, 46), "dark": (28, 30, 32)},
            "grif": {"body": (58, 68, 52), "wing": (42, 50, 40), "accent": (78, 118, 148), "dark": (24, 26, 24)},
        }
        spec = specs[drone_id]
        parts = []

        def add_local(pname, size, offset, color, shape="Block", material="SmoothPlastic", rot=None):
            local = CF(offset[0], offset[1], offset[2])
            if rot:
                local = cf_mul(local, rot)
            parts.append((pname, size, local, color, shape, material))

        if drone_id == "sokol":
            # Orlan-10 reference: length 1.8 m, span 3.1 m, high straight wing, tall fin, nose propeller.
            length, radius, span = 6.2, 0.38, 10.6
            add_local("Body", (length, radius * 2, radius * 2), (0, 0, 0), (236, 236, 230), "Cylinder", "SmoothPlastic", cf_angles(0, math.radians(90), 0))
            add_local("Nose", (0.55, 0.55, 0.7), (0, 0, -length / 2 - 0.15), (228, 228, 222), "Ball")
            add_local("Spinner", (0.22, 0.22, 0.22), (0, 0, -length / 2 - 0.48), spec["dark"], "Ball", "Metal")
            add_local("Prop", (2.15, 0.05, 0.1), (0, 0, -length / 2 - 0.55), (28, 28, 28), "Block", "Metal")
            add_local("PropB", (0.1, 0.05, 2.15), (0, 0, -length / 2 - 0.55), (28, 28, 28), "Block", "Metal")
            add_local("Wing", (span, 0.08, 1.15), (0, radius + 0.08, 0.05), (232, 232, 226))
            add_local("TailWing", (3.4, 0.07, 0.72), (0, 0.08, length / 2 - 0.28), (226, 226, 220))
            add_local("Fin", (0.07, 1.35, 0.85), (0, 0.78, length / 2 - 0.22), (220, 220, 214), "Block", "SmoothPlastic")
            add_local("Camera", (0.38, 0.38, 0.38), (0, -radius - 0.16, -length * 0.22), (24, 26, 28), "Ball", "Glass")
            add_local("Antenna", (0.05, 0.55, 0.05), (0, radius + 0.32, 0.6), spec["dark"], "Block", "Metal")
            add_local("SkidL", (0.1, 0.08, 2.6), (-0.42, -radius - 0.42, 0.1), spec["dark"], "Block", "Metal")
            add_local("SkidR", (0.1, 0.08, 2.6), (0.42, -radius - 0.42, 0.1), spec["dark"], "Block", "Metal")
        elif drone_id == "korshun":
            # Forpost / Searcher II reference: length 5.85 m, span 8.55 m, twin booms, pusher, nose camera.
            length, radius, span = 19.2, 1.08, 28.1
            add_local("Body", (14.2, radius * 2, radius * 2), (0, 0, -0.8), (168, 172, 166), "Cylinder", "SmoothPlastic", cf_angles(0, math.radians(90), 0))
            add_local("Nose", (1.8, 1.8, 1.8), (0, -0.04, -length / 2 + 0.4), (160, 164, 158), "Ball")
            add_local("Camera", (1.15, 1.15, 1.15), (0, -radius - 0.5, -length * 0.28), (20, 22, 24), "Ball", "Glass")
            add_local("Wing", (span, 0.2, 3.2), (0, radius + 0.18, -0.3), (150, 154, 148))
            add_local("Blister", (1.1, 0.42, 3.6), (0, radius + 0.12, 0.6), (90, 94, 88), "Block", "Metal")
            add_local("BoomL", (0.36, 0.36, 10.8), (-2.7, 0.2, 4.0), (140, 144, 138), "Block", "Metal")
            add_local("BoomR", (0.36, 0.36, 10.8), (2.7, 0.2, 4.0), (140, 144, 138), "Block", "Metal")
            add_local("FinL", (0.12, 2.6, 1.7), (-2.7, 1.55, 8.8), (150, 154, 148), "Block", "Metal")
            add_local("FinR", (0.12, 2.6, 1.7), (2.7, 1.55, 8.8), (150, 154, 148), "Block", "Metal")
            add_local("TailWing", (5.8, 0.12, 1.5), (0, 2.6, 8.8), (150, 154, 148))
            add_local("Nacelle", (1.4, 1.4, 2.1), (0, 0.04, length * 0.2), spec["dark"], "Cylinder", "Metal", cf_angles(0, math.radians(90), 0))
            add_local("Prop", (4.2, 0.08, 0.16), (0, 0.04, length * 0.2 + 1.3), (22, 22, 22), "Block", "Metal")
            add_local("PropB", (0.16, 0.08, 4.2), (0, 0.04, length * 0.2 + 1.3), (22, 22, 22), "Block", "Metal")
            add_local("GearL", (0.12, 1.5, 0.12), (-1.15, -radius - 0.65, 0.3), spec["dark"], "Block", "Metal")
            add_local("GearR", (0.12, 1.5, 0.12), (1.15, -radius - 0.65, 0.3), spec["dark"], "Block", "Metal")
            add_local("GearNose", (0.12, 1.55, 0.12), (0, -radius - 0.68, -4.1), spec["dark"], "Block", "Metal")
            add_local("WheelL", (0.38, 0.82, 0.82), (-1.15, -radius - 1.5, 0.3), (20, 20, 20), "Cylinder", "Rubber")
            add_local("WheelR", (0.38, 0.82, 0.82), (1.15, -radius - 1.5, 0.3), (20, 20, 20), "Cylinder", "Rubber")
            add_local("WheelN", (0.32, 0.7, 0.7), (0, -radius - 1.56, -4.1), (20, 20, 20), "Cylinder", "Rubber")
        else:
            # Bayraktar TB2 reference: length 6.5 m, span 12 m, twin booms, inverted V tail, ventral camera.
            length, radius, span = 21.3, 1.08, 39.4
            add_local("Body", (15.6, radius * 2, radius * 2), (0, 0, -1.3), (92, 98, 86), "Cylinder", "SmoothPlastic", cf_angles(0, math.radians(90), 0))
            add_local("Nose", (1.9, 1.7, 2.4), (0, -0.05, -length / 2 + 0.5), (86, 92, 80), "Ball")
            add_local("Camera", (1.15, 1.15, 1.15), (0, -radius - 0.52, -length * 0.26), (18, 20, 22), "Ball", "Glass")
            add_local("Wing", (span, 0.22, 3.2), (0, radius + 0.2, -0.4), (78, 84, 74))
            add_local("BoomL", (0.36, 0.36, 11.2), (-2.35, 0.24, 4.4), (84, 90, 78), "Block", "Metal")
            add_local("BoomR", (0.36, 0.36, 11.2), (2.35, 0.24, 4.4), (84, 90, 78), "Block", "Metal")
            add_local("VtailL", (0.14, 5.2, 2.0), (-2.35, 2.35, 9.6), (88, 94, 82), "Block", "Metal", cf_angles(0, 0, math.radians(-52)))
            add_local("VtailR", (0.14, 5.2, 2.0), (2.35, 2.35, 9.6), (88, 94, 82), "Block", "Metal", cf_angles(0, 0, math.radians(52)))
            add_local("VtailJoin", (0.7, 0.22, 1.6), (0, 3.85, 9.6), (88, 94, 82), "Block", "Metal")
            add_local("Nacelle", (1.3, 1.3, 2.2), (0, 0.06, length * 0.18), spec["dark"], "Cylinder", "Metal", cf_angles(0, math.radians(90), 0))
            add_local("Prop", (4.0, 0.08, 0.16), (0, 0.06, length * 0.18 + 1.3), (20, 20, 20), "Block", "Metal")
            add_local("PropB", (0.16, 0.08, 4.0), (0, 0.06, length * 0.18 + 1.3), (20, 20, 20), "Block", "Metal")
            add_local("PylonL", (0.2, 0.6, 0.95), (-6.4, -0.38, -0.3), spec["dark"], "Block", "Metal")
            add_local("PylonR", (0.2, 0.6, 0.95), (6.4, -0.38, -0.3), spec["dark"], "Block", "Metal")
            add_local("GearL", (0.14, 1.45, 0.14), (-1.15, -radius - 0.58, 0.15), spec["dark"], "Block", "Metal")
            add_local("GearR", (0.14, 1.45, 0.14), (1.15, -radius - 0.58, 0.15), spec["dark"], "Block", "Metal")
            add_local("GearNose", (0.14, 1.52, 0.14), (0, -radius - 0.62, -4.4), spec["dark"], "Block", "Metal")
            add_local("WheelL", (0.4, 0.84, 0.84), (-1.15, -radius - 1.38, 0.15), (18, 18, 18), "Cylinder", "Rubber")
            add_local("WheelR", (0.4, 0.84, 0.84), (1.15, -radius - 1.38, 0.15), (18, 18, 18), "Cylinder", "Rubber")
            add_local("WheelN", (0.34, 0.72, 0.72), (0, -radius - 1.44, -4.4), (18, 18, 18), "Cylinder", "Rubber")
        return parts

    def local_bottom(size, local: CF, shape):
        sx, sy, sz = size
        r = local.r
        if shape == "Ball":
            extent = max(sx, sy, sz) / 2
        elif shape == "Cylinder":
            axis_y = r[3]
            radius = sy / 2
            extent = abs(axis_y) * (sx / 2) + radius * math.sqrt(max(0.0, 1.0 - axis_y * axis_y))
        else:
            extent = abs(r[3]) * sx / 2 + abs(r[4]) * sy / 2 + abs(r[5]) * sz / 2
        return local.y - extent

    def uav_model(name, drone_id, origin):
        layout = uav_layout(drone_id)
        child_xml = []
        ids = []
        body_id = None
        for pname, size, local, color, shape, material in layout:
            placed = cf_mul(origin, local)
            xml, rid = b.part(pname, size, placed, color, material=material, collide=False, shape=shape)
            child_xml.append(xml)
            ids.append(rid)
            if pname == "Body":
                body_id = rid
        welds = "".join(b.weld(body_id, rid) for rid in ids if rid != body_id)
        items.append(
            f'<Item class="Model" referent="{b.ref()}"><Properties>'
            f'<string name="Name">{name}</string>'
            f'<Ref name="PrimaryPart">{body_id}</Ref>'
            f"</Properties>{''.join(child_xml)}{welds}</Item>"
        )

    stand_h = 1.2
    stand_top = ground_top + stand_h
    for drone_id, ox, stand_size in (
        ("sokol", 150, (12, stand_h, 9)),
        ("korshun", 205, (30, stand_h, 20)),
        ("grif", 275, (42, stand_h, 24)),
    ):
        add(
            f"Stand_{drone_id}",
            stand_size,
            cf_new(I1[0] + ox, ground_top + stand_h / 2, I1[2] + 18),
            (50, 52, 48),
            material="Metal",
            label={"sokol": "Сокол", "korshun": "Коршун", "grif": "Гриф"}[drone_id],
        )
        lowest = min(local_bottom(size, local, shape) for _, size, local, _, shape, _ in uav_layout(drone_id))
        uav_model(
            f"Display_{drone_id}",
            drone_id,
            cf_new(I1[0] + ox, stand_top - lowest, I1[2] + 18),
        )

    # Ford Raptor reference, 1 stud = 1 ft: length 19.4, width 7.3, height 6.7, wheelbase 12.1, tire 35 in.
    wheel_d = 2.92
    wheel_w = 1.15
    truck_pos = (I1[0] + 52, pave_top + wheel_d / 2 + 1.05, I1[2] + 18)
    tcf = cf_look(truck_pos, vadd(truck_pos, (80, 0, 0)))
    paint, dark, steel = (38, 40, 42), (18, 18, 18), (128, 132, 104)
    body_xml, body_id = b.part("Body", (7.3, 1.25, 19.4), tcf, paint, material="Metal", anchored=False)
    body_xml = body_xml[: body_xml.rfind("</Item>")] + b.label("Пусковой пикап", 7) + b.prompt("Запуск", "Пикап") + "</Item>"
    rail_cf = cf_mul(cf_offset(tcf, 0, 2.35, 3.6), cf_angles(math.radians(-14), 0, 0))
    truck_parts = [
        ("Hood", (6.7, 0.85, 5.4), cf_offset(tcf, 0, 1.15, -5.5), paint, "Metal", "Block", "Part"),
        ("HoodNose", (6.3, 0.55, 1.2), cf_offset(tcf, 0, 0.85, -8.3), paint, "Metal", "Block", "Part"),
        ("Grille", (5.2, 1.05, 0.18), cf_offset(tcf, 0, 0.95, -9.15), dark, "Metal", "Block", "Part"),
        ("Cabin", (6.8, 2.95, 6.4), cf_offset(tcf, 0, 2.48, -1.3), paint, "Metal", "Block", "Part"),
        ("Roof", (7.0, 0.22, 6.6), cf_offset(tcf, 0, 4.05, -1.3), dark, "Metal", "Block", "Part"),
        ("Windshield", (6.2, 1.55, 0.12), cf_offset(tcf, 0, 2.7, -4.4), (120, 150, 168), "Glass", "Block", "Part"),
        ("WindowL", (0.1, 1.15, 2.2), cf_offset(tcf, -3.42, 2.65, -1.1), (120, 150, 168), "Glass", "Block", "Part"),
        ("WindowR", (0.1, 1.15, 2.2), cf_offset(tcf, 3.42, 2.65, -1.1), (120, 150, 168), "Glass", "Block", "Part"),
        ("Bumper", (7.22, 0.55, 0.7), cf_offset(tcf, 0, -0.05, -9.45), dark, "Metal", "Block", "Part"),
        ("Bed", (6.6, 0.24, 5.6), cf_offset(tcf, 0, 0.95, 5.5), dark, "DiamondPlate", "Block", "Part"),
        ("BedWallL", (0.22, 1.15, 5.6), cf_offset(tcf, -3.35, 1.55, 5.5), paint, "Metal", "Block", "Part"),
        ("BedWallR", (0.22, 1.15, 5.6), cf_offset(tcf, 3.35, 1.55, 5.5), paint, "Metal", "Block", "Part"),
        ("Tailgate", (6.5, 1.05, 0.2), cf_offset(tcf, 0, 1.5, 8.25), paint, "Metal", "Block", "Part"),
        ("FenderFL", (0.7, 0.7, 2.6), cf_offset(tcf, -3.35, 0.85, -6.05), paint, "Metal", "Block", "Part"),
        ("FenderFR", (0.7, 0.7, 2.6), cf_offset(tcf, 3.35, 0.85, -6.05), paint, "Metal", "Block", "Part"),
        ("FenderRL", (0.7, 0.7, 2.6), cf_offset(tcf, -3.35, 0.85, 6.05), paint, "Metal", "Block", "Part"),
        ("FenderRR", (0.7, 0.7, 2.6), cf_offset(tcf, 3.35, 0.85, 6.05), paint, "Metal", "Block", "Part"),
        ("LaunchRail", (1.15, 0.22, 21.0), rail_cf, steel, "Metal", "Block", "Part"),
        ("RailLeft", (0.16, 0.38, 21.0), cf_offset(rail_cf, -0.58, 0.22, 0), (164, 168, 128), "Metal", "Block", "Part"),
        ("RailRight", (0.16, 0.38, 21.0), cf_offset(rail_cf, 0.58, 0.22, 0), (164, 168, 128), "Metal", "Block", "Part"),
        ("RailBrace", (0.28, 1.7, 0.28), cf_offset(tcf, 0, 1.7, 7.6), dark, "Metal", "Block", "Part"),
        ("Winch", (1.2, 0.85, 1.2), cf_offset(tcf, 0, 1.55, 1.5), (50, 52, 46), "Metal", "Block", "Part"),
        ("DriveSeat", (2.0, 0.8, 2.0), cf_offset(tcf, -1.4, 1.85, -1.3), (32, 32, 32), "SmoothPlastic", "Block", "VehicleSeat"),
        ("UavCradle", (1.1, 0.18, 1.1), cf_offset(rail_cf, 0, 0.55, 1.4), (0, 0, 0), "SmoothPlastic", "Block", "Part"),
        ("HeadlightL", (0.7, 0.38, 0.16), cf_offset(tcf, -2.4, 1.0, -9.2), (240, 234, 196), "Glass", "Block", "Part"),
        ("HeadlightR", (0.7, 0.38, 0.16), cf_offset(tcf, 2.4, 1.0, -9.2), (240, 234, 196), "Glass", "Block", "Part"),
        ("MirrorL", (0.7, 0.4, 0.16), cf_offset(tcf, -3.9, 2.7, -3.3), dark, "Metal", "Block", "Part"),
        ("MirrorR", (0.7, 0.4, 0.16), cf_offset(tcf, 3.9, 2.7, -3.3), dark, "Metal", "Block", "Part"),
        ("StepL", (0.42, 0.16, 2.2), cf_offset(tcf, -3.48, 0.05, -1.2), dark, "Metal", "Block", "Part"),
        ("StepR", (0.42, 0.16, 2.2), cf_offset(tcf, 3.48, 0.05, -1.2), dark, "Metal", "Block", "Part"),
    ]
    wheel_y = pave_top + wheel_d / 2 - truck_pos[1]
    for i, offset in enumerate(((-3.15, wheel_y, -6.05), (3.15, wheel_y, -6.05), (-3.15, wheel_y, 6.05), (3.15, wheel_y, 6.05)), start=1):
        truck_parts.append((f"Wheel{i}", (wheel_w, wheel_d, wheel_d), cf_offset(tcf, *offset), (16, 16, 16), "Rubber", "Cylinder", "Part"))
        hub_x = offset[0] + (0.42 if offset[0] > 0 else -0.42)
        truck_parts.append((f"Hub{i}", (0.22, 1.35, 1.35), cf_offset(tcf, hub_x, offset[1], offset[2]), (86, 88, 80), "Metal", "Cylinder", "Part"))
    child = [body_xml]
    ids = [body_id]
    weld_ids = []
    cradle_id = None
    for name, size, cf, col, mat, shape, cls in truck_parts:
        glass = name in ("Windshield", "WindowL", "WindowR")
        transp = 1.0 if name == "UavCradle" else (0.35 if glass else 0.0)
        collide = name != "UavCradle" and not glass
        xml, rid = b.part(name, size, cf, col, material=mat, shape=shape, class_name=cls, transparency=transp, collide=collide, anchored=False)
        child.append(xml)
        ids.append(rid)
        if not name.startswith("Wheel"):
            weld_ids.append(rid)
        if name == "UavCradle":
            cradle_id = rid
    welds = "".join(b.weld(body_id, rid) for rid in weld_ids)
    items.append(
        f'<Item class="Model" referent="{b.ref()}"><Properties>'
        f'<string name="Name">LaunchPickup</string>'
        f'<Ref name="PrimaryPart">{body_id}</Ref>'
        f"</Properties>{''.join(child)}{welds}</Item>"
    )
    # Island 2: base, city, warehouses, refinery, and real bridges.
    road_h = 1.1
    road_y = ground_top - 0.08 + road_h / 2
    add("MainRoad", (22, road_h, 620), cf_new(I2[0], road_y, I2[2]), (48, 48, 50), material="Asphalt")
    add("CrossRoad", (620, road_h, 20), cf_new(I2[0], road_y, I2[2] + 20), (48, 48, 50), material="Asphalt")
    add("BaseRoad", (18, road_h, 180), cf_new(I2[0] - 250, road_y, I2[2] - 150), (48, 48, 50), material="Asphalt")

    add("DefenderBase", (120, 0.08, 90), cf_new(I2[0] - 300, ground_top - 0.04, I2[2] - 280), (72, 78, 64), material="Concrete", label="База защитников")
    building("BaseHQ", island(I2, -300, 0, -300), (36, 14, 24), (86, 92, 78), (58, 62, 52), "Штаб")
    building("Barracks", island(I2, -250, 0, -300), (28, 10, 16), (96, 100, 84), (62, 66, 54))

    for name, pos, col in (
        ("House1", island(I2, -180, 0, 160), (176, 154, 122)),
        ("House2", island(I2, -140, 0, 190), (168, 148, 118)),
        ("House3", island(I2, -100, 0, 155), (160, 140, 112)),
        ("House4", island(I2, -200, 0, 210), (150, 132, 108)),
        ("House5", island(I2, -60, 0, 200), (172, 150, 120)),
        ("House6", island(I2, -160, 0, 250), (166, 146, 116)),
        ("House7", island(I2, -90, 0, 250), (158, 138, 110)),
    ):
        building(name, pos, (22, 12, 16), col, (96, 52, 42))
    building("TownHall", island(I2, -130, 0, 210), (34, 16, 24), (168, 160, 148), (80, 70, 62), "Город")

    building("warehouse_a", island(I2, 230, 0, -210), (96, 24, 58), (150, 92, 54), (92, 64, 42), "Склад А")
    building("warehouse_b", island(I2, 230, 0, -130), (90, 22, 52), (140, 86, 50), (88, 60, 40), "Склад Б")
    building("fuel", island(I2, 250, 0, 210), (48, 16, 36), (78, 82, 76), (58, 60, 56), "НПЗ")
    for i, (tx, tz, th) in enumerate(((200, 180, 22), (290, 175, 26), (210, 250, 20), (300, 250, 24)), start=1):
        add(
            f"Tank{i}",
            (th, 16, 16),
            cf_mul(cf_new(I2[0] + tx, ground_top + th / 2, I2[2] + tz), cf_angles(0, 0, math.radians(90))),
            (168, 170, 164),
            material="Metal",
            shape="Cylinder",
        )
        add(f"TankCap{i}", (17, 1.2, 17), cf_new(I2[0] + tx, ground_top + th + 0.6, I2[2] + tz), (120, 122, 116), material="Metal")
    add("Column", (6, 34, 6), cf_new(I2[0] + 250, ground_top + 17, I2[2] + 250), (140, 142, 136), material="Metal")
    add("Pipe", (70, 1.4, 1.4), cf_new(I2[0] + 250, ground_top + 8, I2[2] + 210), (90, 92, 86), material="Metal")

    building("radar", island(I2, -40, 0, -40), (14, 8, 14), (180, 184, 188), (90, 94, 98), "Радар")
    add("RadarDish", (10, 10, 1.2), cf_new(I2[0] - 40, ground_top + 14, I2[2] - 40), (200, 202, 206), material="Metal")
    building("power", island(I2, 40, 0, 80), (36, 12, 24), (96, 100, 70), (64, 66, 52), "Подстанция")
    add("TransformerA", (7, 9, 7), cf_new(I2[0] + 20, ground_top + 4.5, I2[2] + 110), (80, 84, 70), material="Metal")
    add("TransformerB", (7, 9, 7), cf_new(I2[0] + 60, ground_top + 4.5, I2[2] + 110), (80, 84, 70), material="Metal")

    add("Canal", (820, 6, 42), cf_new(I2[0], 8.2, I2[2] + 320), (36, 92, 140), material="Glass", transparency=0.28, collide=False)

    def bridge_span(prefix, cx, cz, deck_name):
        deck_y = ground_top + 3.2
        add(deck_name, (22, 1.4, 70), cf_new(cx, deck_y, cz), (118, 118, 120), material="Concrete", label="Мост" if deck_name == "bridge" else "Мост 2")
        add(prefix + "RailL", (0.6, 2.2, 70), cf_new(cx - 10.4, deck_y + 1.6, cz), (86, 86, 88), material="Metal")
        add(prefix + "RailR", (0.6, 2.2, 70), cf_new(cx + 10.4, deck_y + 1.6, cz), (86, 86, 88), material="Metal")
        for i, zoff in enumerate((-24, 0, 24), start=1):
            add(f"{prefix}Pier{i}", (3.2, 6.4, 3.2), cf_new(cx, ground_top + 3.2, cz + zoff), (96, 96, 98), material="Concrete")

    bridge_span("Bridge", I2[0] - 40, I2[2] + 320, "bridge")
    bridge_span("BridgeB", I2[0] + 180, I2[2] + 320, "Bridge2")
    add("Pier", (90, 2.4, 28), cf_new(I2[0] + 340, ground_top + 1.2, I2[2] + 40), (120, 96, 64), material="WoodPlanks")

    add("AttackerSpawn", (16, 1, 16), cf_new(I1[0] + 80, ground_top + 0.5, I1[2] + 120), (150, 60, 60), transparency=0.25, label="Старт нападающих")
    add("DefenderSpawn", (16, 1, 16), cf_new(I2[0] - 300, ground_top + 0.5, I2[2] - 250), (60, 90, 150), transparency=1, collide=False)
    add("Lobby", (22, 1, 22), cf_new(I1[0] + 80, ground_top + 0.5, I1[2] + 175), (70, 78, 62), transparency=0.2, label="Смотровая площадка")

    spawn_xml, _ = b.part(
        "IslandSpawn",
        (14, 1, 14),
        cf_new(I1[0] + 80, ground_top + 0.5, I1[2] + 175),
        (70, 78, 62),
        transparency=1,
        collide=False,
        class_name="SpawnLocation",
    )
    spawn_xml = spawn_xml.replace(
        "</Properties>",
        '<bool name="Neutral">false</bool><bool name="AllowTeamChangeOnTouch">false</bool></Properties>',
        1,
    )
    items.append(spawn_xml)

    def pickup(name, pos):
        cf = cf_new(*pos)
        body_xml, body_id = b.part("Body", (7.3, 1.25, 19.4), cf, (48, 58, 78), material="Metal", anchored=False)
        body_xml = body_xml[: body_xml.rfind("</Item>")] + b.label("Пикап с пулемётом", 6) + "</Item>"
        child = [body_xml]
        ids = [body_id]
        extras = [
            ("Cabin", (6.8, 2.7, 6.4), cf_offset(cf, 0, 2.2, -1.3), "Part", "Block"),
            ("Roof", (7.0, 0.22, 6.6), cf_offset(cf, 0, 3.65, -1.3), "Part", "Block"),
            ("Hood", (6.7, 0.85, 5.4), cf_offset(cf, 0, 1.05, -5.5), "Part", "Block"),
            ("Bumper", (7.22, 0.55, 0.7), cf_offset(cf, 0, -0.05, -9.45), "Part", "Block"),
            ("Bed", (6.6, 0.24, 5.6), cf_offset(cf, 0, 0.95, 5.5), "Part", "Block"),
            ("FenderFL", (0.7, 0.7, 2.6), cf_offset(cf, -3.35, 0.85, -6.05), "Part", "Block"),
            ("FenderFR", (0.7, 0.7, 2.6), cf_offset(cf, 3.35, 0.85, -6.05), "Part", "Block"),
            ("FenderRL", (0.7, 0.7, 2.6), cf_offset(cf, -3.35, 0.85, 6.05), "Part", "Block"),
            ("FenderRR", (0.7, 0.7, 2.6), cf_offset(cf, 3.35, 0.85, 6.05), "Part", "Block"),
            ("DriveSeat", (2, 0.8, 2), cf_offset(cf, -1.4, 1.7, -1.3), "VehicleSeat", "Block"),
            ("GunSeat", (2, 0.8, 2), cf_offset(cf, 0, 1.7, 4.6), "Seat", "Block"),
            ("Turret", (1.1, 1.1, 4.6), cf_offset(cf, 0, 2.8, 4.4), "Part", "Block"),
        ]
        for pname, size, pcf, cls, shape in extras:
            xml, rid = b.part(pname, size, pcf, (58, 72, 92) if pname != "Turret" else (40, 42, 40), material="Metal", anchored=False, class_name=cls, shape=shape)
            child.append(xml)
            ids.append(rid)
        weld_ids = list(ids[1:])
        wheel_y = ground_top + 1.46 - pos[1]
        for i, offset in enumerate(((-3.15, wheel_y, -6.05), (3.15, wheel_y, -6.05), (-3.15, wheel_y, 6.05), (3.15, wheel_y, 6.05)), start=1):
            xml, rid = b.part(f"Wheel{i}", (1.15, 2.92, 2.92), cf_offset(cf, *offset), (24, 24, 24), material="Rubber", anchored=False, shape="Cylinder")
            child.append(xml)
            ids.append(rid)
        welds = "".join(b.weld(body_id, rid) for rid in weld_ids)
        items.append(
            f'<Item class="Model" referent="{b.ref()}"><Properties>'
            f'<string name="Name">{name}</string>'
            f'<Ref name="PrimaryPart">{body_id}</Ref>'
            f"</Properties>{''.join(child)}{welds}</Item>"
        )

    pickup("PickupMG1", (I2[0] - 330, ground_top + 1.46 + 1.05, I2[2] - 250))
    pickup("PickupMG2", (I2[0] - 270, ground_top + 1.46 + 1.05, I2[2] - 250))
    for i, offset in enumerate(((-340, -300), (-300, -320), (-260, -300)), start=1):
        add(f"ManpadsCrate{i}", (4, 2, 3), cf_new(I2[0] + offset[0], ground_top + 1.0, I2[2] + offset[1]), (62, 78, 52), material="Wood", label="ПЗРК", prompt=("Взять", "ПЗРК"))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    xml = (
        '<roblox version="4">'
        f'<Item class="Folder" referent="{b.ref()}"><Properties><string name="Name">Map</string></Properties>'
        + "".join(items)
        + "</Item></roblox>"
    )
    OUT.write_text(xml, encoding="utf-8")
    print(f"wrote {OUT} parts_refs={b.n} bytes={OUT.stat().st_size}")


if __name__ == "__main__":
    main()
