#!/usr/bin/env python3
"""Sinh data Võ Học + biến thể hiệu ứng + Tâm Pháp từ tools/content/martial_content.py.

    python3 tools/content/build_martial_arts.py
Sau đó render icon cho chiêu mới:
    godot --path . --resolution 512x512 --script res://tools/render_skill_icons.gd -- _martial_
"""
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
from martial_content import SCHOOLS, INNER_ARTS  # noqa: E402

VARIANTS = os.path.join(ROOT, "data/skills/fx_variants.json")
CATALOG = os.path.join(ROOT, "assets/skill_fx/catalog.json")
SKILL_DB = os.path.join(ROOT, "prototype/rpg/skill_db.gd")
ICON = "res://assets/icons/skills/%s.png"

# Icon cho kỹ năng gốc: mượn biến thể/asset có hình gần nhất.
LEGACY_ICON = {
    "jump_slash": "sword_dawn_arc", "whirlwind": "slash_whirl", "sky_dance": "shadow_thousand_cuts",
    "shadow_step": "aura_shadow", "eagle_eye": "ranger_hawk_mark",
    "shield_bash": "shield_bash_quake", "armor_break": "slash_cross", "guard_wall": "shield_bulwark",
    "aether_oath": "knight_oath_aura", "aether_citadel": "shield_dome",
    "fire_bolt": "fire_phoenix_bolt", "frost_ring": "frost_lotus", "aether_beam": "aether_prism_beam",
    "mana_shield": "water_mirror_shield", "lighthouse_fall": "fire_meteor_rain",
    "charged_shot": "bow_pierce_comet", "multi_shot": "bow_scatter_fan", "wind_step": "ranger_wind_step",
    "root_trap": "ranger_root_trap", "starfall_barrage": "bow_rain_storm",
    "heavy_chop": "axe_cleave_storm", "leap_slam": "leap_meteor_slam", "iron_skin": "iron_skin_guard",
    "rage": "berserk_blood_rage", "earthshatter": "axe_earth_split",
}

KIND_BY_SLOT = {3: "passive", 6: "passive", 9: "passive", 10: "ultimate", 13: "ultimate", 11: "variant", 12: "variant"}
POWER = {1: 1.0, 2: 1.1, 4: 1.3, 5: 1.35, 6: 1.4, 7: 1.6, 8: 1.6, 10: 2.6, 11: 1.5, 12: 1.7, 13: 3.4}
COOLDOWN = {1: 4.0, 2: 7.0, 4: 6.0, 5: 9.0, 6: 8.0, 7: 8.0, 8: 12.0, 10: 28.0, 11: 4.0, 12: 6.0, 13: 45.0}
ANIM = {"dash": "dash", "projectile": "cast", "summon": "cast", "field": "cast", "buff": "cast", "trap": "cast"}

LAYER_RE = re.compile(r"(\*[\d.]+|@[\d.]+|~-?[\d.]+|\^-?[\d.]+|>[\d.]+|%-?[\d.]+|u[\d.]+|#[0-9A-Fa-f]{6}|#[123]|&-?[\d.]+,-?[\d.]+,-?[\d.]+|![\d.]+)")


def parse_layers(dsl, colors):
    layers = []
    for part in dsl.split(" + "):
        part = part.strip()
        m = re.match(r"[a-z_]+:[a-z_0-9]+|[a-z_0-9]+", part)
        name = m.group(0)
        layer = {"fx": name}
        for tok in LAYER_RE.findall(part[len(name):]):
            k, v = tok[0], tok[1:]
            if k == "*":
                layer["scale"] = float(v)
            elif k == "@":
                layer["delay"] = float(v)
            elif k == "~":
                layer["yaw"] = float(v)
            elif k == "^":
                layer["tilt"] = float(v)
            elif k == ">":
                layer["travel"] = float(v)
            elif k == "%":
                layer["spin"] = float(v)
            elif k == "u":
                layer["rise"] = float(v)
            elif k == "#":
                layer["color"] = colors[int(v) - 1] if len(v) == 1 else "#" + v
            elif k == "&":
                layer["offset"] = [float(x) for x in v.split(",")]
            elif k == "!":
                layer["lifetime"] = float(v)
        rest = LAYER_RE.sub("", part[len(name):]).strip()
        if rest:
            raise ValueError("Không hiểu '%s' trong lớp '%s'" % (rest, part))
        layers.append(layer)
    return layers


def legacy_defs():
    text = open(SKILL_DB, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'"(\w+)": \{', text):
        body = text[m.end():text.find("}", m.end())]
        name = re.search(r'"name": "([^"]+)"', body)
        kind = re.search(r'"kind": "(\w+)"', body)
        if name and kind:
            out.setdefault(m.group(1), {"name": name.group(1), "kind": kind.group(1), "ultimate": '"ultimate": true' in body})
    return out


def requires_for(slot, ids):
    r = {
        4: [(1, 3)], 5: [(2, 5)], 6: [(1, 5), (2, 3)], 7: [(4, 5)], 8: [(5, 5), (3, 3)],
        9: [(7, 6), ("realm", 30)], 10: [(7, 8), (8, 8), ("realm", 40)], 11: [(1, 10)],
        12: [(4, 10), ("realm", 50)], 13: [(10, 8), (7, 8), ("realm", 70)],
    }.get(slot, [])
    out = []
    for a, b in r:
        out.append({"realm": b} if a == "realm" else {"skill": ids[a], "level": b})
    return out


