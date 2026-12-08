#!/usr/bin/env python3
"""Audit skill VFX recipes across all class skills (martial_arts/*.json + skill_db.gd)."""
import glob
import json
import os
import re
import sys
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_catalog():
    with open(os.path.join(ROOT, "assets/skill_fx/catalog.json"), encoding="utf-8") as f:
        return set(json.load(f)["assets"].keys())


def load_binbun():
    with open(os.path.join(ROOT, "prototype/vfx/binbun_fx.gd"), encoding="utf-8") as f:
        text = f.read()
    m = re.search(r"const FX := \{(.*?)\n\}", text, re.S)
    keys = set(re.findall(r'"([^"]+)"\s*:', m.group(1)))
    return keys


def load_spirits():
    with open(os.path.join(ROOT, "prototype/vfx/skill_fx_kit.gd"), encoding="utf-8") as f:
        text = f.read()
    m = re.search(r"const SPIRITS := \{(.*?)\n\}", text, re.S)
    return set(re.findall(r'"([^"]+)"\s*:', m.group(1)))


def load_variants():
    with open(os.path.join(ROOT, "data/skills/fx_variants.json"), encoding="utf-8") as f:
        return json.load(f)["variants"]


def load_skills():
    skills = []
    # 1. Martial arts JSON
    for path in sorted(glob.glob(os.path.join(ROOT, "data/skills/martial_arts/*.json"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        cls = data.get("class", os.path.basename(path)[:-5])
        for school in data.get("martial_arts", []):
            school_elem = school.get("element", "")
            for node in school.get("nodes", []):
                recipe = node.get("vfx_recipe", "")
                if recipe.startswith("legacy:"):
                    continue
                kind = node.get("kind", "")
                is_active = kind in ("active", "ultimate", "variant")
                skills.append({
                    "source": os.path.basename(path),
                    "class": cls,
                    "id": node.get("id", ""),
                    "name": node.get("name_vi", ""),
                    "kind": kind,
                    "active": is_active,
                    "element": node.get("element", school_elem),
                    "mechanic": node.get("mechanic", ""),
                    "recipe": recipe,
                    "desc": node.get("description", ""),
                })
    # 2. skill_db.gd EXTRA_DEFS
    with open(os.path.join(ROOT, "prototype/rpg/skill_db.gd"), encoding="utf-8") as f:
        text = f.read()
    m = re.search(r"const EXTRA_DEFS := \{(.*?)\n\}", text, re.S)
    for line in m.group(1).splitlines():
        lm = re.match(r'\s*"([^"]+)"\s*:\s*\{(.*)\},?\s*$', line)
        if not lm:
            continue
        sid = lm.group(1)
        body = lm.group(2)
        def get_str(k):
            km = re.search(r'"' + k + r'"\s*:\s*"([^"]*)"', body)
            return km.group(1) if km else ""
        cls = sid.split("_")[0]
        kind = get_str("kind")
        skills.append({
            "source": "skill_db.gd",
            "class": cls,
            "id": sid,
            "name": get_str("name"),
            "kind": kind,
            "active": kind == "active",
            "element": get_str("element"),
            "mechanic": get_str("mechanic"),
            "recipe": get_str("vfx_recipe"),
            "desc": get_str("desc"),
        })
    return skills


def non_binbun_set(variants, catalog, recipe):
    if recipe in variants:
        layers = variants[recipe].get("layers", [])
        return tuple(sorted({
            l.get("fx", "") for l in layers
            if not str(l.get("fx", "")).startswith("binbun:")
        }))
    if recipe in catalog:
        return (recipe,)
    return ("<MISSING:" + recipe + ">",)


def main():
    catalog = load_catalog()
    binbun = load_binbun()
    spirits = load_spirits()
    variants = load_variants()
    skills = load_skills()
    icons = {f[:-4] for f in os.listdir(os.path.join(ROOT, "assets/icons/skills")) if f.endswith(".png")}

    errors = []
    # Validate all variants
    sigs = {}
    for vid, v in variants.items():
        if vid not in icons:
            errors.append(f"MISSING ICON for variant: {vid}")
        layers = v.get("layers", [])
        if not layers:
            errors.append(f"EMPTY LAYERS: {vid}")
        sig_parts = []
        for l in layers:
            src = str(l.get("fx", ""))
            sig_parts.append(src + "@" + str(l.get("color", "")) + str(l.get("scale", 1)))
            if src.startswith("binbun:"):
                if src[7:] not in binbun:
                    errors.append(f"{vid}: invalid binbun key {src}")
            elif src.startswith("spirit:"):
                if src[7:] not in spirits:
                    errors.append(f"{vid}: invalid spirit {src}")
            elif src not in catalog:
                errors.append(f"{vid}: invalid catalog asset {src}")
        sig = ",".join(sig_parts)
        if sig in sigs:
            errors.append(f"EXACT SIG DUPLICATE: {vid} == {sigs[sig]}")
        sigs[sig] = vid

    # Recipe ID duplicates across class skills
    by_recipe = defaultdict(list)
    for s in skills:
        r = s["recipe"]
        by_recipe[r].append(s)
        if s["active"] and r not in variants and r not in catalog:
            errors.append(f"{s['id']}: missing recipe {r}")

    print(f"Total class skills: {len(skills)} (active: {sum(1 for s in skills if s['active'])})")
    print(f"Total variants in fx_variants.json: {len(variants)}")

    shared_recipes = {r: lst for r, lst in by_recipe.items() if len(lst) > 1}
    print(f"\n=== SHARED RECIPE IDs ({len(shared_recipes)}) ===")
    for r, lst in sorted(shared_recipes.items()):
        print(f"  {r}: " + ", ".join(f"{s['id']}({s['name']})" for s in lst))

    # Non-binbun asset-set duplicates among ACTIVE skills
    active_by_fx = defaultdict(list)
    for s in skills:
        if not s["active"]:
            continue
        fxs = non_binbun_set(variants, catalog, s["recipe"])
        active_by_fx[fxs].append(s)

    dup_active = {k: v for k, v in active_by_fx.items() if len(v) >= 2}
    print(f"\n=== ACTIVE SKILL DUPLICATE NON-BINBUN FX GROUPS ({len(dup_active)}) ===")
    for fxs, lst in sorted(dup_active.items(), key=lambda x: (-len(x[1]), x[0])):
        print(f"  [{len(lst)}] {' + '.join(fxs) if fxs else '(binbun-only)'}:")
        for s in lst:
            print(f"      - {s['id']} | {s['name']} | cls={s['class']} elem={s['element']} mech={s['mechanic']} recipe={s['recipe']}")

    # Unused variants
    used = set(by_recipe.keys())
    unused = sorted(set(variants.keys()) - used)
    print(f"\n=== UNUSED VARIANTS ({len(unused)}) ===")
    for u in unused:
        fxs = non_binbun_set(variants, catalog, u)
        print(f"  {u:26s} | {', '.join(fxs)}")

    if errors:
        print(f"\n=== VALIDATION ERRORS ({len(errors)}) ===")
        for e in errors:
            print("  ERROR:", e)
        sys.exit(1)
    else:
        print("\nValidation: OK (all assets/binbun/spirits/icons valid)")


if __name__ == "__main__":
    main()
