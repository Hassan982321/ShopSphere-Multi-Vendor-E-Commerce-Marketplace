"""Builds packages/shopsphere_core/assets/pk_locations.json from tools/pk_locations_source.txt."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "pk_locations_source.txt")
OUT = os.path.join(ROOT, "packages", "shopsphere_core", "assets", "pk_locations.json")


def main():
    provinces = []
    current = None
    for raw in open(SRC, encoding="utf-8"):
        line = raw.strip()
        if not line or (line.startswith("#") and not line.startswith("## ")):
            continue
        if line.startswith("## "):
            current = {"name": line[3:].strip(), "districts": []}
            provinces.append(current)
            continue
        district, rest = line.split(":", 1)
        parts = [p.strip() for p in rest.split("|")]
        tehsils = [t.strip() for t in parts[0].split(",") if t.strip()]
        cities = list(tehsils)
        for extra in parts[1:]:
            if extra.startswith("="):
                cities = [c.strip() for c in extra[1:].split(",") if c.strip()]
            else:
                cities += [c.strip() for c in extra.split(",") if c.strip()]
        # de-duplicate, keep order
        cities = list(dict.fromkeys(cities))
        current["districts"].append({"name": district.strip(), "cities": cities, "tehsils": tehsils})
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    json.dump({"provinces": provinces}, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    d = sum(len(p["districts"]) for p in provinces)
    t = sum(len(x["tehsils"]) for p in provinces for x in p["districts"])
    c = len({(x["name"], ci) for p in provinces for x in p["districts"] for ci in x["cities"]})
    print(f"{len(provinces)} provinces/territories, {d} districts, {t} tehsils, {c} city entries -> {OUT}")


if __name__ == "__main__":
    main()