def stats_for(slot):
    levels = {}
    for lv in range(1, 11):
        levels[str(lv)] = {
            "power": round(POWER.get(slot, 1.2) * (1.0 + 0.1 * (lv - 1)), 3),
            "cooldown": round(COOLDOWN.get(slot, 6.0) * (1.0 - 0.03 * (lv - 1)), 2),
            "mana": int(8 + slot * 2 + lv),
        }
    return levels


def main():
    legacy = legacy_defs()
    catalog = json.load(open(CATALOG, encoding="utf-8"))["assets"]
    vdata = json.load(open(VARIANTS, encoding="utf-8"))
    variants = {k: v for k, v in vdata["variants"].items() if v.get("gen") != "martial"}
    signatures = {}
    for vid, v in variants.items():
        signatures[",".join("%s@%s%s" % (l["fx"], l.get("color", ""), l.get("scale", 1)) for l in v["layers"])] = vid
    totals = {"schools": 0, "nodes": 0, "actives": 0, "new_variants": 0}
    for cls, schools in SCHOOLS.items():
        path = os.path.join(ROOT, "data/skills/martial_arts/%s.json" % cls)
        old = json.load(open(path, encoding="utf-8"))
        old_by_id = {s["id"]: s for s in old.get("martial_arts", [])}
        out_schools = []
        for si, school in enumerate(schools, start=1):
            school_id = "%s_martial_%d" % (cls, si)
            nodes_src = school["nodes"]
            assert len(nodes_src) == 13, "%s cần 13 ô, có %d" % (school_id, len(nodes_src))
            ids = {}
            for slot, n in enumerate(nodes_src, start=1):
                ids[slot] = n[1] if n[0] == "legacy" else "%s_%02d" % (school_id, slot)
            nodes = []
            for slot, n in enumerate(nodes_src, start=1):
                nid = ids[slot]
                if n[0] == "legacy":
                    d = legacy[nid]
                    kind = "ultimate" if d["ultimate"] else d["kind"]
                    node = {"id": nid, "name_vi": d["name"], "kind": kind, "legacy": True,
                            "description": "Kỹ năng gốc của lớp, nâng cấp trong tab Kỹ năng.",
                            "requires": [], "vfx_recipe": "legacy:" + nid, "icon": ICON % LEGACY_ICON[nid],
                            "anim": "attack" if kind != "passive" else "idle"}
                    if kind != "passive":
                        node["stats_by_level"] = stats_for(slot)
                elif n[1] == "passive":
                    name, _, desc, bonus, icon_src = n
                    node = {"id": nid, "name_vi": name, "kind": "passive", "description": desc,
                            "requires": requires_for(slot, ids), "bonus_per_level": bonus,
                            "vfx_recipe": "passive:" + nid, "icon": ICON % icon_src, "anim": "idle", "mechanic": "passive"}
                    assert icon_src in catalog or icon_src in variants, icon_src
                else:
                    name, mechanic, desc, dsl = n
                    kind = KIND_BY_SLOT.get(slot, "active")
                    if mechanic == "variant":
                        kind = "variant"
                    if mechanic == "ultimate":
                        kind = "ultimate"
                    layers = parse_layers(dsl, school["colors"])
                    for l in layers:
                        src = l["fx"]
                        assert src.startswith(("binbun:", "spirit:")) or src in catalog, "%s: thiếu asset %s" % (nid, src)
                    sig = ",".join("%s@%s%s" % (l["fx"], l.get("color", ""), l.get("scale", 1)) for l in layers)
                    assert sig not in signatures, "%s trùng công thức với %s" % (nid, signatures.get(sig))
                    signatures[sig] = nid
                    variants[nid] = {"name": name, "element": school["element"], "gen": "martial",
                                     "school": school_id, "layers": layers}
                    totals["new_variants"] += 1
                    node = {"id": nid, "name_vi": name, "kind": kind, "description": desc,
                            "requires": requires_for(slot, ids), "stats_by_level": stats_for(slot),
                            "vfx_recipe": nid, "icon": ICON % nid, "anim": ANIM.get(mechanic, "attack"),
                            "mechanic": mechanic, "element": school["element"]}
                    if kind == "variant":
                        node["variant_of"] = ids[1] if slot == 11 else ids[4]
                node["slot"] = slot
                nodes.append(node)
                totals["nodes"] += 1
                if node["kind"] != "passive":
                    totals["actives"] += 1
            prev = old_by_id.get(school_id, {})
            out_schools.append({
                "id": school_id, "name_vi": school["name"], "element": school["element"], "weapon": school["weapon"],
                "colors": school["colors"], "description": school["desc"], "mastery_max": 30,
                "switch_attack": prev.get("switch_attack", "%s_switch_%d" % (cls, si)), "nodes": nodes,
            })
            totals["schools"] += 1
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"class": cls, "martial_arts": out_schools}, f, ensure_ascii=False, indent=1)
            f.write("\n")
    vdata["variants"] = variants
    with open(VARIANTS, "w", encoding="utf-8") as f:
        json.dump(vdata, f, ensure_ascii=False, indent=1)
        f.write("\n")
    # Tâm Pháp: giữ hiệu ứng/cấu trúc, thay tên + mô tả + hệ + bậc.
    books_path = os.path.join(ROOT, "data/skills/inner_arts/books.json")
    books = json.load(open(books_path, encoding="utf-8"))
    for book, (name, system, tier, desc, source) in zip(books["books"], INNER_ARTS):
        book.update({"name_vi": name, "system": system, "tier": tier, "description": desc, "sources": source})
    with open(books_path, "w", encoding="utf-8") as f:
        json.dump(books, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("[martial_content] schools=%(schools)d nodes=%(nodes)d actives=%(actives)d new_variants=%(new_variants)d" % totals,
          "variants_total=%d" % len(variants))


if __name__ == "__main__":
    main()
