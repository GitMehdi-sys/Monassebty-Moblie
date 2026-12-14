"""Regenerate catalog city keys and Flutter labels from the HCP 2024 workbook."""

import json
import re
import sys
import unicodedata as ud
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter
from pathlib import Path

z = zipfile.ZipFile(sys.argv[1])


def read(p):
    return ET.fromstring(
        re.sub(' xmlns="[^"]+"', "", z.read("xl/" + p + ".xml").decode())
    )


strings = ["".join(e.itertext()) for e in read("sharedStrings")]
rows = []
for r in read("worksheets/sheet1").findall("sheetData/row"):
    row = {}
    for c in r.findall("c"):
        v = c.findtext("v")
        if v:
            row[re.sub("[0-9]", "", c.attrib["r"])] = (
                strings[int(v)].strip() if c.get("t") == "s" else v
            )
    rows.append(row)


def fold(x):
    return "".join(c for c in ud.normalize("NFD", x.lower()) if c.isalnum())


def clean(text):
    return " ".join(
        re.sub(
            "^(Commune|dont le centre urbain|Préfecture|Province) (de |d')|^(جماعة |تضم المركز الحضري |عمالة |إقليم )",
            "",
            text,
        )
        .replace("*", "")
        .split()
    )


places = {}
for row in rows:
    name = row.get("A", "")
    if name.startswith(("Préfecture", "Province")) and len(row.get("G", "")) < 6:
        province = clean(name)
        arabic = clean(row["F"])
    if not name.startswith(("Commune ", "dont le centre urbain")):
        continue
    fr = clean(name)
    ar = clean(row["F"])
    key = fold(fr), province
    if key not in places:
        places[key] = (fr, ar, arabic)
count = Counter(f for f, p in places)
# Run from backend/ with the HCP RGPH 2024 file from https://www.hcp.ma/file/242341/

catalog = Path("data/catalog.json")
data = json.loads(catalog.read_text())
priorities = [
    "Laayoune",
    "Casablanca",
    "Rabat",
    "Marrakech",
    "Tangier",
    "Fes",
    "Agadir",
    "Dakhla",
    "Meknes",
    "Tetouan",
    "Oujda",
    "Essaouira",
    "El Jadida",
    "Chefchaouen",
    "Al Hoceima",
    "Safi",
    "Ifrane",
    "Ouarzazate",
    "Taroudant",
    "Zagora",
    "Tinghir",
    "Errachidia",
    "Midelt",
    "Azilal",
    "Saïdia",
    "Kenitra",
    "Salé",
    "Mohammedia",
    "Nador",
    "Beni Mellal",
    "Settat",
    "Khouribga",
    "Taza",
    "Larache",
]
aliases = {fold(c): c for c in priorities}
aliases["tanger"] = "Tangier"
aliases.update(mohammadia="Mohammedia", taroudannt="Taroudant")
translations = {}
for (f, province), (fr, ar, arabic) in places.items():
    key = aliases.get(f, fr)
    if count[f] > 1:
        key += " (" + province + ")"
        fr += " (" + province + ")"
        ar += " (" + arabic + ")"
    assert key not in translations and len(key) <= 80
    translations[key] = [fr, ar]
assert not set(priorities) - translations.keys(), set(priorities) - translations.keys()
data["city"] = "Laayoune"
data["cities"] = priorities + sorted(translations.keys() - set(priorities), key=fold)
catalog.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
with open("../Monassebty-flutter/lib/city_names.dart", "w") as out:
    print(
        "// Generated from HCP RGPH 2024 by backend/scripts/cities.py.\n// https://www.hcp.ma/file/242341/\nconst cityNames = <String,(String,String)>{",
        file=out,
    )
    for key in data["cities"]:
        fr, ar = translations[key]
        print(f"  {key!r}: ({fr!r}, {ar!r}),", file=out)
    print("};", file=out)
print(len(translations), "places")
