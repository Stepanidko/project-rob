import re

path = r"D:\project rob\src\map\Map.rbxmx"
text = open(path, encoding="utf-8").read()

names = [
    "Runway",
    "TaxiwayParallel",
    "TaxiExitNorth",
    "TaxiExitSouth",
    "TaxiToApron",
    "Apron",
    "Hangar",
    "HangarRoof",
    "HangarGateL",
    "HangarGateR",
    "HangarGateTop",
    "HangarDoor",
    "Bunker",
    "BunkerDoor",
    "Tower",
    "warehouse_a",
    "warehouse_b",
    "bridge",
    "Bridge2",
    "Canal",
    "Island1Ground",
    "Island2Ground",
]

for name in names:
    match = re.search(
        r'<string name="Name">' + re.escape(name) + r"</string>.*?"
        r'<Vector3 name="size"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z></Vector3>.*?'
        r'<CoordinateFrame name="CFrame"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',
        text,
    )
    if not match:
        print(name, "MISSING")
        continue
    print(
        f"{name}: {match.group(1)} x {match.group(2)} x {match.group(3)} "
        f"at ({match.group(4)}, {match.group(5)}, {match.group(6)})"
    )

pickup = re.search(
    r'<string name="Name">LaunchPickup</string>.*?'
    r'<string name="Name">Body</string>.*?'
    r'<Vector3 name="size"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',
    text,
)
print("LaunchPickup Body", pickup.groups() if pickup else "MISSING")

for drone in ("Display_sokol", "Display_korshun", "Display_grif"):
    wing = re.search(
        r'<string name="Name">' + drone + r"</string>.*?"
        r'<string name="Name">Wing</string>.*?'
        r'<Vector3 name="size"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',
        text,
    )
    body = re.search(
        r'<string name="Name">' + drone + r"</string>.*?"
        r'<string name="Name">Body</string>.*?'
        r'<Vector3 name="size"><X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',
        text,
    )
    print(drone, "body", body.groups() if body else "MISSING", "wing", wing.groups() if wing else "MISSING")
